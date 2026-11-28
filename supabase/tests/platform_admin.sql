do $test$
declare u uuid:=gen_random_uuid();v uuid:=gen_random_uuid();w uuid:=gen_random_uuid();a uuid:=gen_random_uuid();x jsonb;
begin
 begin
 insert into auth.users(id,email) values(u,u::text||'@example.invalid'),(v,v::text||'@example.invalid'),(w,w::text||'@example.invalid');
 insert into public.arenas(id,owner_id,slug,name,neighborhood) values(a,u,'test-'||a,'Teste RBAC '||a,'Teste');
 insert into bc_public_private.platform_admins(user_id,role) values(v,'super_admin'),(w,'support_readonly');
 perform set_config('request.jwt.claim.sub',u::text,true);execute 'set local role authenticated';
 if public.platform_role() is not null then raise exception 'Owner elevated';end if;
 begin perform public.platform_overview('',0);raise exception 'Unauthorized read';exception when insufficient_privilege then null;end;
 begin perform public.platform_support_note(a,'Teste nota');raise exception 'Unauthorized write';exception when insufficient_privilege then null;end;
 perform set_config('request.jwt.claim.sub',w::text,true);
 x:=public.platform_overview('Teste RBAC '||a,0);
 if x->>'role'<>'support_readonly' or (x->>'total')::int<>1 or jsonb_array_length(x->'audit')<>0 then raise exception 'Support projection incorrect';end if;
 begin perform public.platform_support_note(a,'Teste nota');raise exception 'Support write';exception when insufficient_privilege then null;end;
 perform set_config('request.jwt.claim.sub',v::text,true);
 perform public.platform_support_note(a,'Teste nota auditada');
 x:=public.platform_overview('Teste RBAC '||a,0);
 if x->>'role'<>'super_admin' or (x->>'total')::int<>1 or not exists(select 1 from jsonb_array_elements(x->'audit') y where y->>'arena_id'=a::text) then raise exception 'Audit missing';end if;
 execute 'reset role';update bc_public_private.platform_admins set active=false where user_id=v;execute 'set local role authenticated';
 if public.platform_role() is not null then raise exception 'Revocation failed';end if;
 begin perform public.platform_overview('',0);raise exception 'Revoked access';exception when insufficient_privilege then null;end;
 execute 'reset role';raise exception using errcode='ZX001',message='rollback';
 exception when sqlstate 'ZX001' then raise notice 'PASS: platform RBAC';end;
end $test$;
select 'PASS: platform admin isolation and revocation; fixture rolled back' as result;