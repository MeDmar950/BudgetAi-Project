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
