do $test$
declare u uuid:=gen_random_uuid();v uuid:=gen_random_uuid();a uuid:=gen_random_uuid();b uuid:=gen_random_uuid();st uuid:=gen_random_uuid();changed int;
begin
 begin
 insert into auth.users(id,email) values(u,u::text||'@example.invalid'),(v,v::text||'@example.invalid');
 insert into public.arenas(id,owner_id,slug,name,neighborhood) values(a,u,'test-'||a,'Arena teste','Teste'),(b,v,'test-'||b,'Outra arena','Teste');
 insert into public.arena_students(id,arena_id,name) values(st,a,'Aluno teste');
 perform set_config('request.jwt.claim.sub',u::text,true);execute 'set local role authenticated';
 update public.arena_students set name='Aluno atualizado',guardian_name='Responsável teste',contact_phone='92999990000' where id=st and arena_id=a;
 get diagnostics changed=row_count;if changed<>1 then raise exception 'Update failed';end if;
 begin update public.arena_students set arena_id=b where id=st;raise exception 'Tenant move allowed';exception when insufficient_privilege then null;end;
 perform set_config('request.jwt.claim.sub',v::text,true);
 update public.arena_students set name='Forbidden' where id=st;get diagnostics changed=row_count;if changed<>0 then raise exception 'Cross-tenant write';end if;
 execute 'reset role';
 if (select name from public.arena_students where id=st)<>'Aluno atualizado' then raise exception 'Data mismatch';end if;
 raise exception using errcode='ZX001',message='rollback fixture';
 exception when sqlstate 'ZX001' then raise notice 'PASS student edit';end;
end $test$;
select 'PASS: student edit permissions; fixture rolled back' as result;