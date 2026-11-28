-- M01.4: manual benefit management. Never represents provider verification or settlement.
create table public.arena_benefits (
 arena_id uuid not null references public.arenas(id),
 provider text not null check(provider in ('totalpass','wellhub')),
 active boolean not null default false,
 conditions text not null default '' check(char_length(conditions)<=500),
 primary key(arena_id,provider)
);
create table public.arena_benefit_services (
 arena_id uuid not null,provider text not null,service_id uuid not null,
 primary key(arena_id,provider,service_id),
 foreign key(arena_id,provider) references public.arena_benefits(arena_id,provider),
 foreign key(arena_id,service_id) references public.arena_services(arena_id,id)
);
alter table public.arena_enrollments add column origin text not null default 'particular' check(origin in ('particular','totalpass','wellhub'));
alter table public.arena_enrollments add constraint enrollment_benefit_price check(origin='particular' or monthly_price_cents=0);
create index benefit_services_service_idx on public.arena_benefit_services(arena_id,service_id);
create table public.arena_benefit_access (
 arena_id uuid not null,class_id uuid not null,entry_id uuid not null,enrollment_id uuid not null,
 confirmed boolean not null default true,recorded_at timestamptz not null default now(),recorded_by uuid not null default auth.uid(),
 primary key(entry_id,enrollment_id),
 foreign key(arena_id,class_id,entry_id) references public.calendar_entries(arena_id,class_id,id),
 foreign key(arena_id,class_id,enrollment_id) references public.arena_enrollments(arena_id,class_id,id)
);
create index benefit_access_arena_idx on public.arena_benefit_access(arena_id,class_id,entry_id);
create index benefit_access_enrollment_idx on public.arena_benefit_access(arena_id,class_id,enrollment_id);
alter table public.arena_benefits enable row level security;
alter table public.arena_benefit_services enable row level security;
alter table public.arena_benefit_access enable row level security;
revoke all on public.arena_benefits,public.arena_benefit_services,public.arena_benefit_access from public,anon,authenticated;
grant select,insert,update on public.arena_benefits to authenticated;
grant select,insert,delete on public.arena_benefit_services to authenticated;
grant select,insert on public.arena_benefit_access to authenticated;
grant update(confirmed,recorded_at,recorded_by) on public.arena_benefit_access to authenticated;
create policy benefits_owner on public.arena_benefits for all to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid()))) with check(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create policy benefit_services_owner on public.arena_benefit_services for all to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid()))) with check(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create policy benefit_access_owner on public.arena_benefit_access for all to authenticated using(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid()))) with check(exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
create function public.save_arena_benefit(p_arena uuid,p_provider text,p_active boolean,p_conditions text,p_services uuid[]) returns void language plpgsql security invoker set search_path='' as $$
begin
 if not exists(select 1 from public.arenas a where a.id=p_arena and a.owner_id=(select auth.uid())) then raise exception 'Arena not authorized' using errcode='42501';end if;
 if p_provider not in ('totalpass','wellhub') or p_services is null or cardinality(p_services)>500 or exists(select 1 from unnest(p_services) x where not exists(select 1 from public.arena_services s where s.arena_id=p_arena and s.id=x and s.active and s.service_type='group')) then raise exception 'Invalid benefit configuration';end if;
 insert into public.arena_benefits(arena_id,provider,active,conditions) values(p_arena,p_provider,p_active,p_conditions)
 on conflict(arena_id,provider) do update set active=excluded.active,conditions=excluded.conditions;
 delete from public.arena_benefit_services where arena_id=p_arena and provider=p_provider;
 insert into public.arena_benefit_services(arena_id,provider,service_id) select p_arena,p_provider,x from (select distinct unnest(p_services) x) s;
end $$;
revoke all on function public.save_arena_benefit(uuid,text,boolean,text,uuid[]) from public,anon;
grant execute on function public.save_arena_benefit(uuid,text,boolean,text,uuid[]) to authenticated;
create or replace function public.guard_enrollment_capacity() returns trigger language plpgsql security invoker set search_path='' as $$
declare cap integer; p integer; sid uuid; bill text; today_local date:=(now() at time zone 'America/Manaus')::date;
begin
 if not exists(select 1 from public.arenas a where a.id=new.arena_id and a.owner_id=(select auth.uid())) then raise exception 'Arena not authorized' using errcode='42501'; end if;
 perform pg_advisory_xact_lock(hashtextextended(new.class_id::text,0));
 select c.capacity,s.price_cents,s.id,s.billing_type into cap,p,sid,bill from public.arena_classes c join public.arena_services s on s.arena_id=c.arena_id and s.id=c.service_id where c.id=new.class_id and c.arena_id=new.arena_id and c.last_date>=today_local and s.active;
 if cap is null or (new.origin='particular' and bill not in ('monthly','free')) then raise exception 'Class unavailable or not monthly'; end if;
 if new.origin<>'particular' and not exists(select 1 from public.arena_benefits b join public.arena_benefit_services bs using(arena_id,provider) where b.arena_id=new.arena_id and b.provider=new.origin and b.active and bs.service_id=sid) then raise exception 'Benefit unavailable for service' using errcode='23514';end if;
 if (select count(*) from public.arena_enrollments e where e.arena_id=new.arena_id and e.class_id=new.class_id)>=cap then raise exception 'Class capacity reached' using errcode='23514'; end if;
 new.monthly_price_cents:=case when new.origin='particular' then p else 0 end;new.enrolled_on:=today_local;
 return new;
end $$;
create function public.guard_benefit_access() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if not exists(select 1 from public.arena_enrollments e join public.calendar_entries ce on ce.arena_id=e.arena_id and ce.class_id=e.class_id join public.arena_classes c on c.arena_id=e.arena_id and c.id=e.class_id where e.arena_id=new.arena_id and e.class_id=new.class_id and e.id=new.enrollment_id and ce.id=new.entry_id and e.origin in ('totalpass','wellhub') and (ce.starts_at at time zone 'America/Manaus')::date between e.enrolled_on and (now() at time zone 'America/Manaus')::date and (not new.confirmed or (ce.status='confirmed' and exists(select 1 from public.arena_benefits b join public.arena_benefit_services bs using(arena_id,provider) join public.arena_services s on s.arena_id=bs.arena_id and s.id=bs.service_id where b.arena_id=e.arena_id and b.provider=e.origin and b.active and bs.service_id=c.service_id and s.active)))) then raise exception 'Invalid manual access';end if;
 new.recorded_at:=now();new.recorded_by:=auth.uid();return new;
end $$;
revoke all on function public.guard_benefit_access() from public,anon,authenticated;
create trigger guard_benefit_access before insert or update on public.arena_benefit_access for each row execute function public.guard_benefit_access();
