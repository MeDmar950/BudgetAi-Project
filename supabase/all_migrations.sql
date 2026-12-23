-- ============================================================================
-- 001_initial_schema.sql
-- ============================================================================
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


-- ============================================================================
-- 002_atomic_transfers.sql
-- ============================================================================
-- BudgetAI 002: Atomic Transfers (UNRESOLVED DECISION 005 implementation)
-- Built on feat/phase3-supabase-backup with tightened security & idempotency:
--   1. Single-row transfer matching Dart `Transaction` (source + destination).
--   2. SECURITY INVOKER with empty search_path (`SET search_path = ''`), so RLS
--      always runs as the calling authenticated user.
--   3. Idempotent retries via per-owner unique `client_request_id`.
--   4. Validates ownership, non-archived status, distinct accounts, shared
--      currency, and strictly positive amount_minor.
--   5. Intentionally omits any insufficient-funds rule (none agreed yet).

ALTER TABLE public.transactions
  ADD COLUMN client_request_id uuid;

ALTER TABLE public.transactions
  ADD CONSTRAINT uq_transactions_owner_client_request
  UNIQUE (owner_id, client_request_id);

CREATE OR REPLACE FUNCTION public.create_transfer(
  p_source_account_id uuid,
  p_destination_account_id uuid,
  p_amount_minor bigint,
  p_category text DEFAULT 'Transfer',
  p_description text DEFAULT '',
  p_occurred_at timestamptz DEFAULT pg_catalog.now(),
  p_currency_code text DEFAULT 'EGP',
  p_client_request_id uuid DEFAULT NULL
)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_first_id uuid;
  v_second_id uuid;
  v_source public.accounts%ROWTYPE;
  v_destination public.accounts%ROWTYPE;
  v_transfer public.transactions%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_amount_minor IS NULL OR p_amount_minor <= 0 THEN
    RAISE EXCEPTION 'Transfer amount_minor must be strictly positive' USING ERRCODE = '22023';
  END IF;

  IF p_source_account_id IS NULL OR p_destination_account_id IS NULL THEN
    RAISE EXCEPTION 'Both source and destination account IDs are required' USING ERRCODE = '22023';
  END IF;

  IF p_source_account_id = p_destination_account_id THEN
    RAISE EXCEPTION 'Source and destination accounts must be distinct' USING ERRCODE = '22023';
  END IF;

  IF p_category IS NULL OR pg_catalog.char_length(pg_catalog.btrim(p_category)) = 0 THEN
    RAISE EXCEPTION 'Category must be non-empty' USING ERRCODE = '22023';
  END IF;

  IF p_currency_code IS NULL OR NOT (p_currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$') THEN
    RAISE EXCEPTION 'Invalid ISO 4217 currency code' USING ERRCODE = '22023';
  END IF;

  -- Fast idempotency check before locking accounts on retry.
  IF p_client_request_id IS NOT NULL THEN
    SELECT * INTO v_transfer
    FROM public.transactions
    WHERE owner_id = v_user_id
      AND client_request_id = p_client_request_id;

    IF FOUND THEN
      RETURN v_transfer;
    END IF;
  END IF;

  -- Deterministic lock ordering prevents deadlocks on concurrent opposing transfers.
  v_first_id := LEAST(p_source_account_id, p_destination_account_id);
  v_second_id := GREATEST(p_source_account_id, p_destination_account_id);

  PERFORM 1
  FROM public.accounts
  WHERE id IN (v_first_id, v_second_id)
    AND owner_id = v_user_id
  ORDER BY id
  FOR UPDATE;

  SELECT * INTO v_source
  FROM public.accounts
  WHERE id = p_source_account_id
    AND owner_id = v_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Source account not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_destination
  FROM public.accounts
  WHERE id = p_destination_account_id
    AND owner_id = v_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Destination account not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  IF v_source.is_archived OR v_destination.is_archived THEN
    RAISE EXCEPTION 'Cannot transfer using archived accounts' USING ERRCODE = '22023';
  END IF;

  IF v_source.currency_code <> v_destination.currency_code
     OR v_source.currency_code <> p_currency_code THEN
    RAISE EXCEPTION 'Currency mismatch across transfer accounts' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.transactions (
    owner_id,
    account_id,
    destination_account_id,
    type,
    amount_minor,
    currency_code,
    category,
    description,
    occurred_at,
    is_draft,
    client_request_id
  )
  VALUES (
    v_user_id,
    p_source_account_id,
    p_destination_account_id,
    'transfer',
    p_amount_minor,
    p_currency_code,
    pg_catalog.btrim(p_category),
    COALESCE(p_description, ''),
    COALESCE(p_occurred_at, pg_catalog.now()),
    false,
    p_client_request_id
  )
  ON CONFLICT (owner_id, client_request_id) DO NOTHING
  RETURNING * INTO v_transfer;

  -- Handle concurrent duplicate retry cleanly by returning the existing row.
  IF NOT FOUND AND p_client_request_id IS NOT NULL THEN
    SELECT * INTO v_transfer
    FROM public.transactions
    WHERE owner_id = v_user_id
      AND client_request_id = p_client_request_id;
  END IF;

  RETURN v_transfer;
END;
$$;

REVOKE ALL ON FUNCTION public.create_transfer(uuid, uuid, bigint, text, text, timestamptz, text, uuid)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.create_transfer(uuid, uuid, bigint, text, text, timestamptz, text, uuid)
  TO authenticated;


-- ============================================================================
-- 003_recurring_and_ocr.sql
-- ============================================================================
-- BudgetAI 003: Recurring Bills and OCR Receipt Drafts
--
-- Invariants:
--   1. `recurring_bills.day_of_month` is constrained to 1-28 to avoid month-end
--      edge cases pending UNRESOLVED DECISION 002.
--   2. `receipt_drafts` are isolated drafts (ADR-003). They NEVER affect balances,
--      and there is intentionally NO trigger that creates transactions from drafts.
--   3. `receipt_image_path` stores a private storage object path only, never a
--      public http(s) URL. Image uploading is out of scope for this migration.
--   4. Composite foreign keys enforce same-owner references across tables.
--   5. Enum mappings match Dart verbatim:
--        BillFrequency:      monthly, quarterly, yearly
--        ReceiptDraftStatus: draft, confirmed, discarded

-- ---------------------------------------------------------------------------
-- 1. Recurring Bills
-- ---------------------------------------------------------------------------

CREATE TABLE public.recurring_bills (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(name)) > 0),
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  currency_code text NOT NULL DEFAULT 'EGP' CHECK (currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  category text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(category)) > 0),
  frequency text NOT NULL DEFAULT 'monthly' CHECK (frequency IN ('monthly', 'quarterly', 'yearly')),
  day_of_month smallint NOT NULL CHECK (day_of_month BETWEEN 1 AND 28),
  is_active boolean NOT NULL DEFAULT true,
  next_due_date date,
  linked_account_id uuid,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_recurring_bills_account_owner
    FOREIGN KEY (linked_account_id, owner_id)
    REFERENCES public.accounts (id, owner_id)
    ON DELETE SET NULL (linked_account_id)
);

CREATE INDEX idx_recurring_bills_owner_id
  ON public.recurring_bills (owner_id);

CREATE INDEX idx_recurring_bills_owner_active_due
  ON public.recurring_bills (owner_id, is_active, next_due_date);

CREATE INDEX idx_recurring_bills_linked_account_id
  ON public.recurring_bills (linked_account_id, owner_id)
  WHERE linked_account_id IS NOT NULL;

CREATE TRIGGER trg_recurring_bills_set_updated_at
  BEFORE UPDATE ON public.recurring_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_recurring_bills_prevent_owner_change
  BEFORE UPDATE ON public.recurring_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.recurring_bills FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.recurring_bills TO authenticated;

ALTER TABLE public.recurring_bills ENABLE ROW LEVEL SECURITY;

CREATE POLICY "recurring_bills_select_own"
  ON public.recurring_bills
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "recurring_bills_insert_own"
  ON public.recurring_bills
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "recurring_bills_update_own"
  ON public.recurring_bills
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "recurring_bills_delete_own"
  ON public.recurring_bills
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. Receipt Drafts (OCR)
-- ---------------------------------------------------------------------------

CREATE TABLE public.receipt_drafts (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  raw_ocr_text text NOT NULL DEFAULT '',
  extracted_amount_minor bigint CHECK (extracted_amount_minor IS NULL OR extracted_amount_minor > 0),
  currency_code text NOT NULL DEFAULT 'EGP' CHECK (currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  detected_merchant text,
  detected_date timestamptz NOT NULL DEFAULT pg_catalog.now(),
  suggested_category text,
  receipt_image_path text CHECK (
    receipt_image_path IS NULL
    OR (
      pg_catalog.char_length(pg_catalog.btrim(receipt_image_path)) > 0
      AND NOT (receipt_image_path OPERATOR(pg_catalog.~*) '^https?://')
    )
  ),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'confirmed', 'discarded')),
  linked_transaction_id uuid,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_receipt_drafts_transaction_owner
    FOREIGN KEY (linked_transaction_id, owner_id)
    REFERENCES public.transactions (id, owner_id)
    ON DELETE SET NULL (linked_transaction_id)
);

CREATE INDEX idx_receipt_drafts_owner_id
  ON public.receipt_drafts (owner_id);

CREATE INDEX idx_receipt_drafts_owner_status
  ON public.receipt_drafts (owner_id, status, created_at DESC);

CREATE INDEX idx_receipt_drafts_linked_transaction_id
  ON public.receipt_drafts (linked_transaction_id, owner_id)
  WHERE linked_transaction_id IS NOT NULL;

CREATE TRIGGER trg_receipt_drafts_set_updated_at
  BEFORE UPDATE ON public.receipt_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_receipt_drafts_prevent_owner_change
  BEFORE UPDATE ON public.receipt_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.receipt_drafts FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.receipt_drafts TO authenticated;

ALTER TABLE public.receipt_drafts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "receipt_drafts_select_own"
  ON public.receipt_drafts
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "receipt_drafts_insert_own"
  ON public.receipt_drafts
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "receipt_drafts_update_own"
  ON public.receipt_drafts
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

CREATE POLICY "receipt_drafts_delete_own"
  ON public.receipt_drafts
  FOR DELETE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));


-- ============================================================================
-- 004_profiles_and_categories.sql
-- ============================================================================
-- BudgetAI 004: User Profiles & Categories
--
-- Design & Security Notes:
--   1. `profiles` mirrors `auth.users` 1:1 with user preferences (locale, theme,
--      default currency, notifications). Users may SELECT and UPDATE only their
--      own row; direct INSERT and DELETE through the API are blocked.
--   2. `handle_new_user()` is the ONLY SECURITY DEFINER function in the schema.
--      Reason: it runs as a trigger on `auth.users` during sign-up before an
--      authenticated session exists, so it needs elevated privileges to insert
--      the initial row into `public.profiles`. It sets an empty `search_path`,
--      uses `pg_catalog`-qualified calls, and uses `ON CONFLICT DO NOTHING` so
--      it never blocks sign-up.
--   3. Display name resolution order matches Supabase email and Google OAuth:
--      `display_name` -> `full_name` -> `name` -> email prefix before `@`.
--   4. `categories` supports system rows (`owner_id IS NULL`, read-only to API)
--      plus user-owned custom rows.
--   5. Existing `category` text columns on `transactions`, `budgets`,
--      `recurring_bills`, and `receipt_drafts` intentionally remain text with
--      no foreign key or strict check so Dart models and historical rows stay
--      compatible.
--
-- Canonical Category Mapping (existing app strings -> canonical `name_en`):
--   - 'Food & Dining', 'Dining & Drinks'         -> 'Dining & Drinks'
--   - 'Food & Groceries', 'Groceries'            -> 'Groceries'
--   - 'Transportation', 'Transport'              -> 'Transport'
--   - 'Housing', 'Housing & Utilities'           -> 'Housing'
--   - 'Utilities', 'Bills & Utilities'           -> 'Utilities'
--   - 'Shopping'                                 -> 'Shopping'
--   - 'Entertainment'                            -> 'Entertainment'
--   - 'Subscriptions'                            -> 'Subscriptions'
--   - 'Health & Medical'                         -> 'Health & Medical'
--   - 'Salary'                                   -> 'Salary'
--   - 'Freelance'                                -> 'Freelance'
--   - 'Transfer'                                 -> 'Transfer'
--   - 'Other'                                    -> 'Other'

-- ---------------------------------------------------------------------------
-- 1. Profiles
-- ---------------------------------------------------------------------------

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL DEFAULT '',
  avatar_url text,
  locale text NOT NULL DEFAULT 'ar' CHECK (locale IN ('ar', 'en')),
  theme_mode text NOT NULL DEFAULT 'dark' CHECK (theme_mode IN ('dark', 'light', 'system')),
  default_currency text NOT NULL DEFAULT 'EGP' CHECK (default_currency OPERATOR(pg_catalog.~) '^[A-Z]{3}$'),
  notifications_enabled boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE TRIGGER trg_profiles_set_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_profile_id_change()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'profile id cannot be reassigned' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_prevent_id_change
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_profile_id_change();

REVOKE ALL ON TABLE public.profiles FROM PUBLIC, anon, authenticated;
GRANT SELECT, UPDATE ON TABLE public.profiles TO authenticated;

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_select_own"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (id = (SELECT auth.uid()));

CREATE POLICY "profiles_update_own"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. Sign-up Trigger (ONLY SECURITY DEFINER exception) & Backfill
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_display_name text;
  v_avatar_url text;
BEGIN
  v_display_name := COALESCE(
    NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data ->> 'display_name'), ''),
    NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data ->> 'full_name'), ''),
    NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data ->> 'name'), ''),
    NULLIF(pg_catalog.split_part(COALESCE(NEW.email, ''), '@', 1), ''),
    ''
  );

  v_avatar_url := NULLIF(
    pg_catalog.btrim(
      COALESCE(
        NEW.raw_user_meta_data ->> 'avatar_url',
        NEW.raw_user_meta_data ->> 'picture',
        ''
      )
    ),
    ''
  );

  INSERT INTO public.profiles (id, display_name, avatar_url)
  VALUES (NEW.id, v_display_name, v_avatar_url)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- One-time backfill for users created before migration 004.
INSERT INTO public.profiles (id, display_name, avatar_url)
SELECT
  u.id,
  COALESCE(
    NULLIF(pg_catalog.btrim(u.raw_user_meta_data ->> 'display_name'), ''),
    NULLIF(pg_catalog.btrim(u.raw_user_meta_data ->> 'full_name'), ''),
    NULLIF(pg_catalog.btrim(u.raw_user_meta_data ->> 'name'), ''),
    NULLIF(pg_catalog.split_part(COALESCE(u.email, ''), '@', 1), ''),
    ''
  ),
  NULLIF(
    pg_catalog.btrim(
      COALESCE(
        u.raw_user_meta_data ->> 'avatar_url',
        u.raw_user_meta_data ->> 'picture',
        ''
      )
    ),
    ''
  )
FROM auth.users u
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 3. Categories (system + per-user custom)
-- ---------------------------------------------------------------------------

CREATE TABLE public.categories (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name_key text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(name_key)) > 0),
  name_en text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(name_en)) > 0),
  name_ar text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(name_ar)) > 0),
  transaction_type text NOT NULL DEFAULT 'expense' CHECK (
    transaction_type IN ('income', 'expense', 'transfer', 'both')
  ),
  icon_key text NOT NULL DEFAULT 'category',
  color_token text NOT NULL DEFAULT 'slate',
  is_archived boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_categories_id_owner UNIQUE (id, owner_id)
);

CREATE INDEX idx_categories_owner_id
  ON public.categories (owner_id);

-- Enforce case-insensitive uniqueness per owner (treating NULL system owner as
-- the zero UUID sentinel so system names cannot duplicate each other either).
CREATE UNIQUE INDEX uq_categories_owner_name_en_ci
  ON public.categories (
    COALESCE(owner_id, '00000000-0000-0000-0000-000000000000'::uuid),
    pg_catalog.lower(pg_catalog.btrim(name_en))
  );

CREATE UNIQUE INDEX uq_categories_owner_name_key_ci
  ON public.categories (
    COALESCE(owner_id, '00000000-0000-0000-0000-000000000000'::uuid),
    pg_catalog.lower(pg_catalog.btrim(name_key))
  );

CREATE TRIGGER trg_categories_set_updated_at
  BEFORE UPDATE ON public.categories
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_categories_prevent_owner_change
  BEFORE UPDATE ON public.categories
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.categories FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.categories TO authenticated;

ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

CREATE POLICY "categories_select_system_or_own"
  ON public.categories
  FOR SELECT
  TO authenticated
  USING (owner_id IS NULL OR owner_id = (SELECT auth.uid()));

CREATE POLICY "categories_insert_own"
  ON public.categories
  FOR INSERT
  TO authenticated
  WITH CHECK (owner_id IS NOT NULL AND owner_id = (SELECT auth.uid()));

CREATE POLICY "categories_update_own"
  ON public.categories
  FOR UPDATE
  TO authenticated
  USING (owner_id IS NOT NULL AND owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id IS NOT NULL AND owner_id = (SELECT auth.uid()));

CREATE POLICY "categories_delete_own"
  ON public.categories
  FOR DELETE
  TO authenticated
  USING (owner_id IS NOT NULL AND owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 4. Seed System Categories
-- ---------------------------------------------------------------------------

INSERT INTO public.categories (owner_id, name_key, name_en, name_ar, transaction_type, icon_key, color_token)
VALUES
  (NULL, 'dining_drinks',   'Dining & Drinks',   'Ø·Ø¹Ø§Ù… ÙˆÙ…Ø´Ø±ÙˆØ¨Ø§Øª',  'expense',  'local_cafe',     'amber'),
  (NULL, 'groceries',       'Groceries',         'Ø¨Ù‚Ø§Ù„Ø©',          'expense',  'shopping_cart',  'emerald'),
  (NULL, 'transport',       'Transport',         'Ù…ÙˆØ§ØµÙ„Ø§Øª',        'expense',  'directions_car', 'blue'),
  (NULL, 'housing',         'Housing',           'Ø³ÙƒÙ†',            'expense',  'home',           'indigo'),
  (NULL, 'utilities',       'Utilities',         'Ù…Ø±Ø§ÙÙ‚ ÙˆÙÙˆØ§ØªÙŠØ±',  'expense',  'bolt',           'cyan'),
  (NULL, 'shopping',        'Shopping',          'ØªØ³ÙˆÙ‚',           'expense',  'local_offer',    'pink'),
  (NULL, 'entertainment',   'Entertainment',     'ØªØ±ÙÙŠÙ‡',          'expense',  'movie',          'purple'),
  (NULL, 'subscriptions',   'Subscriptions',     'Ø§Ø´ØªØ±Ø§ÙƒØ§Øª',       'expense',  'tv',             'violet'),
  (NULL, 'health_medical',  'Health & Medical',  'ØµØ­Ø© ÙˆØ¹Ù„Ø§Ø¬',      'expense',  'medical',        'rose'),
  (NULL, 'salary',          'Salary',            'Ø±Ø§ØªØ¨',           'income',   'payments',       'green'),
  (NULL, 'freelance',       'Freelance',         'Ø¹Ù…Ù„ Ø­Ø±',         'income',   'work',           'teal'),
  (NULL, 'transfer',        'Transfer',          'ØªØ­ÙˆÙŠÙ„',          'transfer', 'swap_horiz',     'slate'),
  (NULL, 'other',           'Other',             'Ø£Ø®Ø±Ù‰',           'both',     'category',       'gray')
ON CONFLICT (
  COALESCE(owner_id, '00000000-0000-0000-0000-000000000000'::uuid),
  pg_catalog.lower(pg_catalog.btrim(name_key))
) DO NOTHING;


-- ============================================================================
-- 005_ledger_views_and_rpcs.sql
-- ============================================================================
-- BudgetAI 005: Ledger Views, Budget Thresholds & Import RPC
--
-- Financial Invariants:
--   1. All monetary values remain exact `bigint` minor units (no float/numeric).
--   2. Draft transactions (`is_draft = true`) are excluded from every balance,
--      budget total, and cash flow total (ADR-003).
--   3. Transfers are excluded from income, expense, and budget totals (ADR-002),
--      while debiting source account and crediting destination account.
--   4. Views run with `security_invoker = true` and RPCs run with
--      `SECURITY INVOKER` and empty `search_path`, so RLS always applies.

-- ---------------------------------------------------------------------------
-- 1. Budgets constraints (threshold + uniqueness)
-- ---------------------------------------------------------------------------

ALTER TABLE public.budgets
  ADD COLUMN alert_threshold_percent smallint NOT NULL DEFAULT 80
  CHECK (alert_threshold_percent BETWEEN 1 AND 100);

ALTER TABLE public.budgets
  ADD CONSTRAINT uq_budgets_owner_category_period_currency
  UNIQUE (owner_id, category, period, currency_code);

-- ---------------------------------------------------------------------------
-- 2. View: account_balances
-- ---------------------------------------------------------------------------

CREATE OR REPLACE VIEW public.account_balances
WITH (security_invoker = true) AS
SELECT
  a.id AS account_id,
  a.owner_id,
  a.name,
  a.name_ar,
  a.type,
  a.currency_code,
  a.include_in_total,
  a.is_archived,
  a.opening_balance_minor,
  (
    a.opening_balance_minor
    + COALESCE(
      (
        SELECT pg_catalog.sum(
          CASE
            WHEN t.type = 'income' AND t.account_id = a.id THEN t.amount_minor
            WHEN t.type = 'expense' AND t.account_id = a.id THEN -t.amount_minor
            WHEN t.type = 'transfer' AND t.account_id = a.id THEN -t.amount_minor
            WHEN t.type = 'transfer' AND t.destination_account_id = a.id THEN t.amount_minor
            ELSE 0::bigint
          END
        )::bigint
        FROM public.transactions t
        WHERE t.owner_id = a.owner_id
          AND t.is_draft = false
          AND (t.account_id = a.id OR t.destination_account_id = a.id)
      ),
      0::bigint
    )
  )::bigint AS balance_minor
FROM public.accounts a;

REVOKE ALL ON TABLE public.account_balances FROM PUBLIC, anon;
GRANT SELECT ON TABLE public.account_balances TO authenticated;

-- ---------------------------------------------------------------------------
-- 3. RPC: budget_progress
-- ---------------------------------------------------------------------------
-- Matches app thresholds:
--   - 'safe'    : below alert_threshold_percent (default 80%)
--   - 'warning' : >= alert_threshold_percent and <= 100%
--   - 'over'    : > 100%
-- Uses exact overflow-proof bigint ceiling math for threshold comparisons.

CREATE OR REPLACE FUNCTION public.budget_progress(
  p_period_start date,
  p_period_end date
)
RETURNS TABLE (
  budget_id uuid,
  category text,
  period text,
  currency_code text,
  limit_minor bigint,
  spent_minor bigint,
  remaining_minor bigint,
  alert_threshold_percent smallint,
  progress_status text
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_start timestamptz;
  v_end_exclusive timestamptz;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_period_start IS NULL OR p_period_end IS NULL OR p_period_end < p_period_start THEN
    RAISE EXCEPTION 'Valid period start and end dates are required' USING ERRCODE = '22023';
  END IF;

  v_start := (p_period_start::timestamp AT TIME ZONE 'UTC');
  v_end_exclusive := ((p_period_end + 1)::timestamp AT TIME ZONE 'UTC');

  RETURN QUERY
  SELECT
    b.id AS budget_id,
    b.category,
    b.period,
    b.currency_code,
    b.limit_minor,
    COALESCE(pg_catalog.sum(t.amount_minor), 0::bigint)::bigint AS spent_minor,
    (b.limit_minor - COALESCE(pg_catalog.sum(t.amount_minor), 0::bigint))::bigint AS remaining_minor,
    b.alert_threshold_percent,
    CASE
      WHEN COALESCE(pg_catalog.sum(t.amount_minor), 0::bigint) > b.limit_minor THEN 'over'
      WHEN COALESCE(pg_catalog.sum(t.amount_minor), 0::bigint) >= (
        ((b.limit_minor / 100) * b.alert_threshold_percent)
        + (((b.limit_minor % 100) * b.alert_threshold_percent + 99) / 100)
      ) THEN 'warning'
      ELSE 'safe'
    END AS progress_status
  FROM public.budgets b
  LEFT JOIN public.transactions t
    ON t.owner_id = b.owner_id
   AND t.type = 'expense'
   AND t.is_draft = false
   AND t.currency_code = b.currency_code
   AND pg_catalog.lower(pg_catalog.btrim(t.category)) = pg_catalog.lower(pg_catalog.btrim(b.category))
   AND t.occurred_at >= v_start
   AND t.occurred_at < v_end_exclusive
  WHERE b.owner_id = v_user_id
  GROUP BY b.id, b.category, b.period, b.currency_code, b.limit_minor, b.alert_threshold_percent
  ORDER BY b.category;
END;
$$;

REVOKE ALL ON FUNCTION public.budget_progress(date, date) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.budget_progress(date, date) TO authenticated;

-- ---------------------------------------------------------------------------
-- 4. RPC: cash_flow_summary
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.cash_flow_summary(
  p_from timestamptz,
  p_to timestamptz
)
RETURNS TABLE (
  currency_code text,
  income_minor bigint,
  expense_minor bigint,
  net_minor bigint,
  expense_by_category jsonb
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_row_count integer;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_from IS NULL OR p_to IS NULL OR p_to < p_from THEN
    RAISE EXCEPTION 'Valid time window is required' USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  WITH scoped AS (
    SELECT t.currency_code, t.type, t.category, t.amount_minor
    FROM public.transactions t
    WHERE t.owner_id = v_user_id
      AND t.is_draft = false
      AND t.type IN ('income', 'expense')
      AND t.occurred_at >= p_from
      AND t.occurred_at <= p_to
  ),
  totals AS (
    SELECT
      s.currency_code,
      COALESCE(pg_catalog.sum(CASE WHEN s.type = 'income' THEN s.amount_minor ELSE 0::bigint END), 0::bigint)::bigint AS income_minor,
      COALESCE(pg_catalog.sum(CASE WHEN s.type = 'expense' THEN s.amount_minor ELSE 0::bigint END), 0::bigint)::bigint AS expense_minor
    FROM scoped s
    GROUP BY s.currency_code
  ),
  cat_totals AS (
    SELECT
      s.currency_code,
      s.category,
      pg_catalog.sum(s.amount_minor)::bigint AS amount_minor
    FROM scoped s
    WHERE s.type = 'expense'
    GROUP BY s.currency_code, s.category
  ),
  cat_json AS (
    SELECT
      c.currency_code,
      pg_catalog.jsonb_agg(
        pg_catalog.jsonb_build_object(
          'category', c.category,
          'amount_minor', c.amount_minor
        )
        ORDER BY c.amount_minor DESC, c.category ASC
      ) AS expense_by_category
    FROM cat_totals c
    GROUP BY c.currency_code
  )
  SELECT
    tot.currency_code,
    tot.income_minor,
    tot.expense_minor,
    (tot.income_minor - tot.expense_minor)::bigint AS net_minor,
    COALESCE(cj.expense_by_category, '[]'::jsonb) AS expense_by_category
  FROM totals tot
  LEFT JOIN cat_json cj ON cj.currency_code = tot.currency_code
  ORDER BY tot.currency_code;

  GET DIAGNOSTICS v_row_count = ROW_COUNT;
  IF v_row_count = 0 THEN
    RETURN QUERY
    SELECT 'EGP'::text, 0::bigint, 0::bigint, 0::bigint, '[]'::jsonb;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.cash_flow_summary(timestamptz, timestamptz) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cash_flow_summary(timestamptz, timestamptz) TO authenticated;

-- ---------------------------------------------------------------------------
-- 5. RPC: import_transactions (CSV batch import, max 500 rows)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.import_transactions(
  p_rows jsonb
)
RETURNS TABLE (
  inserted_count integer,
  skipped_count integer
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_len integer;
  v_row jsonb;
  v_idx integer := 0;
  v_account_id uuid;
  v_account public.accounts%ROWTYPE;
  v_type text;
  v_amount_text text;
  v_amount_minor bigint;
  v_category text;
  v_description text;
  v_currency_code text;
  v_occurred_at timestamptz;
  v_client_request_id uuid;
  v_inserted integer := 0;
  v_skipped integer := 0;
  v_rows_affected integer := 0;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_rows IS NULL OR pg_catalog.jsonb_typeof(p_rows) <> 'array' THEN
    RAISE EXCEPTION 'p_rows must be a JSON array' USING ERRCODE = '22023';
  END IF;

  v_len := pg_catalog.jsonb_array_length(p_rows);
  IF v_len > 500 THEN
    RAISE EXCEPTION 'Import batch exceeds maximum of 500 rows' USING ERRCODE = '22023';
  END IF;

  FOR v_row IN SELECT * FROM pg_catalog.jsonb_array_elements(p_rows)
  LOOP
    v_idx := v_idx + 1;

    IF pg_catalog.jsonb_typeof(v_row) <> 'object' THEN
      RAISE EXCEPTION 'Row % must be a JSON object', v_idx USING ERRCODE = '22023';
    END IF;

    BEGIN
      v_account_id := (v_row ->> 'account_id')::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'Row % has invalid account_id', v_idx USING ERRCODE = '22023';
    END;

    IF v_account_id IS NULL THEN
      RAISE EXCEPTION 'Row % missing account_id', v_idx USING ERRCODE = '22023';
    END IF;

    SELECT * INTO v_account
    FROM public.accounts
    WHERE id = v_account_id
      AND owner_id = v_user_id;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Row % references an unauthorized or missing account', v_idx USING ERRCODE = '42501';
    END IF;

    IF v_account.is_archived THEN
      RAISE EXCEPTION 'Row % references an archived account', v_idx USING ERRCODE = '22023';
    END IF;

    v_type := pg_catalog.lower(pg_catalog.btrim(COALESCE(v_row ->> 'type', '')));
    IF v_type NOT IN ('income', 'expense') THEN
      RAISE EXCEPTION 'Row % type must be income or expense (transfers are not allowed)', v_idx
        USING ERRCODE = '22023';
    END IF;

    v_amount_text := pg_catalog.btrim(COALESCE(v_row ->> 'amount_minor', ''));
    IF NOT (v_amount_text OPERATOR(pg_catalog.~) '^[0-9]+$') THEN
      RAISE EXCEPTION 'Row % amount_minor must be a strictly positive integer', v_idx
        USING ERRCODE = '22023';
    END IF;

    v_amount_minor := v_amount_text::bigint;
    IF v_amount_minor <= 0 THEN
      RAISE EXCEPTION 'Row % amount_minor must be strictly positive', v_idx
        USING ERRCODE = '22023';
    END IF;

    v_category := pg_catalog.btrim(COALESCE(v_row ->> 'category', ''));
    IF pg_catalog.char_length(v_category) = 0 THEN
      RAISE EXCEPTION 'Row % category must be non-empty', v_idx USING ERRCODE = '22023';
    END IF;

    v_currency_code := pg_catalog.upper(pg_catalog.btrim(COALESCE(NULLIF(v_row ->> 'currency_code', ''), v_account.currency_code)));
    IF NOT (v_currency_code OPERATOR(pg_catalog.~) '^[A-Z]{3}$') OR v_currency_code <> v_account.currency_code THEN
      RAISE EXCEPTION 'Row % currency_code must match account currency', v_idx USING ERRCODE = '22023';
    END IF;

    v_description := COALESCE(v_row ->> 'description', '');

    IF NULLIF(pg_catalog.btrim(COALESCE(v_row ->> 'occurred_at', '')), '') IS NULL THEN
      v_occurred_at := pg_catalog.now();
    ELSE
      BEGIN
        v_occurred_at := (v_row ->> 'occurred_at')::timestamptz;
      EXCEPTION WHEN invalid_datetime_format OR datetime_field_overflow THEN
        RAISE EXCEPTION 'Row % has invalid occurred_at timestamp', v_idx USING ERRCODE = '22023';
      END;
    END IF;

    IF NULLIF(pg_catalog.btrim(COALESCE(v_row ->> 'client_request_id', '')), '') IS NULL THEN
      v_client_request_id := NULL;
    ELSE
      BEGIN
        v_client_request_id := (v_row ->> 'client_request_id')::uuid;
      EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Row % has invalid client_request_id', v_idx USING ERRCODE = '22023';
      END;
    END IF;

    INSERT INTO public.transactions (
      owner_id,
      account_id,
      destination_account_id,
      type,
      amount_minor,
      currency_code,
      category,
      description,
      occurred_at,
      is_draft,
      client_request_id
    )
    VALUES (
      v_user_id,
      v_account_id,
      NULL,
      v_type,
      v_amount_minor,
      v_currency_code,
      v_category,
      v_description,
      v_occurred_at,
      false,
      v_client_request_id
    )
    ON CONFLICT (owner_id, client_request_id) DO NOTHING;

    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;
    IF v_rows_affected = 1 THEN
      v_inserted := v_inserted + 1;
    ELSE
      v_skipped := v_skipped + 1;
    END IF;
  END LOOP;

  RETURN QUERY SELECT v_inserted, v_skipped;
END;
$$;

REVOKE ALL ON FUNCTION public.import_transactions(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.import_transactions(jsonb) TO authenticated;


-- ============================================================================
-- 006_receipts_storage_and_confirm.sql
-- ============================================================================
-- BudgetAI 006: Private Receipts Storage, Confirm Draft RPC & Bill Payment RPC
--
-- Security & Data Integrity Notes:
--   1. Storage bucket `receipts` is strictly private (`public = false`) with a
--      10 MB size cap and image/PDF MIME allowlist.
--   2. Every object path inside `receipts` must start with `<auth.uid()>/` and
--      reject `..` traversal segments.
--   3. `receipt_drafts.receipt_image_path` is checked to follow the same
--      `<owner_id>/<filename>` convention (no leading bucket prefix, no URL).
--   4. `confirm_receipt_draft` and `record_recurring_bill_payment` are both
--      SECURITY INVOKER with empty `search_path` and are idempotent on retries.

-- ---------------------------------------------------------------------------
-- 1. Private Storage Bucket: receipts
-- ---------------------------------------------------------------------------

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'receipts',
  'receipts',
  false,
  10485760, -- 10 MB
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif', 'application/pdf']
)
ON CONFLICT (id) DO UPDATE SET
  public = false,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Storage RLS policies on storage.objects scoped to `<auth.uid()>/...`
DROP POLICY IF EXISTS "receipts_select_own" ON storage.objects;
CREATE POLICY "receipts_select_own"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'receipts'
    AND pg_catalog.split_part(name, '/', 1) = (SELECT auth.uid())::text
    AND pg_catalog.strpos(name, '/') > 0
    AND pg_catalog.strpos(name, '..') = 0
  );

DROP POLICY IF EXISTS "receipts_insert_own" ON storage.objects;
CREATE POLICY "receipts_insert_own"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'receipts'
    AND pg_catalog.split_part(name, '/', 1) = (SELECT auth.uid())::text
    AND pg_catalog.strpos(name, '/') > 0
    AND pg_catalog.char_length(pg_catalog.btrim(name)) > pg_catalog.char_length((SELECT auth.uid())::text) + 1
    AND pg_catalog.strpos(name, '..') = 0
  );

DROP POLICY IF EXISTS "receipts_update_own" ON storage.objects;
CREATE POLICY "receipts_update_own"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'receipts'
    AND pg_catalog.split_part(name, '/', 1) = (SELECT auth.uid())::text
    AND pg_catalog.strpos(name, '/') > 0
    AND pg_catalog.strpos(name, '..') = 0
  )
  WITH CHECK (
    bucket_id = 'receipts'
    AND pg_catalog.split_part(name, '/', 1) = (SELECT auth.uid())::text
    AND pg_catalog.strpos(name, '/') > 0
    AND pg_catalog.char_length(pg_catalog.btrim(name)) > pg_catalog.char_length((SELECT auth.uid())::text) + 1
    AND pg_catalog.strpos(name, '..') = 0
  );

DROP POLICY IF EXISTS "receipts_delete_own" ON storage.objects;
CREATE POLICY "receipts_delete_own"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'receipts'
    AND pg_catalog.split_part(name, '/', 1) = (SELECT auth.uid())::text
    AND pg_catalog.strpos(name, '/') > 0
    AND pg_catalog.strpos(name, '..') = 0
  );

-- Enforce `<owner_id>/<object>` convention on receipt_drafts.receipt_image_path.
ALTER TABLE public.receipt_drafts
  ADD CONSTRAINT chk_receipt_drafts_image_path_owner_prefix CHECK (
    receipt_image_path IS NULL
    OR (
      pg_catalog.split_part(receipt_image_path, '/', 1) = owner_id::text
      AND pg_catalog.strpos(receipt_image_path, '/') > 0
      AND pg_catalog.char_length(pg_catalog.btrim(receipt_image_path)) > pg_catalog.char_length(owner_id::text) + 1
      AND pg_catalog.strpos(receipt_image_path, '..') = 0
    )
  );

-- ---------------------------------------------------------------------------
-- 2. RPC: confirm_receipt_draft
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.confirm_receipt_draft(
  p_draft_id uuid,
  p_account_id uuid,
  p_category text,
  p_amount_minor bigint,
  p_description text DEFAULT NULL,
  p_occurred_at timestamptz DEFAULT NULL
)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_draft public.receipt_drafts%ROWTYPE;
  v_account public.accounts%ROWTYPE;
  v_tx public.transactions%ROWTYPE;
  v_effective_desc text;
  v_effective_occurred timestamptz;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_draft_id IS NULL OR p_account_id IS NULL THEN
    RAISE EXCEPTION 'Draft ID and account ID are required' USING ERRCODE = '22023';
  END IF;

  IF p_amount_minor IS NULL OR p_amount_minor <= 0 THEN
    RAISE EXCEPTION 'Confirmed amount_minor must be strictly positive' USING ERRCODE = '22023';
  END IF;

  IF p_category IS NULL OR pg_catalog.char_length(pg_catalog.btrim(p_category)) = 0 THEN
    RAISE EXCEPTION 'Category must be non-empty' USING ERRCODE = '22023';
  END IF;

  -- Lock draft row so concurrent confirms cannot create duplicate transactions.
  SELECT * INTO v_draft
  FROM public.receipt_drafts
  WHERE id = p_draft_id
    AND owner_id = v_user_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Receipt draft not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  -- Idempotency: if already confirmed with a linked transaction, return it.
  IF v_draft.status = 'confirmed' AND v_draft.linked_transaction_id IS NOT NULL THEN
    SELECT * INTO v_tx
    FROM public.transactions
    WHERE id = v_draft.linked_transaction_id
      AND owner_id = v_user_id;

    IF FOUND THEN
      RETURN v_tx;
    END IF;
  END IF;

  IF v_draft.status <> 'draft' THEN
    RAISE EXCEPTION 'Only drafts in draft status can be confirmed' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_account
  FROM public.accounts
  WHERE id = p_account_id
    AND owner_id = v_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Account not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  IF v_account.is_archived THEN
    RAISE EXCEPTION 'Cannot confirm receipt into an archived account' USING ERRCODE = '22023';
  END IF;

  IF v_account.currency_code <> v_draft.currency_code THEN
    RAISE EXCEPTION 'Account currency must match receipt draft currency' USING ERRCODE = '22023';
  END IF;

  v_effective_desc := COALESCE(
    NULLIF(pg_catalog.btrim(COALESCE(p_description, '')), ''),
    NULLIF(pg_catalog.btrim(COALESCE(v_draft.detected_merchant, '')), ''),
    'Scanned receipt'
  );
  v_effective_occurred := COALESCE(p_occurred_at, v_draft.detected_date, pg_catalog.now());

  INSERT INTO public.transactions (
    owner_id,
    account_id,
    destination_account_id,
    type,
    amount_minor,
    currency_code,
    category,
    description,
    occurred_at,
    is_draft
  )
  VALUES (
    v_user_id,
    p_account_id,
    NULL,
    'expense',
    p_amount_minor,
    v_draft.currency_code,
    pg_catalog.btrim(p_category),
    v_effective_desc,
    v_effective_occurred,
    false
  )
  RETURNING * INTO v_tx;

  UPDATE public.receipt_drafts
  SET
    status = 'confirmed',
    linked_transaction_id = v_tx.id
  WHERE id = v_draft.id
    AND owner_id = v_user_id;

  RETURN v_tx;
END;
$$;

REVOKE ALL ON FUNCTION public.confirm_receipt_draft(uuid, uuid, text, bigint, text, timestamptz)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.confirm_receipt_draft(uuid, uuid, text, bigint, text, timestamptz)
  TO authenticated;

-- ---------------------------------------------------------------------------
-- 3. RPC: record_recurring_bill_payment
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.record_recurring_bill_payment(
  p_bill_id uuid,
  p_account_id uuid,
  p_paid_on date,
  p_client_request_id uuid
)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid;
  v_bill public.recurring_bills%ROWTYPE;
  v_account public.accounts%ROWTYPE;
  v_effective_account_id uuid;
  v_tx public.transactions%ROWTYPE;
  v_rows_affected integer := 0;
  v_base_month date;
  v_step interval;
  v_next_month date;
  v_next_due date;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_bill_id IS NULL OR p_paid_on IS NULL THEN
    RAISE EXCEPTION 'Bill ID and paid_on date are required' USING ERRCODE = '22023';
  END IF;

  -- Fast idempotency check before locking rows on retry.
  IF p_client_request_id IS NOT NULL THEN
    SELECT * INTO v_tx
    FROM public.transactions
    WHERE owner_id = v_user_id
      AND client_request_id = p_client_request_id;

    IF FOUND THEN
      RETURN v_tx;
    END IF;
  END IF;

  SELECT * INTO v_bill
  FROM public.recurring_bills
  WHERE id = p_bill_id
    AND owner_id = v_user_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Recurring bill not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  v_effective_account_id := COALESCE(p_account_id, v_bill.linked_account_id);
  IF v_effective_account_id IS NULL THEN
    RAISE EXCEPTION 'Payment account ID is required' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_account
  FROM public.accounts
  WHERE id = v_effective_account_id
    AND owner_id = v_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Account not found or unauthorized' USING ERRCODE = '42501';
  END IF;

  IF v_account.is_archived THEN
    RAISE EXCEPTION 'Cannot pay recurring bill from an archived account' USING ERRCODE = '22023';
  END IF;

  IF v_account.currency_code <> v_bill.currency_code THEN
    RAISE EXCEPTION 'Account currency must match recurring bill currency' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.transactions (
    owner_id,
    account_id,
    destination_account_id,
    type,
    amount_minor,
    currency_code,
    category,
    description,
    occurred_at,
    is_draft,
    client_request_id
  )
  VALUES (
    v_user_id,
    v_effective_account_id,
    NULL,
    'expense',
    v_bill.amount_minor,
    v_bill.currency_code,
    v_bill.category,
    v_bill.name,
    (p_paid_on::timestamp AT TIME ZONE 'UTC'),
    false,
    p_client_request_id
  )
  ON CONFLICT (owner_id, client_request_id) DO NOTHING
  RETURNING * INTO v_tx;

  GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

  IF v_rows_affected = 0 AND p_client_request_id IS NOT NULL THEN
    -- Duplicate retry won a race: return existing transaction without advancing due date.
    SELECT * INTO v_tx
    FROM public.transactions
    WHERE owner_id = v_user_id
      AND client_request_id = p_client_request_id;
    RETURN v_tx;
  END IF;

  -- Advance next_due_date using the existing 1-28 day rule.
  v_base_month := pg_catalog.date_trunc('month', COALESCE(v_bill.next_due_date, p_paid_on))::date;
  v_step := CASE v_bill.frequency
    WHEN 'monthly' THEN interval '1 month'
    WHEN 'quarterly' THEN interval '3 months'
    WHEN 'yearly' THEN interval '1 year'
  END;
  v_next_month := (v_base_month + v_step)::date;
  v_next_due := pg_catalog.make_date(
    EXTRACT(YEAR FROM v_next_month)::integer,
    EXTRACT(MONTH FROM v_next_month)::integer,
    v_bill.day_of_month::integer
  );

  UPDATE public.recurring_bills
  SET next_due_date = v_next_due
  WHERE id = v_bill.id
    AND owner_id = v_user_id;

  RETURN v_tx;
END;
$$;

REVOKE ALL ON FUNCTION public.record_recurring_bill_payment(uuid, uuid, date, uuid)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_recurring_bill_payment(uuid, uuid, date, uuid)
  TO authenticated;


-- ============================================================================
-- 007_ai_insights_and_chat.sql
-- ============================================================================
-- BudgetAI 007: AI Insights & Chat Messages (Read-Only Advisory Layer)
--
-- Security & Privacy Guardrails (ADR-003, UNRESOLVED DECISION 004):
--   1. The AI is strictly advisory and NEVER writes to accounts, transactions,
--      budgets, or recurring bills. No function mutates ledger rows.
--   2. Clients may READ their own insights and update ONLY the `status` column
--      (`new` | `accepted` | `dismissed`), enforced by column-level GRANT + RLS.
--      Insight creation happens server-side via an Edge Function using a
--      privileged key.
--   3. Clients may READ their own chat messages and INSERT only `role = 'user'`
--      messages. Assistant replies are inserted server-side only.
--   4. Composite FK `(insight_id, owner_id)` prevents cross-tenant references.

-- ---------------------------------------------------------------------------
-- 1. AI Insights
-- ---------------------------------------------------------------------------

CREATE TABLE public.ai_insights (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  period_start date,
  period_end date,
  insight_type text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(insight_type)) > 0),
  title text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(title)) > 0),
  message text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(message)) > 0),
  suggested_action text,
  actionable_category text,
  source_metrics jsonb NOT NULL DEFAULT '{}'::jsonb,
  status text NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'accepted', 'dismissed')),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_ai_insights_id_owner UNIQUE (id, owner_id),
  CONSTRAINT chk_ai_insights_period_order CHECK (
    period_start IS NULL OR period_end IS NULL OR period_end >= period_start
  )
);

CREATE INDEX idx_ai_insights_owner_created
  ON public.ai_insights (owner_id, created_at DESC);

CREATE INDEX idx_ai_insights_owner_status
  ON public.ai_insights (owner_id, status);

CREATE TRIGGER trg_ai_insights_set_updated_at
  BEFORE UPDATE ON public.ai_insights
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_ai_insights_prevent_owner_change
  BEFORE UPDATE ON public.ai_insights
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_owner_id_change();

REVOKE ALL ON TABLE public.ai_insights FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.ai_insights TO authenticated;
-- Clients may only update `status` on their own insights.
GRANT UPDATE (status) ON TABLE public.ai_insights TO authenticated;

ALTER TABLE public.ai_insights ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_insights_select_own"
  ON public.ai_insights
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "ai_insights_update_status_own"
  ON public.ai_insights
  FOR UPDATE
  TO authenticated
  USING (owner_id = (SELECT auth.uid()))
  WITH CHECK (owner_id = (SELECT auth.uid()));

-- ---------------------------------------------------------------------------
-- 2. AI Chat Messages
-- ---------------------------------------------------------------------------

CREATE TABLE public.ai_chat_messages (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('user', 'assistant')),
  text text NOT NULL CHECK (pg_catalog.char_length(pg_catalog.btrim(text)) > 0),
  insight_id uuid,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_ai_chat_messages_insight_owner
    FOREIGN KEY (insight_id, owner_id)
    REFERENCES public.ai_insights (id, owner_id)
    ON DELETE SET NULL (insight_id)
);

CREATE INDEX idx_ai_chat_messages_owner_created
  ON public.ai_chat_messages (owner_id, created_at ASC);

CREATE INDEX idx_ai_chat_messages_insight_id
  ON public.ai_chat_messages (insight_id, owner_id)
  WHERE insight_id IS NOT NULL;

REVOKE ALL ON TABLE public.ai_chat_messages FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON TABLE public.ai_chat_messages TO authenticated;

ALTER TABLE public.ai_chat_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "ai_chat_messages_select_own"
  ON public.ai_chat_messages
  FOR SELECT
  TO authenticated
  USING (owner_id = (SELECT auth.uid()));

CREATE POLICY "ai_chat_messages_insert_user_own"
  ON public.ai_chat_messages
  FOR INSERT
  TO authenticated
  WITH CHECK (
    owner_id = (SELECT auth.uid())
    AND role = 'user'
  );

