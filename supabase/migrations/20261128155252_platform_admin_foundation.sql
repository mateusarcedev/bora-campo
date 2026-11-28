-- M04.1: explicitly provisioned platform admins; no automatic grants.
create table bc_public_private.platform_admins (
 user_id uuid primary key references auth.users(id), role text not null check(role in ('super_admin','support_readonly')),
 active boolean not null default true, created_at timestamptz not null default now()
);
create table bc_public_private.platform_admin_audit (
 id uuid primary key default gen_random_uuid(),actor_id uuid not null references auth.users(id),
 action text not null,arena_id uuid references public.arenas(id),reason text not null check(char_length(reason) between 5 and 500),
 details jsonb not null default '{}'::jsonb,created_at timestamptz not null default now()
);
alter table bc_public_private.platform_admins enable row level security;
alter table bc_public_private.platform_admin_audit enable row level security;
revoke all on bc_public_private.platform_admins,bc_public_private.platform_admin_audit from public,anon,authenticated;
create function bc_public_private.platform_role() returns text language sql stable security definer set search_path='' as $$
 select role from bc_public_private.platform_admins where user_id=(select auth.uid()) and active
$$;
revoke all on function bc_public_private.platform_role() from public,anon,authenticated;
grant execute on function bc_public_private.platform_role() to authenticated;
create function public.platform_role() returns text language sql stable security invoker set search_path='' as $$select bc_public_private.platform_role()$$;
revoke all on function public.platform_role() from public,anon;
grant execute on function public.platform_role() to authenticated;
create function bc_public_private.platform_overview(p_query text default '',p_offset int default 0) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare role_name text:=bc_public_private.platform_role();q text:=left(trim(coalesce(p_query,'')),100);off int:=greatest(0,least(coalesce(p_offset,0),100000));
begin
 if role_name is null then raise exception 'Forbidden' using errcode='42501';end if;
 return jsonb_build_object(
 'role',role_name,
 'metrics',jsonb_build_object(
 'arenas',(select count(*) from public.arenas),'published',(select count(*) from public.arenas where published),
 'owners',(select count(distinct owner_id) from public.arenas),
 'trialing',(select count(*) from public.arena_subscriptions where status='trialing' and trial_ends_at>now()),
 'pilot',(select count(*) from public.arena_subscriptions where status='pilot'),
 'expired_trials',(select count(*) from public.arena_subscriptions where status='trialing' and trial_ends_at<=now()),
 'active',(select count(*) from public.arena_subscriptions where status='active' and period_ends_at>now()),
 'past_due',(select count(*) from public.arena_subscriptions where status='past_due'),
 'interests',(select count(*) from public.billing_plan_interests),
 'paid_cents',(select coalesce(sum(amount_cents),0) from public.billing_invoices where environment='production' and status='paid' and paid_at>=date_trunc('month',now() at time zone 'America/Manaus') at time zone 'America/Manaus'),
 'mrr_cents',(select coalesce(sum(case when p.interval='annual' then round(p.amount_cents/12.0) else p.amount_cents end),0) from public.arena_subscriptions s join public.billing_plan_prices p on p.id=s.price_id where s.status='active' and s.period_ends_at>now())),
 'total',(select count(*) from public.arenas a where q='' or strpos(lower(a.name),lower(q))>0 or strpos(lower(a.slug),lower(q))>0),
 'arenas',coalesce((select jsonb_agg(to_jsonb(x)) from (
 select a.id,a.name,a.slug,a.neighborhood,a.published,a.online_requests,a.created_at,s.status,s.plan_id,s.trial_ends_at,s.period_ends_at,s.enforcement_enabled,
 p.plan_id as interest_plan,p.interval as interest_interval,
 (select count(*) from public.courts c where c.arena_id=a.id and c.active) as spaces,
 (select count(*) from public.arena_students st where st.arena_id=a.id) as students
 from public.arenas a left join public.arena_subscriptions s on s.arena_id=a.id left join public.billing_plan_interests i on i.arena_id=a.id left join public.billing_plan_prices p on p.id=i.price_id
 where q='' or strpos(lower(a.name),lower(q))>0 or strpos(lower(a.slug),lower(q))>0
 order by a.created_at desc,a.id limit 30 offset off) x),'[]'::jsonb),
 'audit',case when role_name='super_admin' then coalesce((select jsonb_agg(to_jsonb(y)) from (select action,arena_id,reason,created_at from bc_public_private.platform_admin_audit order by created_at desc limit 30)y),'[]'::jsonb) else '[]'::jsonb end
 );
end $$;
revoke all on function bc_public_private.platform_overview(text,int) from public,anon,authenticated;
grant execute on function bc_public_private.platform_overview(text,int) to authenticated;
create function public.platform_overview(p_query text default '',p_offset int default 0) returns jsonb language sql stable security invoker set search_path='' as $$select bc_public_private.platform_overview(p_query,p_offset)$$;
revoke all on function public.platform_overview(text,int) from public,anon;
grant execute on function public.platform_overview(text,int) to authenticated;
-- Support notes are append-only, never change subscriptions or payments.
create function bc_public_private.platform_support_note(p_arena uuid,p_note text) returns void language plpgsql security definer set search_path='' as $$
begin
 if bc_public_private.platform_role() is distinct from 'super_admin' then raise exception 'Forbidden' using errcode='42501';end if;
 if p_note is null or char_length(trim(p_note)) not between 5 and 500 or not exists(select 1 from public.arenas where id=p_arena) then raise exception 'Invalid support note';end if;
 insert into bc_public_private.platform_admin_audit(actor_id,action,arena_id,reason) values(auth.uid(),'support_note',p_arena,trim(p_note));
end $$;
revoke all on function bc_public_private.platform_support_note(uuid,text) from public,anon,authenticated;
grant execute on function bc_public_private.platform_support_note(uuid,text) to authenticated;
create function public.platform_support_note(p_arena uuid,p_note text) returns void language sql security invoker set search_path='' as $$select bc_public_private.platform_support_note(p_arena,p_note)$$;
revoke all on function public.platform_support_note(uuid,text) from public,anon;
grant execute on function public.platform_support_note(uuid,text) to authenticated;
