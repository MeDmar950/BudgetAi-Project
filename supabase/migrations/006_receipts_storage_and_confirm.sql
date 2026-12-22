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
