do $test$
declare u uuid:=gen_random_uuid();v uuid:=gen_random_uuid();a uuid:=gen_random_uuid();b uuid:=gen_random_uuid();price uuid;intent uuid;sub uuid;inv uuid;pid text:='test-'||gen_random_uuid()::text;
begin
 begin
 insert into auth.users(id,email) values(u,u::text||'@example.invalid'),(v,v::text||'@example.invalid');
 insert into public.arenas(id,owner_id,slug,name,neighborhood) values(a,u,'test-'||a,'Arena teste','Teste'),(b,v,'test-'||b,'Arena teste B','Teste');
 select id into price from public.billing_plan_prices where plan_id='pro' and interval='monthly' and available;
 begin insert into public.billing_checkout_intents(arena_id,price_id,external_id,amount_cents,environment) values(a,price,pid,9990,'production');raise exception 'Production accepted';exception when insufficient_privilege then null;end;
 begin insert into public.billing_checkout_intents(arena_id,price_id,external_id,amount_cents) values(a,price,pid,100);raise exception 'Wrong price accepted';exception when check_violation then null;end;
 insert into public.billing_checkout_intents(arena_id,price_id,external_id,amount_cents) values(a,price,pid,9990) returning id into intent;
 begin insert into public.billing_checkout_intents(arena_id,price_id,external_id,amount_cents) values(a,price,pid,9990);raise exception 'Duplicate intent';exception when unique_violation then null;end;
 insert into public.billing_provider_customers(arena_id,environment,provider,provider_customer_id) values(a,'sandbox','abacatepay',pid||'-customer'),(b,'sandbox','abacatepay',pid||'-other');
 begin insert into public.billing_provider_subscriptions(arena_id,price_id,environment,provider,provider_subscription_id,checkout_intent_id,status) values(b,price,'sandbox','abacatepay',pid||'-sub',intent,'active');raise exception 'Cross-tenant intent accepted';exception when foreign_key_violation then null;end;
 insert into public.billing_provider_subscriptions(arena_id,price_id,environment,provider,provider_subscription_id,checkout_intent_id,status,current_period_start,current_period_end) values(a,price,'sandbox','abacatepay',pid||'-sub',intent,'active',now(),now()+interval '1 month') returning id into sub;
 insert into public.billing_invoices(arena_id,price_id,subscription_id,environment,provider,provider_invoice_id,amount_cents,status,period_start,period_end,paid_at) values(a,price,sub,'sandbox','abacatepay',pid||'-invoice',9990,'paid',now(),now()+interval '1 month',now()) returning id into inv;
 insert into public.billing_payments(arena_id,invoice_id,environment,provider,provider_payment_id,amount_cents,status,paid_at,method) values(a,inv,'sandbox','abacatepay',pid||'-payment',9990,'paid',now(),'CARD');
 insert into bc_public_private.billing_webhook_inbox(environment,provider,provider_event_id,event_type,payload_sha256) values('sandbox','abacatepay',pid,'test.completed',repeat('a',64));
 begin insert into bc_public_private.billing_webhook_inbox(environment,provider,provider_event_id,event_type,payload_sha256) values('sandbox','abacatepay',pid,'test.completed',repeat('a',64));raise exception 'Duplicate event accepted';exception when unique_violation then null;end;
 if (select status from public.arena_subscriptions where arena_id=a)<>'pilot' then raise exception 'Sandbox activated access';end if;
 perform set_config('request.jwt.claim.sub',u::text,true);execute 'set local role authenticated';
 if exists(select 1 from public.billing_invoices where arena_id=a) then raise exception 'Sandbox invoice visible';end if;
 begin insert into public.billing_checkout_intents(arena_id,price_id,external_id,amount_cents) values(a,price,pid||'-client',9990);raise exception 'Client writes';exception when insufficient_privilege then null;end;
 if has_table_privilege('authenticated','bc_public_private.billing_webhook_inbox','SELECT') or has_table_privilege('anon','public.billing_invoices','SELECT') then raise exception 'Private data grant';end if;
 execute 'reset role';raise exception using errcode='ZX001',message='rollback fixture';
 exception when sqlstate 'ZX001' then raise notice 'PASS: sandbox ledger isolation, price, ownership and idempotency constraints';end;
end $test$;
select 'PASS: financial ledger; fixture rolled back' as result;