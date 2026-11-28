-- M03.3a: separated financial ledger, sandbox isolation and future reconciliation.
-- No subscription activation from financial rows or webhooks. No payment calls.
create table public.billing_checkout_intents (
 id uuid primary key default gen_random_uuid(),
 arena_id uuid not null references public.arenas(id),
 price_id uuid not null references public.billing_plan_prices(id),
 environment text not null default 'sandbox' check(environment in ('sandbox','production')),
 provider text not null default 'abacatepay' check(provider='abacatepay'),
 external_id text not null check(char_length(external_id) between 8 and 128),
 provider_checkout_id text,
 amount_cents int not null check(amount_cents>0),currency text not null default 'BRL' check(currency='BRL'),
 status text not null default 'created' check(status in ('created','pending','completed','expired','failed','cancelled','needs_review')),
 created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 unique(environment,provider,external_id),unique(environment,provider,provider_checkout_id),
 unique(id,arena_id,price_id,environment,provider)
);
create table public.billing_provider_customers (
 arena_id uuid not null references public.arenas(id),
 environment text not null check(environment in ('sandbox','production')),
 provider text not null check(provider='abacatepay'),provider_customer_id text not null,
 created_at timestamptz not null default now(),
 primary key(arena_id,environment,provider),unique(environment,provider,provider_customer_id)
);
create table public.billing_provider_subscriptions (
 id uuid primary key default gen_random_uuid(),
 arena_id uuid not null,price_id uuid not null references public.billing_plan_prices(id),
 environment text not null check(environment in ('sandbox','production')),
 provider text not null check(provider='abacatepay'),
 provider_subscription_id text not null,checkout_intent_id uuid not null,
 status text not null check(status in ('pending','active','past_due','cancelled','expired','needs_review')),
 current_period_start timestamptz,current_period_end timestamptz,cancel_at_period_end boolean not null default false,
 reconciled_at timestamptz,created_at timestamptz not null default now(),
 foreign key(arena_id,environment,provider) references public.billing_provider_customers(arena_id,environment,provider),
 foreign key(checkout_intent_id,arena_id,price_id,environment,provider) references public.billing_checkout_intents(id,arena_id,price_id,environment,provider),
 unique(environment,provider,provider_subscription_id),unique(id,arena_id,price_id,environment,provider),
 check((current_period_start is null and current_period_end is null) or (current_period_start is not null and current_period_end>current_period_start))
);
create table public.billing_invoices (
 id uuid primary key default gen_random_uuid(),
 arena_id uuid not null,price_id uuid not null references public.billing_plan_prices(id),
 subscription_id uuid not null,
 environment text not null check(environment in ('sandbox','production')),provider text not null check(provider='abacatepay'),
 provider_invoice_id text not null,amount_cents int not null check(amount_cents>0),currency text not null default 'BRL' check(currency='BRL'),
 status text not null default 'pending' check(status in ('pending','paid','past_due','void','refunded','needs_review')),
 period_start timestamptz not null,period_end timestamptz not null check(period_end>period_start),
 due_at timestamptz,paid_at timestamptz,created_at timestamptz not null default now(),
 foreign key(subscription_id,arena_id,price_id,environment,provider) references public.billing_provider_subscriptions(id,arena_id,price_id,environment,provider),
 unique(environment,provider,provider_invoice_id),unique(subscription_id,period_start,period_end),
 unique(id,arena_id,environment,provider),
 check(status<>'paid' or paid_at is not null)
);
create table public.billing_payments (
 id uuid primary key default gen_random_uuid(),
 arena_id uuid not null,invoice_id uuid not null,
 environment text not null check(environment in ('sandbox','production')),provider text not null check(provider='abacatepay'),
 provider_payment_id text not null,amount_cents int not null check(amount_cents>0),currency text not null default 'BRL' check(currency='BRL'),
 status text not null check(status in ('pending','paid','failed','refunded','needs_review')),
 method text check(method in ('CARD','PIX')),paid_at timestamptz,created_at timestamptz not null default now(),
 foreign key(invoice_id,arena_id,environment,provider) references public.billing_invoices(id,arena_id,environment,provider),
 unique(environment,provider,provider_payment_id),check(status<>'paid' or paid_at is not null)
);
create table bc_public_private.billing_webhook_inbox (
 id uuid primary key default gen_random_uuid(),
 environment text not null check(environment in ('sandbox','production')),provider text not null check(provider='abacatepay'),
 provider_event_id text not null,event_type text not null,payload_sha256 text not null check(payload_sha256 ~ '^[0-9a-f]{64}$'),
 status text not null default 'received' check(status in ('received','processed','ignored','needs_review','failed')),
 received_at timestamptz not null default now(),processed_at timestamptz,
 unique(environment,provider,provider_event_id)
);
create index billing_checkout_owner_idx on public.billing_checkout_intents(arena_id,created_at desc);
create index billing_provider_subscription_arena_idx on public.billing_provider_subscriptions(arena_id,environment);
create index billing_invoice_arena_idx on public.billing_invoices(arena_id,environment,created_at desc);
create index billing_payment_invoice_idx on public.billing_payments(invoice_id,arena_id,environment,provider);
alter table public.billing_checkout_intents enable row level security;
alter table public.billing_provider_customers enable row level security;
alter table public.billing_provider_subscriptions enable row level security;
alter table public.billing_invoices enable row level security;
alter table public.billing_payments enable row level security;
alter table bc_public_private.billing_webhook_inbox enable row level security;
revoke all on public.billing_checkout_intents,public.billing_provider_customers,public.billing_provider_subscriptions,public.billing_invoices,public.billing_payments,bc_public_private.billing_webhook_inbox from public,anon,authenticated;
grant select on public.billing_invoices to authenticated;
create policy billing_invoice_owner on public.billing_invoices for select to authenticated using(environment='production' and exists(select 1 from public.arenas a where a.id=arena_id and a.owner_id=(select auth.uid())));
-- Guard the entire ledger from production writes until real payment activation is explicitly authorized.
create function bc_public_private.guard_financial_sandbox() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if new.environment<>'sandbox' then raise exception 'Production billing not enabled' using errcode='42501';end if;
 return new;
end $$;
revoke all on function bc_public_private.guard_financial_sandbox() from public,anon,authenticated;
create trigger billing_checkout_sandbox before insert or update on public.billing_checkout_intents for each row execute function bc_public_private.guard_financial_sandbox();
create trigger billing_customer_sandbox before insert or update on public.billing_provider_customers for each row execute function bc_public_private.guard_financial_sandbox();
create trigger billing_subscription_sandbox before insert or update on public.billing_provider_subscriptions for each row execute function bc_public_private.guard_financial_sandbox();
create trigger billing_invoice_sandbox before insert or update on public.billing_invoices for each row execute function bc_public_private.guard_financial_sandbox();
create trigger billing_payment_sandbox before insert or update on public.billing_payments for each row execute function bc_public_private.guard_financial_sandbox();
create trigger billing_webhook_sandbox before insert or update on bc_public_private.billing_webhook_inbox for each row execute function bc_public_private.guard_financial_sandbox();
create function bc_public_private.guard_checkout_price() returns trigger language plpgsql security invoker set search_path='' as $$
begin
 if not exists(select 1 from public.billing_plan_prices pr join public.billing_plans pl on pl.id=pr.plan_id where pr.id=new.price_id and pr.amount_cents=new.amount_cents and pr.currency=new.currency and not pl.planned and pr.amount_cents>0) then raise exception 'Checkout price mismatch' using errcode='23514';end if;
 if tg_op='UPDATE' then if (new.arena_id,new.price_id,new.environment,new.provider,new.external_id,new.amount_cents,new.currency) is distinct from (old.arena_id,old.price_id,old.environment,old.provider,old.external_id,old.amount_cents,old.currency) then raise exception 'Immutable checkout identity';end if;end if;
 new.updated_at:=now();return new;
end $$;
revoke all on function bc_public_private.guard_checkout_price() from public,anon,authenticated;
create trigger billing_checkout_price before insert or update on public.billing_checkout_intents for each row execute function bc_public_private.guard_checkout_price();
