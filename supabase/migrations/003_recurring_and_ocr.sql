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
