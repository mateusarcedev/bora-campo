-- M03.1: commercial catalog and trial/entitlement foundation. No live billing.
create table public.billing_plans (
 id text primary key check(id in ('free','essential','pro','premium')),
 name text not null, sort_order int not null unique, planned boolean not null default false,
 max_spaces int check(max_spaces is null or max_spaces>0),max_students int not null check(max_students>=0),max_admins int not null check(max_admins>=1),
 operations boolean not null,teaching boolean not null,advanced_teaching boolean not null,benefits boolean not null
);
insert into public.billing_plans values
 ('free','Free',0,false,null,0,1,false,false,false,false),
 ('essential','Essencial',1,false,3,30,2,true,true,false,false),
 ('pro','Pro',2,false,8,150,6,true,true,true,true),
 ('premium','Premium',3,true,15,500,15,true,true,true,true);
create table public.billing_plan_prices (
 id uuid primary key default gen_random_uuid(),plan_id text not null references public.billing_plans(id),
 interval text not null check(interval in ('monthly','annual')),amount_cents int not null check(amount_cents>=0),currency text not null default 'BRL' check(currency='BRL'),
 version int not null default 1,available boolean not null default true,unique(plan_id,interval,version)
);
create unique index billing_price_current on public.billing_plan_prices(plan_id,interval) where available;
insert into public.billing_plan_prices(plan_id,interval,amount_cents) values
 ('free','monthly',0),('free','annual',0),('essential','monthly',5990),('essential','annual',59900),('pro','monthly',9990),('pro','annual',99900),('premium','monthly',14990),('premium','annual',149900);
create table public.arena_subscriptions (
 arena_id uuid primary key references public.arenas(id),
 plan_id text not null default 'free' references public.billing_plans(id),
 status text not null default 'pilot' check(status in ('pilot','trialing','free','active','past_due','cancelled')),
 price_id uuid references public.billing_plan_prices(id),
 trial_started_at timestamptz,trial_ends_at timestamptz,
 period_ends_at timestamptz,
 enforcement_enabled boolean not null default false,
 created_at timestamptz not null default now(),
 check((trial_started_at is null and trial_ends_at is null) or (trial_started_at is not null and trial_ends_at=trial_started_at+interval '720 hours')),
 check(status<>'trialing' or (plan_id='pro' and trial_started_at is not null)),
 check(status not in ('active','past_due') or (price_id is not null and period_ends_at is not null))
);
create table public.billing_plan_interests (
 arena_id uuid primary key references public.arenas(id), price_id uuid not null references public.billing_plan_prices(id),
 selected_at timestamptz not null default now()
);
create table public.billing_subscription_events (
 id uuid primary key default gen_random_uuid(),arena_id uuid not null references public.arenas(id),
 event_type text not null check(event_type in ('pilot_created','trial_started','plan_interest')),
 actor_id uuid references auth.users(id),created_at timestamptz not null default now(),details jsonb not null default '{}'::jsonb
);
create index billing_events_arena_idx on public.billing_subscription_events(arena_id,created_at desc);
alter table public.billing_plans enable row level security;
alter table public.billing_plan_prices enable row level security;
alter table public.arena_subscriptions enable row level security;
alter table public.billing_plan_interests enable row level security;
alter table public.billing_subscription_events enable row level security;
revoke all on public.billing_plans,public.billing_plan_prices,public.arena_subscriptions,public.billing_plan_interests,public.billing_subscription_events from public,anon,authenticated;
grant select on public.billing_plans,public.billing_plan_prices to anon,authenticated;
grant select on public.arena_subscriptions,public.billing_plan_interests,public.billing_subscription_events to authenticated;
create policy billing_plans_read on public.billing_plans for select to anon,authenticated using(true);
create policy billing_prices_read on public.billing_plan_prices for select to anon,authenticated using(true);
create policy subscription_owner on public.arena_subscriptions for select to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create policy interest_owner on public.billing_plan_interests for select to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create policy subscription_events_owner on public.billing_subscription_events for select to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
insert into public.arena_subscriptions(arena_id) select id from public.arenas;
insert into public.billing_subscription_events(arena_id,event_type) select id,'pilot_created' from public.arenas;
create function bc_public_private.init_arena_billing() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.arena_subscriptions(arena_id) values(new.id);
 insert into public.billing_subscription_events(arena_id,event_type,actor_id) values(new.id,'pilot_created',auth.uid());
 return new;
end $$;
revoke all on function bc_public_private.init_arena_billing() from public,anon,authenticated;
create trigger init_arena_billing after insert on public.arenas for each row execute function bc_public_private.init_arena_billing();
create function bc_public_private.start_arena_trial(p_arena uuid) returns timestamptz language plpgsql security definer set search_path='' as $$
declare started timestamptz:=now();ending timestamptz;
begin
 if auth.uid() is null or not exists(select 1 from public.arenas a where a.id=p_arena and a.owner_id=auth.uid()) then raise exception 'Arena not authorized' using errcode='42501';end if;
 update public.arena_subscriptions set plan_id='pro',status='trialing',trial_started_at=started,trial_ends_at=started+interval '720 hours'
 where arena_id=p_arena and trial_started_at is null and status in ('pilot','free') returning trial_ends_at into ending;
 if ending is null then raise exception 'Trial unavailable or already used';end if;
 insert into public.billing_subscription_events(arena_id,event_type,actor_id,details) values(p_arena,'trial_started',auth.uid(),jsonb_build_object('trial_ends_at',ending));
 return ending;
end $$;
revoke all on function bc_public_private.start_arena_trial(uuid) from public,anon,authenticated;
grant execute on function bc_public_private.start_arena_trial(uuid) to authenticated;
create function public.start_arena_trial(p_arena uuid) returns timestamptz language sql security invoker set search_path='' as $$select bc_public_private.start_arena_trial(p_arena)$$;
revoke all on function public.start_arena_trial(uuid) from public,anon;
grant execute on function public.start_arena_trial(uuid) to authenticated;
create function bc_public_private.select_arena_plan(p_arena uuid,p_price uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not exists(select 1 from public.arenas a where a.id=p_arena and a.owner_id=auth.uid()) then raise exception 'Arena not authorized' using errcode='42501';end if;
 if not exists(select 1 from public.billing_plan_prices pr join public.billing_plans pl on pl.id=pr.plan_id where pr.id=p_price and pr.available and not pl.planned) then raise exception 'Plan unavailable';end if;
 perform pg_advisory_xact_lock(hashtextextended('billing:'||p_arena::text,0));
 insert into public.billing_plan_interests(arena_id,price_id) values(p_arena,p_price) on conflict(arena_id) do update set price_id=excluded.price_id,selected_at=now();
 insert into public.billing_subscription_events(arena_id,event_type,actor_id,details) values(p_arena,'plan_interest',auth.uid(),jsonb_build_object('price_id',p_price));
end $$;
revoke all on function bc_public_private.select_arena_plan(uuid,uuid) from public,anon,authenticated;
grant execute on function bc_public_private.select_arena_plan(uuid,uuid) to authenticated;
create function public.select_arena_plan(p_arena uuid,p_price uuid) returns void language sql security invoker set search_path='' as $$select bc_public_private.select_arena_plan(p_arena,p_price)$$;
revoke all on function public.select_arena_plan(uuid,uuid) from public,anon;
grant execute on function public.select_arena_plan(uuid,uuid) to authenticated;
-- Entitlements computed from server time; no client or user metadata is trusted.
create function bc_public_private.arena_entitlements(p_arena uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('status',case when s.status='trialing' and s.trial_ends_at<=now() then 'trial_expired' when s.status='active' and s.period_ends_at<=now() then 'period_expired' else s.status end,
 'effective_plan',pl.id,'enforcement_enabled',s.enforcement_enabled,'trial_started_at',s.trial_started_at,'trial_ends_at',s.trial_ends_at,'period_ends_at',s.period_ends_at,
 'max_spaces',pl.max_spaces,'max_students',pl.max_students,'max_admins',pl.max_admins,'operations',pl.operations,'teaching',pl.teaching,'advanced_teaching',pl.advanced_teaching,'benefits',pl.benefits,
 'spaces_used',(select count(*) from public.courts c where c.arena_id=s.arena_id and c.active),'students_used',(select count(*) from public.arena_students st where st.arena_id=s.arena_id),'admins_used',1)
 from public.arena_subscriptions s join public.billing_plans pl on pl.id=case when s.status='trialing' and s.trial_ends_at>now() then 'pro' when s.status='active' and s.period_ends_at>now() then s.plan_id else 'free' end where s.arena_id=p_arena
$$;
revoke all on function bc_public_private.arena_entitlements(uuid) from public,anon,authenticated;
create function bc_public_private.owner_arena_entitlements(p_arena uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not exists(select 1 from public.arenas a where a.id=p_arena and a.owner_id=auth.uid()) then raise exception 'Arena not authorized' using errcode='42501';end if;
 return bc_public_private.arena_entitlements(p_arena);
end $$;
revoke all on function bc_public_private.owner_arena_entitlements(uuid) from public,anon,authenticated;
grant execute on function bc_public_private.owner_arena_entitlements(uuid) to authenticated;
create function public.owner_arena_entitlements(p_arena uuid) returns jsonb language sql stable security invoker set search_path='' as $$select bc_public_private.owner_arena_entitlements(p_arena)$$;
revoke all on function public.owner_arena_entitlements(uuid) from public,anon;
grant execute on function public.owner_arena_entitlements(uuid) to authenticated;
-- Staged guards for creation/activation. Enforcement is OFF by default until gateway and full access review.
create function bc_public_private.guard_billing_creation() returns trigger language plpgsql security definer set search_path='' as $$
declare ent jsonb; cap int; used int; feature text:=tg_argv[0]; aid uuid:=new.arena_id;
begin
 if tg_table_name='courts' then
 if not new.active or (tg_op='UPDATE' and old.active and old.arena_id=new.arena_id) then return new;end if;
 end if;
 if tg_table_name='calendar_entries' and new.status='cancelled' then return new;end if;
 perform pg_advisory_xact_lock(hashtextextended('entitlement:'||aid::text,0));
 ent:=bc_public_private.arena_entitlements(aid);
 if not coalesce((ent->>'enforcement_enabled')::boolean,false) then return new;end if;
 if feature='spaces' then cap:=(ent->>'max_spaces')::int;used:=(ent->>'spaces_used')::int;
 elsif feature='students' then cap:=(ent->>'max_students')::int;used:=(ent->>'students_used')::int;
 else
 if not coalesce((ent->>feature)::boolean,false) then raise exception 'Plan feature unavailable' using errcode='42501';end if;
 return new;
 end if;
 if cap is not null and used>=cap then raise exception 'Plan quota reached' using errcode='23514';end if;
 return new;
end $$;
revoke all on function bc_public_private.guard_billing_creation() from public,anon,authenticated;
create trigger billing_space_guard before insert or update of active,arena_id on public.courts for each row execute function bc_public_private.guard_billing_creation('spaces');
create trigger billing_student_guard before insert on public.arena_students for each row execute function bc_public_private.guard_billing_creation('students');
create trigger billing_service_guard before insert on public.arena_services for each row execute function bc_public_private.guard_billing_creation('teaching');
create trigger billing_class_guard before insert on public.arena_classes for each row execute function bc_public_private.guard_billing_creation('teaching');
create trigger billing_enrollment_guard before insert on public.arena_enrollments for each row execute function bc_public_private.guard_billing_creation('teaching');
create trigger billing_calendar_guard before insert on public.calendar_entries for each row execute function bc_public_private.guard_billing_creation('operations');
create trigger billing_tuition_guard before insert on public.arena_tuition for each row execute function bc_public_private.guard_billing_creation('teaching');
create trigger billing_benefits_guard before insert on public.arena_benefits for each row execute function bc_public_private.guard_billing_creation('benefits');
create trigger billing_access_guard before insert on public.arena_benefit_access for each row execute function bc_public_private.guard_billing_creation('benefits');
