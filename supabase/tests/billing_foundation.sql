do $test$
declare u uuid:=gen_random_uuid();v uuid:=gen_random_uuid();a uuid:=gen_random_uuid();b uuid:=gen_random_uuid();price uuid;ending timestamptz;ent jsonb;
begin
 begin
 insert into auth.users(id,email) values(u,u::text||'@example.invalid'),(v,v::text||'@example.invalid');
 insert into public.arenas(id,owner_id,slug,name,neighborhood) values(a,u,'test-'||a,'Arena teste','Teste'),(b,v,'test-'||b,'Arena teste B','Teste');
 perform set_config('request.jwt.claim.sub',u::text,true);execute 'set local role authenticated';
 ent:=public.owner_arena_entitlements(a);
 if ent->>'status'<>'pilot' or (ent->>'enforcement_enabled')::boolean then raise exception 'Pilot incorrect';end if;
 insert into public.arena_students(arena_id,name) values(a,'Aluno piloto');
 ending:=public.start_arena_trial(a);
 if ending<>now()+interval '720 hours' then raise exception 'Incorrect trial';end if;
 ent:=public.owner_arena_entitlements(a);
 if ent->>'effective_plan'<>'pro' or (ent->>'max_students')::int<>150 then raise exception 'Trial entitlements incorrect';end if;
 begin perform public.start_arena_trial(a);raise exception 'Repeated trial accepted';exception when raise_exception then if sqlerrm<>'Trial unavailable or already used' then raise;end if;end;
 select id into price from public.billing_plan_prices where plan_id='essential' and interval='annual' and available;
 perform public.select_arena_plan(a,price);
 if not exists(select 1 from public.billing_plan_interests where arena_id=a and price_id=price) or (select status from public.arena_subscriptions where arena_id=a)<>'trialing' then raise exception 'Interest changed access';end if;
 begin update public.arena_subscriptions set status='active' where arena_id=a;raise exception 'Self activation';exception when insufficient_privilege then null;end;
 begin perform public.start_arena_trial(b);raise exception 'Tenant trial';exception when insufficient_privilege then null;end;
 if exists(select 1 from public.arena_subscriptions where arena_id=b) then raise exception 'Tenant leak';end if;
 execute 'reset role';update public.arena_subscriptions set enforcement_enabled=true,trial_started_at=now()-interval '721 hours',trial_ends_at=now()-interval '1 hour' where arena_id=a;
 execute 'set local role authenticated';
 ent:=public.owner_arena_entitlements(a);
 if ent->>'status'<>'trial_expired' or ent->>'effective_plan'<>'free' then raise exception 'Expiry incorrect';end if;
 begin insert into public.arena_students(arena_id,name) values(a,'Aluno teste');raise exception 'Quota bypass';exception when check_violation then null;end;
 begin insert into public.arena_services(arena_id,name,sport,service_type,billing_type,price_cents) values(a,'Aulas teste','society','group','monthly',10000);raise exception 'Feature bypass';exception when insufficient_privilege then null;end;
 execute 'reset role';update public.arena_subscriptions set plan_id='essential',status='active',price_id=price,period_ends_at=now()+interval '1 year' where arena_id=a;
 execute 'set local role authenticated';
 insert into public.courts(arena_id,name,sport) values(a,'Campo 1','society'),(a,'Campo 2','society'),(a,'Campo 3','society');
 begin insert into public.courts(arena_id,name,sport) values(a,'Campo 4','society');raise exception 'Quota bypass';exception when check_violation then null;end;
 begin insert into public.arena_benefits(arena_id,provider,active) values(a,'wellhub',true);raise exception 'Benefit bypass';exception when insufficient_privilege then null;end;
 execute 'reset role';raise exception using errcode='ZX001',message='rollback fixture';
 exception when sqlstate 'ZX001' then raise notice 'PASS: trial, expiry, ownership, interest and quota';end;
end $test$;
select 'PASS: billing foundation; fixture rolled back' as result;