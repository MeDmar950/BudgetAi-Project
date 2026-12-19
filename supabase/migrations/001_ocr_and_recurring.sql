-- BudgetAI: OCR Receipt Drafts & Recurring Bills Schema
-- Enforces tenant isolation (RLS on auth.uid() = owner_id),
-- draft isolation (is_draft = true until confirmed),
-- and duplicate-free cycle payments via UNIQUE (owner_id, bill_id, cycle_key).

create table if not exists public.receipt_drafts (
  id text primary key,
  owner_id uuid not null default auth.uid(),
  raw_ocr_text text not null default '',
  extracted_amount_minor bigint not null check (extracted_amount_minor > 0),
  currency_code text not null default 'EGP',
  detected_merchant text,
  detected_date timestamptz not null,
  suggested_category text,
  status text not null default 'draft'
    check (status in ('draft', 'confirmed', 'discarded')),
  is_draft boolean not null default true,
  image_path text,
  image_name text,
  linked_transaction_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (
    (status = 'draft' and is_draft = true)
    or (status in ('confirmed', 'discarded') and is_draft = false)
  )
);

alter table public.receipt_drafts enable row level security;

create policy "Users can only access their own receipt drafts"
  on public.receipt_drafts for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

create table if not exists public.recurring_bills (
  id text primary key,
  owner_id uuid not null default auth.uid(),
  name text not null,
  amount_minor bigint not null check (amount_minor > 0),
  currency_code text not null default 'EGP',
  category text not null default 'Other',
  account_id text,
  frequency text not null default 'monthly'
    check (frequency in ('monthly', 'quarterly', 'yearly')),
  day_of_month integer not null check (day_of_month between 1 and 28),
  is_active boolean not null default true,
  next_due_date timestamptz,
  last_paid_cycle_key text,
  last_paid_at timestamptz,
  last_payment_transaction_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.recurring_bills enable row level security;

create policy "Users can only access their own recurring bills"
  on public.recurring_bills for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

-- Duplicate-prevention payment ledger: enforces at most ONE payment per bill per cycle.
create table if not exists public.recurring_bill_payments (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid(),
  bill_id text not null references public.recurring_bills(id) on delete cascade,
  cycle_key text not null,
  transaction_id text not null,
  amount_minor bigint not null check (amount_minor > 0),
  paid_at timestamptz not null default now(),
  constraint uq_recurring_bill_cycle unique (owner_id, bill_id, cycle_key)
);

alter table public.recurring_bill_payments enable row level security;

create policy "Users can only access their own recurring bill payments"
  on public.recurring_bill_payments for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);
