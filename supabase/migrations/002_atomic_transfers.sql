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
