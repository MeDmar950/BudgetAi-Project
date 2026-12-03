-- BudgetAI Atomic Transfer RPC (UNRESOLVED DECISION 005 implementation)
-- Ensures source and destination accounts belong to auth.uid(), share currency,
-- are not archived, and are locked in deterministic UUID order to prevent deadlocks.

CREATE OR REPLACE FUNCTION public.create_transfer(
  p_source_account_id uuid,
  p_destination_account_id uuid,
  p_amount_minor bigint,
  p_category text DEFAULT 'Transfer',
  p_description text DEFAULT '',
  p_occurred_at timestamptz DEFAULT now(),
  p_currency_code char(3) DEFAULT 'EGP'
)
RETURNS public.transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

  IF p_category IS NULL OR char_length(btrim(p_category)) = 0 THEN
    RAISE EXCEPTION 'Category must be non-empty' USING ERRCODE = '22023';
  END IF;

  -- Deterministic lock ordering prevents deadlocks on concurrent opposing transfers.
  v_first_id := LEAST(p_source_account_id, p_destination_account_id);
  v_second_id := GREATEST(p_source_account_id, p_destination_account_id);

  PERFORM 1
  FROM public.accounts
  WHERE id IN (v_first_id, v_second_id)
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

  IF v_source.currency_code <> p_currency_code OR v_destination.currency_code <> p_currency_code THEN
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
    transfer_group_id
  )
  VALUES (
    v_user_id,
    p_source_account_id,
    p_destination_account_id,
    'transfer',
    p_amount_minor,
    p_currency_code,
    btrim(p_category),
    COALESCE(p_description, ''),
    COALESCE(p_occurred_at, now()),
    false,
    gen_random_uuid()
  )
  RETURNING * INTO v_transfer;

  RETURN v_transfer;
END;
$$;

REVOKE ALL ON FUNCTION public.create_transfer(uuid, uuid, bigint, text, text, timestamptz, char)
  FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.create_transfer(uuid, uuid, bigint, text, text, timestamptz, char)
  TO authenticated;
