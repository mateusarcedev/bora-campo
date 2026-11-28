create function public.record_arena_benefit_access(p_arena uuid,p_class uuid,p_entry uuid,p_enrollment uuid,p_confirmed boolean) returns void language plpgsql security invoker set search_path='' as $$
begin
 if not exists(select 1 from public.arenas a where a.id=p_arena and a.owner_id=(select auth.uid())) then raise exception 'Arena not authorized' using errcode='42501';end if;
 insert into public.arena_benefit_access(arena_id,class_id,entry_id,enrollment_id,confirmed) values(p_arena,p_class,p_entry,p_enrollment,p_confirmed)
 on conflict(entry_id,enrollment_id) do update set confirmed=excluded.confirmed;
end $$;
revoke all on function public.record_arena_benefit_access(uuid,uuid,uuid,uuid,boolean) from public,anon;
grant execute on function public.record_arena_benefit_access(uuid,uuid,uuid,uuid,boolean) to authenticated;