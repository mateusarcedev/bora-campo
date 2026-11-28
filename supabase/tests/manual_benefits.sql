do $test$
declare u uuid:=gen_random_uuid();v uuid:=gen_random_uuid();a uuid:=gen_random_uuid();c uuid:=gen_random_uuid();s uuid:=gen_random_uuid();t uuid:=gen_random_uuid();st uuid:=gen_random_uuid();st2 uuid:=gen_random_uuid();cl uuid;en uuid;entry uuid;d date:=(now() at time zone 'America/Manaus')::date;n int;
begin
 begin
 insert into auth.users(id,email) values(u,u::text||'@example.invalid'),(v,v::text||'@example.invalid');
 insert into public.arenas(id,owner_id,slug,name,neighborhood) values(a,u,'test-'||a,'Arena teste','Teste');
 insert into public.courts(id,arena_id,name,sport) values(c,a,'Campo','society');
 insert into public.arena_services(id,arena_id,name,sport,service_type,billing_type,price_cents) values(s,a,'Aula','society','group','monthly',14000);
 insert into public.arena_teachers(id,arena_id,name) values(t,a,'Professor teste');
 perform set_config('request.jwt.claim.sub',u::text,true);execute 'set local role authenticated';
 cl:=public.create_arena_class(a,s,t,c,'Turma',2,'',array[extract(dow from d)::smallint],d,d+14,'16:00','17:00');
 insert into public.arena_students(id,arena_id,name) values(st,a,'Aluno teste'),(st2,a,'Aluno particular');
 begin insert into public.arena_enrollments(arena_id,class_id,student_id,monthly_price_cents,due_day,origin) values(a,cl,st,0,10,'totalpass');raise exception 'Disabled provider accepted';exception when check_violation then null;end;
 perform public.save_arena_benefit(a,'totalpass',true,'Conferência manual',array[s]);
 insert into public.arena_enrollments(arena_id,class_id,student_id,monthly_price_cents,due_day,origin) values(a,cl,st,999,10,'totalpass') returning id into en;
 if (select monthly_price_cents from public.arena_enrollments where id=en)<>0 then raise exception 'Benefit charged';end if;
 insert into public.arena_enrollments(arena_id,class_id,student_id,monthly_price_cents,due_day) values(a,cl,st2,0,10);
 n:=public.generate_arena_tuition(a,date_trunc('month',d)::date);if n<>1 then raise exception 'Expected only private tuition';end if;
 select id into entry from public.calendar_entries where class_id=cl and (starts_at at time zone 'America/Manaus')::date=d;
 perform public.record_arena_benefit_access(a,cl,entry,en,true);
 perform public.record_arena_benefit_access(a,cl,entry,en,true);
 if (select count(*) from public.arena_benefit_access where enrollment_id=en and confirmed and recorded_by=u)<>1 then raise exception 'Missing access or duplicate';end if;
 perform public.save_arena_benefit(a,'totalpass',false,'',array[s]);
 perform public.record_arena_benefit_access(a,cl,entry,en,false);
 if exists(select 1 from public.arena_benefit_access where enrollment_id=en and confirmed) then raise exception 'Revocation failed';end if;
 begin perform public.record_arena_benefit_access(a,cl,entry,en,true);raise exception 'Disabled access accepted';exception when raise_exception then if sqlerrm<>'Invalid manual access' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',v::text,true);
 if exists(select 1 from public.arena_benefits where arena_id=a) or exists(select 1 from public.arena_benefit_access where arena_id=a) or exists(select 1 from public.arena_benefit_services where arena_id=a) then raise exception 'Tenant leak';end if;
 begin perform public.record_arena_benefit_access(a,cl,entry,en,false);raise exception 'Unauthorized access';exception when insufficient_privilege then null;end;
 execute 'reset role';
 raise exception using errcode='ZX001',message='rollback fixture';
 exception when sqlstate 'ZX001' then raise notice 'PASS: manual benefits and access RPC';end;
end $test$;
select 'PASS: benefits and actual RPC; fixture rolled back' as result;