alter function bc_public_private.arena_entitlements(uuid) volatile;
create or replace function bc_public_private.guard_billing_creation() returns trigger language plpgsql security definer set search_path='' as $$
declare ent jsonb; cap int; used int; feature text:=tg_argv[0]; aid uuid:=new.arena_id;
begin
 if tg_table_name='courts' then
 if not new.active then return new;end if;
 if tg_op='UPDATE' then if old.active and old.arena_id=new.arena_id then return new;end if;end if;
 end if;
 if tg_table_name='calendar_entries' then if new.status='cancelled' then return new;end if;end if;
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
