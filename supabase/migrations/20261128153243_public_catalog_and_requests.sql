-- M02: opt-in public catalog and request-based reservations. No charges.
alter table public.arenas add column online_requests boolean not null default false;
alter table public.arena_services add column published boolean not null default false;
alter table public.arena_classes add column published boolean not null default false;
grant update(published) on public.arena_classes to authenticated;
create policy classes_owner_publish on public.arena_classes for update to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid()))) with check(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create schema if not exists bc_public_private;
revoke all on schema bc_public_private from public;
grant usage on schema bc_public_private to anon,authenticated;
create table public.arena_requests (
 id uuid primary key default gen_random_uuid(), arena_id uuid not null references public.arenas(id),
 customer_id uuid not null references auth.users(id), kind text not null check(kind in ('reservation','enrollment','trial','waitlist')),
 court_id uuid, class_id uuid, starts_at timestamptz, ends_at timestamptz, price_cents int,
 name text not null check(char_length(trim(name)) between 2 and 120),
 phone text not null check(phone ~ '^[0-9]{10,13}$'),
 status text not null default 'pending' check(status in ('pending','confirmed','contacted','declined','cancelled')),
 calendar_id uuid references public.calendar_entries(id), created_at timestamptz not null default now(), resolved_at timestamptz,
 foreign key(arena_id,court_id) references public.courts(arena_id,id), foreign key(arena_id,class_id) references public.arena_classes(arena_id,id),
 check((kind='reservation' and court_id is not null and class_id is null and starts_at is not null and ends_at=starts_at+interval '1 hour' and price_cents>=0) or (kind<>'reservation' and class_id is not null and court_id is null and starts_at is null and ends_at is null and price_cents is null)),
 check((status='confirmed' and kind='reservation' and calendar_id is not null) or (status<>'confirmed' and calendar_id is null))
);
create index arena_requests_owner_idx on public.arena_requests(arena_id,created_at desc);
create index arena_requests_customer_idx on public.arena_requests(customer_id,created_at desc);
create unique index arena_requests_duplicate_booking on public.arena_requests(customer_id,court_id,starts_at) where kind='reservation' and status='pending';
create unique index arena_requests_duplicate_class on public.arena_requests(customer_id,class_id,kind) where kind<>'reservation' and status='pending';
alter table public.arena_requests enable row level security;
revoke all on public.arena_requests from public,anon,authenticated;
grant select on public.arena_requests to authenticated;
create policy requests_customer_read on public.arena_requests for select to authenticated using(customer_id=(select auth.uid()));
create policy requests_owner_read on public.arena_requests for select to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
-- Private implementation: projection contains only opt-in commercial data, never calendar records or students.
create function bc_public_private.available_slots(p_arena uuid,p_day date) returns table(court_id uuid,starts_at timestamptz,ends_at timestamptz,price_cents integer)
language sql stable security definer set search_path='' as $$
 select c.id,g.slot,g.slot+interval '1 hour',r.price_cents from public.arenas a join public.courts c on c.arena_id=a.id join public.court_rates r on r.court_id=c.id
 cross join lateral generate_series((p_day+r.starts_at) at time zone 'America/Manaus',((p_day+r.ends_at) at time zone 'America/Manaus')-interval '1 hour',interval '1 hour') g(slot)
 where a.id=p_arena and a.published and a.online_requests and c.active and p_day between (now() at time zone 'America/Manaus')::date and (now() at time zone 'America/Manaus')::date+30 and r.weekday=extract(dow from p_day) and g.slot>now()
 and not exists(select 1 from public.calendar_entries e where e.court_id=c.id and e.status<>'cancelled' and tstzrange(e.starts_at,e.ends_at,'[)')&&tstzrange(g.slot,g.slot+interval '1 hour','[)'))
 order by c.id,g.slot
$$;
revoke all on function bc_public_private.available_slots(uuid,date) from public,anon,authenticated;
create function bc_public_private.public_arena_snapshot(p_arena uuid,p_day date) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('online_requests',a.online_requests,
 'services',coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name,'sport',s.sport,'service_type',s.service_type,'billing_type',s.billing_type,'price_cents',s.price_cents,'description',s.description) order by s.name) from public.arena_services s where s.arena_id=a.id and s.published and s.active),'[]'::jsonb),
 'classes',coalesce((select jsonb_agg(jsonb_build_object('id',c.id,'service_id',c.service_id,'name',c.name,'level',c.level,'weekdays',c.weekdays,'starts_at',c.starts_at,'ends_at',c.ends_at,'first_date',c.first_date,'last_date',c.last_date,'vacancies',greatest(0,c.capacity-(select count(*) from public.arena_enrollments e where e.arena_id=c.arena_id and e.class_id=c.id))) order by c.name) from public.arena_classes c join public.arena_services s on s.arena_id=c.arena_id and s.id=c.service_id join public.courts ct on ct.arena_id=c.arena_id and ct.id=c.court_id where c.arena_id=a.id and c.published and s.published and s.active and ct.active and c.last_date>=(now() at time zone 'America/Manaus')::date and exists(select 1 from public.calendar_entries e where e.arena_id=c.arena_id and e.class_id=c.id and e.status='confirmed' and e.starts_at>now())),'[]'::jsonb),
 'benefits',coalesce((select jsonb_agg(jsonb_build_object('provider',b.provider,'conditions',b.conditions,'service_id',s.id)) from public.arena_benefits b join public.arena_benefit_services bs using(arena_id,provider) join public.arena_services s on s.id=bs.service_id and s.arena_id=bs.arena_id where b.arena_id=a.id and b.active and s.published and s.active),'[]'::jsonb),
 'slots',coalesce((select jsonb_agg(to_jsonb(sl) order by sl.court_id,sl.starts_at) from bc_public_private.available_slots(a.id,p_day) sl),'[]'::jsonb))
 from public.arenas a where a.id=p_arena and a.published
$$;
revoke all on function bc_public_private.public_arena_snapshot(uuid,date) from public,anon,authenticated;
grant execute on function bc_public_private.public_arena_snapshot(uuid,date) to anon,authenticated;
create function public.public_arena_snapshot(p_arena uuid,p_day date) returns jsonb language sql stable security invoker set search_path='' as $$select bc_public_private.public_arena_snapshot(p_arena,p_day)$$;
revoke all on function public.public_arena_snapshot(uuid,date) from public;
grant execute on function public.public_arena_snapshot(uuid,date) to anon,authenticated;
create function bc_public_private.submit_arena_request(p_arena uuid,p_kind text,p_target uuid,p_start timestamptz,p_name text,p_phone text) returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();rid uuid; quote int;vacancies int; local_date date;
begin
 if u is null or not exists(select 1 from auth.users where id=u and email_confirmed_at is not null and not is_anonymous) then raise exception 'Confirmed account required' using errcode='42501';end if;
 if p_name is null or char_length(trim(p_name)) not between 2 and 120 or p_phone is null or p_phone !~ '^[0-9]{10,13}$' or p_kind not in ('reservation','enrollment','trial','waitlist') then raise exception 'Invalid request';end if;
 perform pg_advisory_xact_lock(hashtextextended('request:'||u::text,0));
 if (select count(*) from public.arena_requests where customer_id=u and created_at>now()-interval '1 hour')>=5 or (select count(*) from public.arena_requests where customer_id=u and created_at>now()-interval '24 hours')>=20 then raise exception 'Request limit reached';end if;
 if not exists(select 1 from public.arenas where id=p_arena and published and online_requests) then raise exception 'Requests disabled';end if;
 if p_kind='reservation' then
 local_date:=(p_start at time zone 'America/Manaus')::date;
 select sl.price_cents into quote from bc_public_private.available_slots(p_arena,local_date) sl where sl.court_id=p_target and sl.starts_at=p_start;
 if quote is null then raise exception 'Slot unavailable';end if;
 insert into public.arena_requests(arena_id,customer_id,kind,court_id,starts_at,ends_at,price_cents,name,phone) values(p_arena,u,p_kind,p_target,p_start,p_start+interval '1 hour',quote,trim(p_name),p_phone) returning id into rid;
 else
 select greatest(0,c.capacity-(select count(*) from public.arena_enrollments e where e.arena_id=c.arena_id and e.class_id=c.id)) into vacancies from public.arena_classes c join public.arena_services s on s.arena_id=c.arena_id and s.id=c.service_id join public.courts ct on ct.id=c.court_id and ct.arena_id=c.arena_id where c.arena_id=p_arena and c.id=p_target and c.published and s.published and s.active and ct.active and c.last_date>=(now() at time zone 'America/Manaus')::date and exists(select 1 from public.calendar_entries e where e.arena_id=c.arena_id and e.class_id=c.id and e.status='confirmed' and e.starts_at>now());
 if vacancies is null then raise exception 'Class unavailable';end if;
 if vacancies=0 then p_kind:='waitlist';end if;
 insert into public.arena_requests(arena_id,customer_id,kind,class_id,name,phone) values(p_arena,u,p_kind,p_target,trim(p_name),p_phone) returning id into rid;
 end if;
 return rid;
end $$;
revoke all on function bc_public_private.submit_arena_request(uuid,text,uuid,timestamptz,text,text) from public,anon,authenticated;
grant execute on function bc_public_private.submit_arena_request(uuid,text,uuid,timestamptz,text,text) to authenticated;
create function public.submit_arena_request(p_arena uuid,p_kind text,p_target uuid,p_start timestamptz,p_name text,p_phone text) returns uuid language sql security invoker set search_path='' as $$select bc_public_private.submit_arena_request(p_arena,p_kind,p_target,p_start,p_name,p_phone)$$;
revoke all on function public.submit_arena_request(uuid,text,uuid,timestamptz,text,text) from public,anon;
grant execute on function public.submit_arena_request(uuid,text,uuid,timestamptz,text,text) to authenticated;
create function bc_public_private.resolve_arena_request(p_request uuid,p_decision text) returns void language plpgsql security definer set search_path='' as $$
declare r public.arena_requests%rowtype; u uuid:=auth.uid(); eid uuid; quote int;
begin
 if u is null then raise exception 'Unauthorized' using errcode='42501';end if;
 select * into r from public.arena_requests where id=p_request for update;
 if r.id is null or r.status<>'pending' then raise exception 'Request unavailable';end if;
 if p_decision='cancelled' then
 if r.customer_id<>u then raise exception 'Unauthorized' using errcode='42501';end if;
 else
 if not exists(select 1 from public.arenas a where a.id=r.arena_id and a.owner_id=u) then raise exception 'Unauthorized' using errcode='42501';end if;
 if p_decision='confirmed' and r.kind='reservation' then
 select sl.price_cents into quote from bc_public_private.available_slots(r.arena_id,(r.starts_at at time zone 'America/Manaus')::date) sl where sl.court_id=r.court_id and sl.starts_at=r.starts_at;
 if quote is null or quote<>r.price_cents then raise exception 'Slot or price changed';end if;
 insert into public.calendar_entries(arena_id,court_id,customer_id,kind,status,payment_status,payment_method,price_cents,starts_at,ends_at,title,contact_phone,source)
 values(r.arena_id,r.court_id,r.customer_id,'reservation','confirmed','unpaid','local',r.price_cents,r.starts_at,r.ends_at,r.name,r.phone,'online') returning id into eid;
 elsif p_decision='declined' or (p_decision='contacted' and r.kind<>'reservation') then null;
 else raise exception 'Invalid decision';end if;
 end if;
 update public.arena_requests set status=p_decision,calendar_id=eid,resolved_at=now() where id=r.id;
end $$;
revoke all on function bc_public_private.resolve_arena_request(uuid,text) from public,anon,authenticated;
grant execute on function bc_public_private.resolve_arena_request(uuid,text) to authenticated;
create function public.resolve_arena_request(p_request uuid,p_decision text) returns void language sql security invoker set search_path='' as $$select bc_public_private.resolve_arena_request(p_request,p_decision)$$;
revoke all on function public.resolve_arena_request(uuid,text) from public,anon;
grant execute on function public.resolve_arena_request(uuid,text) to authenticated;
