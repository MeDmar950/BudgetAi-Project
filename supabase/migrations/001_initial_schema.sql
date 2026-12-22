-- BudgetAI 001: Core Schema (accounts, transactions, budgets)
-- Built on feat/phase3-supabase-backup and aligned with current Dart domain models.
--
-- Financial & Security Invariants:
--   1. Monetary amounts are exact bigint minor units (piastres, 1 EGP = 100 piastres).
--      Only accounts.opening_balance_minor may be negative; all other amounts are > 0.
--   2. Balances and budget `spent` totals are derived from opening_balance_minor and
--      non-draft transactions; they are never stored as mutable columns.
--   3. Zero-trust tenant isolation via PostgreSQL RLS on auth.uid(), restricted to
--      the `authenticated` role. `anon` receives no privileges or policies.
--   4. Composite foreign keys (id, owner_id) make cross-user references structurally
--      impossible at the database level.
--   5. CamelCase Dart enum values map to snake_case SQL values:
--        AccountType.vodafoneCash -> 'vodafone_cash'
--        AccountType.instaPay     -> 'instapay'
--        (bank, cash, savings, other match verbatim)
--        TransactionType: income, expense, transfer (match verbatim)

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------------------
-- Shared Trigger Functions
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = pg_catalog.now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.prevent_owner_id_change()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.owner_id IS DISTINCT FROM OLD.owner_id THEN
    RAISE EXCEPTION 'owner_id cannot be reassigned' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. Accounts
-- ---------------------------------------------------------------------------

CREATE TABLE public.accounts (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(name)) > 0),
  name_ar text,
  type text NOT NULL DEFAULT 'cash' CHECK (
    type IN ('bank', 'cash', 'vodafone_cash', 'instapay', 'savings', 'other')
  ),
  opening_balance_minor bigint NOT NULL DEFAULT 0,
  subtitle text,
  subtitle_ar text,
  include_in_total boolean NOT NULL DEFAULT true,
  is_archived boolean NOT NULL DEFAULT false,
  currency_code text NOT NULL DEFAULT 'EGP' CHECK (currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_accounts_id_owner UNIQUE (id, owner_id)
);

CREATE INDEX idx_accounts_owner_id
  ON public.accounts (owner_id);

CREATE INDEX idx_accounts_owner_active
  ON public.accounts (owner_id, is_archived, created_at);

CREATE TRIGGER trg_accounts_set_updated_at
  BEFORE UPDATE ON public.accounts
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_accounts_prevent_owner_change
  BEFORE UPDATE ON public.accounts
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.accounts FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.accounts TO authenticated;

ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "accounts_select_own"
  ON public.accounts
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "accounts_insert_own"
  ON public.accounts
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "accounts_update_own"
  ON public.accounts
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "accounts_delete_own"
  ON public.accounts
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. Transactions
-- ---------------------------------------------------------------------------

CREATE TABLE public.transactions (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  account_id uuid NOT NULL,
  destination_account_id uuid,
  type text NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  currency_code text NOT NULL DEFAULT 'EGP' CHECK (currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  category text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(category)) > 0),
  description text NOT NULL DEFAULT '',
  occurred_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  is_draft boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_transactions_id_owner UNIQUE (id, owner_id),
  CONSTRAINT fk_transactions_account_owner
    FOREIGN KEY (account_id, owner_id)
    REFERENCES public.accounts (id, owner_id),
  CONSTRAINT fk_transactions_destination_account_owner
    FOREIGN KEY (destination_account_id, owner_id)
    REFERENCES public.accounts (id, owner_id),
  CONSTRAINT chk_transactions_transfer_accounts CHECK (
    (
      type = 'transfer'
      AND destination_account_id IS NOT NULL
      AND destination_account_id <> account_id
    )
    OR
    (
      type <> 'transfer'
      AND destination_account_id IS NULL
    )
  )
);

CREATE INDEX idx_transactions_owner_id
  ON public.transactions (owner_id);

CREATE INDEX idx_transactions_owner_occurred
  ON public.transactions (owner_id, occurred_at DESC);

CREATE INDEX idx_transactions_account_id
  ON public.transactions (account_id, owner_id);

CREATE INDEX idx_transactions_destination_account_id
  ON public.transactions (destination_account_id, owner_id)
  WHERE destination_account_id IS NOT NULL;

CREATE INDEX idx_transactions_owner_draft
  ON public.transactions (owner_id, is_draft)
  WHERE is_draft = true;

CREATE TRIGGER trg_transactions_set_updated_at
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_transactions_prevent_owner_change
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.transactions FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.transactions TO authenticated;

ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "transactions_select_own"
  ON public.transactions
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "transactions_insert_own"
  ON public.transactions
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "transactions_update_own"
  ON public.transactions
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "transactions_delete_own"
  ON public.transactions
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 3. Budgets
-- ---------------------------------------------------------------------------
-- Note: `spent` is intentionally NOT stored; calculate it dynamically from
-- non-draft expense transactions matching the budget's category and period.

CREATE TABLE public.budgets (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  category text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(category)) > 0),
  limit_minor bigint NOT NULL CHECK (limit_minor > 0),
  period text NOT NULL DEFAULT 'monthly' CHECK (period IN ('weekly', 'monthly', 'yearly')),
  currency_code text NOT NULL DEFAULT 'EGP' CHECK (currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_budgets_owner_id
  ON public.budgets (owner_id);

CREATE INDEX idx_budgets_owner_category_period
  ON public.budgets (owner_id, category, period);

CREATE TRIGGER trg_budgets_set_updated_at
  BEFORE UPDATE ON public.budgets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_budgets_prevent_owner_change
  BEFORE UPDATE ON public.budgets
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.budgets FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.budgets TO authenticated;

ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;

CREATE POLICY "budgets_select_own"
  ON public.budgets
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "budgets_insert_own"
  ON public.budgets
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "budgets_update_own"
  ON public.budgets
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "budgets_delete_own"
  ON public.budgets
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));
