-- BudgetAI Initial Schema, Triggers, Indexes, and Row-Level Security (RLS)
-- Financial Invariants:
--   1. Monetary amounts are exact integer minor units (piastres, 1 EGP = 100 piastres).
--   2. Zero-trust tenant isolation via PostgreSQL RLS on auth.uid().
--   3. Transfers require distinct source and destination accounts; non-transfers forbid destination_account_id.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------------------
-- Shared Trigger Functions
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.prevent_owner_id_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.owner_id IS DISTINCT FROM OLD.owner_id THEN
    RAISE EXCEPTION 'owner_id cannot be reassigned';
  END IF;
  RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. Profiles
-- ---------------------------------------------------------------------------

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text,
  default_locale text NOT NULL DEFAULT 'ar' CHECK (default_locale IN ('ar', 'en')),
  default_currency char(3) NOT NULL DEFAULT 'EGP' CHECK (default_currency ~ '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_profiles_set_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (
    NEW.id,
    NULLIF(btrim(COALESCE(NEW.raw_user_meta_data ->> 'display_name', '')), '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_select_own"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (id = (SELECT auth.uid()));

CREATE POLICY "profiles_insert_own"
  ON public.profiles
  FOR INSERT
  TO authenticated
  WITH CHECK (id = (SELECT auth.uid()));

CREATE POLICY "profiles_update_own"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. Accounts
-- ---------------------------------------------------------------------------

CREATE TABLE public.accounts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  account_type text NOT NULL DEFAULT 'cash' CHECK (account_type IN ('cash', 'bank', 'wallet', 'other')),
  currency_code char(3) NOT NULL DEFAULT 'EGP' CHECK (currency_code ~ '^[A-Z]{3}$'),
  opening_balance_minor bigint NOT NULL DEFAULT 0,
  is_archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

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
-- 3. Transactions
-- ---------------------------------------------------------------------------

CREATE TABLE public.transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  account_id uuid NOT NULL REFERENCES public.accounts(id) ON DELETE RESTRICT,
  destination_account_id uuid REFERENCES public.accounts(id) ON DELETE RESTRICT,
  type text NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  currency_code char(3) NOT NULL DEFAULT 'EGP' CHECK (currency_code ~ '^[A-Z]{3}$'),
  category text NOT NULL CHECK (char_length(btrim(category)) > 0),
  payee_or_merchant text,
  description text NOT NULL DEFAULT '',
  occurred_at timestamptz NOT NULL DEFAULT now(),
  is_draft boolean NOT NULL DEFAULT false,
  receipt_id uuid,
  transfer_group_id uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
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

CREATE INDEX idx_transactions_owner_occurred
  ON public.transactions (owner_id, occurred_at DESC);

CREATE INDEX idx_transactions_owner_account
  ON public.transactions (owner_id, account_id);

CREATE INDEX idx_transactions_owner_dest_account
  ON public.transactions (owner_id, destination_account_id)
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
  WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1
      FROM public.accounts a
      WHERE a.id = account_id
        AND a.owner_id = (SELECT auth.uid())
    )
    AND (
      destination_account_id IS NULL
      OR EXISTS (
        SELECT 1
        FROM public.accounts d
        WHERE d.id = destination_account_id
          AND d.owner_id = (SELECT auth.uid())
      )
    )
  );

CREATE POLICY "transactions_update_own"
  ON public.transactions
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1
      FROM public.accounts a
      WHERE a.id = account_id
        AND a.owner_id = (SELECT auth.uid())
    )
    AND (
      destination_account_id IS NULL
      OR EXISTS (
        SELECT 1
        FROM public.accounts d
        WHERE d.id = destination_account_id
          AND d.owner_id = (SELECT auth.uid())
      )
    )
  );

CREATE POLICY "transactions_delete_own"
  ON public.transactions
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 4. Budgets
-- ---------------------------------------------------------------------------

CREATE TABLE public.budgets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(btrim(name)) > 0),
  category text,
  limit_minor bigint NOT NULL CHECK (limit_minor > 0),
  currency_code char(3) NOT NULL DEFAULT 'EGP' CHECK (currency_code ~ '^[A-Z]{3}$'),
  period_type text NOT NULL DEFAULT 'monthly' CHECK (period_type IN ('weekly', 'monthly', 'yearly', 'custom')),
  period_start date NOT NULL,
  period_end date,
  alert_thresholds smallint[] NOT NULL DEFAULT '{80,100}',
  is_archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_budgets_period_dates CHECK (period_end IS NULL OR period_end >= period_start),
  CONSTRAINT chk_budgets_alert_thresholds CHECK (cardinality(alert_thresholds) > 0)
);

CREATE INDEX idx_budgets_owner_period
  ON public.budgets (owner_id, is_archived, period_start DESC);

CREATE TRIGGER trg_budgets_set_updated_at
  BEFORE UPDATE ON public.budgets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_budgets_prevent_owner_change
  BEFORE UPDATE ON public.budgets
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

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
