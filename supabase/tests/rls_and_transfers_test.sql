-- BudgetAI RLS Isolation & Atomic Transfer Test Suite
-- Compatible with `supabase test db` (pgTAP not required; pure PL/pgSQL transaction
-- with automatic ROLLBACK so running it leaves the database completely clean).

BEGIN;

DO $$
DECLARE
  v_user_a uuid := '11111111-1111-1111-1111-111111111111';
  v_user_b uuid := '22222222-2222-2222-2222-222222222222';
  v_acc_a1 uuid;
  v_acc_a2 uuid;
  v_acc_a_usd uuid;
  v_acc_a_archived uuid;
  v_acc_b1 uuid;
  v_budget_a uuid;
  v_tx_a uuid;
  v_bill_a uuid;
  v_draft_a uuid;
  v_transfer_1 public.transactions%ROWTYPE;
  v_transfer_2 public.transactions%ROWTYPE;
  v_req_id uuid := 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
  v_tx_count_before int;
  v_tx_count_after int;
  v_count int;
BEGIN
  -- Seed two test users in auth.users
  INSERT INTO auth.users (
    id, instance_id, email, encrypted_password, email_confirmed_at,
    aud, role, raw_user_meta_data, created_at, updated_at
  )
  VALUES
    (
      v_user_a, '00000000-0000-0000-0000-000000000000',
      'user_a@budgetai.test', 'hash', now(),
      'authenticated', 'authenticated', '{"display_name":"User A"}', now(), now()
    ),
    (
      v_user_b, '00000000-0000-0000-0000-000000000000',
      'user_b@budgetai.test', 'hash', now(),
      'authenticated', 'authenticated', '{"display_name":"User B"}', now(), now()
    );

  -- -------------------------------------------------------------------------
  -- 1. Impersonate User A and seed rows across ALL 5 tables
  -- -------------------------------------------------------------------------
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_a::text, 'role', 'authenticated')::text,
    true
  );

  -- Accounts (including negative opening balance allowed)
  INSERT INTO public.accounts (name, name_ar, type, opening_balance_minor, currency_code)
  VALUES ('CIB Bank', 'بنك CIB', 'bank', 100000, 'EGP')
  RETURNING id INTO v_acc_a1;

  INSERT INTO public.accounts (name, name_ar, type, opening_balance_minor, currency_code)
  VALUES ('InstaPay', 'إنستاباي', 'instapay', -5000, 'EGP')
  RETURNING id INTO v_acc_a2;

  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code)
  VALUES ('USD Savings', 'savings', 10000, 'USD')
  RETURNING id INTO v_acc_a_usd;

  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code, is_archived)
  VALUES ('Old Wallet', 'vodafone_cash', 0, 'EGP', true)
  RETURNING id INTO v_acc_a_archived;

  -- Budget (spent is NOT stored)
  INSERT INTO public.budgets (category, limit_minor, period)
  VALUES ('Groceries', 300000, 'monthly')
  RETURNING id INTO v_budget_a;

  -- Non-transfer transaction
  INSERT INTO public.transactions (account_id, type, amount_minor, category, description)
  VALUES (v_acc_a1, 'income', 50000, 'Salary', 'Monthly salary')
  RETURNING id INTO v_tx_a;

  -- Recurring bill (day_of_month 1..28, optional linked_account_id)
  INSERT INTO public.recurring_bills (
    name, amount_minor, category, frequency, day_of_month, linked_account_id
  )
  VALUES ('Internet', 25000, 'Housing', 'monthly', 15, v_acc_a1)
  RETURNING id INTO v_bill_a;

  -- Verify receipt_drafts does NOT create transactions
  SELECT count(*) INTO v_tx_count_before FROM public.transactions;

  INSERT INTO public.receipt_drafts (
    raw_ocr_text, extracted_amount_minor, detected_merchant, suggested_category,
    receipt_image_path, status, linked_transaction_id
  )
  VALUES (
    'TOTAL 150.00', 15000, 'Carrefour Egypt', 'Groceries',
    v_user_a::text || '/draft-1.jpg', 'draft', NULL
  )
  RETURNING id INTO v_draft_a;

  SELECT count(*) INTO v_tx_count_after FROM public.transactions;
  ASSERT v_tx_count_after = v_tx_count_before,
    'Inserting a receipt_draft must never create a transaction';

  -- Reject public http(s) URL in receipt_image_path
  BEGIN
    INSERT INTO public.receipt_drafts (raw_ocr_text, receipt_image_path)
    VALUES ('Bad URL', 'https://example.com/public.jpg');
    RAISE EXCEPTION 'Expected CHECK failure for public URL receipt_image_path';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;

  -- Reject day_of_month outside 1..28
  BEGIN
    INSERT INTO public.recurring_bills (name, amount_minor, category, day_of_month)
    VALUES ('Invalid Bill', 1000, 'Other', 31);
    RAISE EXCEPTION 'Expected CHECK failure for day_of_month > 28';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;

  -- Reject spoofed owner_id on insert
  BEGIN
    INSERT INTO public.accounts (owner_id, name, type)
    VALUES (v_user_b, 'Spoofed Account', 'cash');
    RAISE EXCEPTION 'Expected RLS failure for spoofed owner_id';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- -------------------------------------------------------------------------
  -- 2. Atomic Transfer RPC tests (as User A)
  -- -------------------------------------------------------------------------
  -- Success (with client_request_id)
  SELECT * INTO v_transfer_1
  FROM public.create_transfer(
    p_source_account_id => v_acc_a1,
    p_destination_account_id => v_acc_a2,
    p_amount_minor => 40000,
    p_category => 'Transfer',
    p_description => 'Top up InstaPay',
    p_currency_code => 'EGP',
    p_client_request_id => v_req_id
  );
  ASSERT v_transfer_1.owner_id = v_user_a, 'Transfer owner_id must match User A';
  ASSERT v_transfer_1.type = 'transfer', 'Transfer type must be transfer';
  ASSERT v_transfer_1.amount_minor = 40000, 'Transfer amount must be 40000';
  ASSERT v_transfer_1.client_request_id = v_req_id, 'client_request_id must persist';

  -- Duplicate client_request_id retry must NOT create a duplicate row
  SELECT * INTO v_transfer_2
  FROM public.create_transfer(
    p_source_account_id => v_acc_a1,
    p_destination_account_id => v_acc_a2,
    p_amount_minor => 40000,
    p_category => 'Transfer',
    p_description => 'Retry',
    p_currency_code => 'EGP',
    p_client_request_id => v_req_id
  );
  ASSERT v_transfer_2.id = v_transfer_1.id, 'Duplicate request ID must return existing transfer';

  SELECT count(*) INTO v_count
  FROM public.transactions
  WHERE owner_id = v_user_a AND client_request_id = v_req_id;
  ASSERT v_count = 1, 'Duplicate request ID must not insert a second row';

  -- Direct insert with duplicate client_request_id must fail unique constraint
  BEGIN
    INSERT INTO public.transactions (
      owner_id, account_id, destination_account_id, type, amount_minor,
      category, client_request_id
    )
    VALUES (v_user_a, v_acc_a1, v_acc_a2, 'transfer', 1000, 'Transfer', v_req_id);
    RAISE EXCEPTION 'Expected unique_violation for duplicate client_request_id';
  EXCEPTION WHEN unique_violation THEN
    NULL;
  END;

  -- Same account must fail
  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a1, 1000);
    RAISE EXCEPTION 'Expected invalid_parameter_value for same-account transfer';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  -- Non-positive amounts (0 and negative) must fail
  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a2, 0);
    RAISE EXCEPTION 'Expected invalid_parameter_value for zero amount transfer';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a2, -500);
    RAISE EXCEPTION 'Expected invalid_parameter_value for negative amount transfer';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  -- Currency mismatch must fail
  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a_usd, 1000);
    RAISE EXCEPTION 'Expected invalid_parameter_value for currency mismatch transfer';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  -- Archived account must fail
  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a_archived, 1000);
    RAISE EXCEPTION 'Expected invalid_parameter_value for archived account transfer';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  -- -------------------------------------------------------------------------
  -- 3. Impersonate User B: cannot READ, UPDATE, DELETE, or REFERENCE User A
  -- -------------------------------------------------------------------------
  PERFORM set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_b::text, 'role', 'authenticated')::text,
    true
  );

  SELECT count(*) INTO v_count FROM public.accounts;
  ASSERT v_count = 0, 'User B must not read User A accounts';

  SELECT count(*) INTO v_count FROM public.transactions;
  ASSERT v_count = 0, 'User B must not read User A transactions';

  SELECT count(*) INTO v_count FROM public.budgets;
  ASSERT v_count = 0, 'User B must not read User A budgets';

  SELECT count(*) INTO v_count FROM public.recurring_bills;
  ASSERT v_count = 0, 'User B must not read User A recurring_bills';

  SELECT count(*) INTO v_count FROM public.receipt_drafts;
  ASSERT v_count = 0, 'User B must not read User A receipt_drafts';

  -- Cross-user UPDATEs must affect 0 rows
  UPDATE public.accounts SET name = 'Hacked' WHERE id = v_acc_a1;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A accounts';

  UPDATE public.transactions SET amount_minor = 1 WHERE id = v_tx_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A transactions';

  UPDATE public.budgets SET limit_minor = 1 WHERE id = v_budget_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A budgets';

  UPDATE public.recurring_bills SET amount_minor = 1 WHERE id = v_bill_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A recurring_bills';

  UPDATE public.receipt_drafts SET status = 'discarded' WHERE id = v_draft_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A receipt_drafts';

  -- Cross-user DELETEs must affect 0 rows
  DELETE FROM public.accounts WHERE id = v_acc_a1;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not delete User A accounts';

  DELETE FROM public.transactions WHERE id = v_tx_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not delete User A transactions';

  DELETE FROM public.budgets WHERE id = v_budget_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not delete User A budgets';

  DELETE FROM public.recurring_bills WHERE id = v_bill_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not delete User A recurring_bills';

  DELETE FROM public.receipt_drafts WHERE id = v_draft_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not delete User A receipt_drafts';

  -- Seed User B's own account for cross-user reference tests
  INSERT INTO public.accounts (name, type, opening_balance_minor)
  VALUES ('Vodafone Cash', 'vodafone_cash', 5000)
  RETURNING id INTO v_acc_b1;

  -- User B cannot reference User A's account in transactions (composite FK)
  BEGIN
    INSERT INTO public.transactions (account_id, type, amount_minor, category)
    VALUES (v_acc_a1, 'expense', 1000, 'Steal');
    RAISE EXCEPTION 'Expected FK failure for cross-tenant transaction.account_id';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;

  -- User B cannot transfer to User A's account via create_transfer RPC
  BEGIN
    PERFORM public.create_transfer(v_acc_b1, v_acc_a1, 1000);
    RAISE EXCEPTION 'Expected authorization failure for cross-tenant transfer';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- User B cannot link recurring bill to User A's account (composite FK)
  BEGIN
    INSERT INTO public.recurring_bills (name, amount_minor, category, day_of_month, linked_account_id)
    VALUES ('Steal Bill', 1000, 'Other', 5, v_acc_a1);
    RAISE EXCEPTION 'Expected FK failure for cross-tenant recurring_bills.linked_account_id';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;

  -- User B cannot link receipt draft to User A's transaction (composite FK)
  BEGIN
    INSERT INTO public.receipt_drafts (raw_ocr_text, linked_transaction_id)
    VALUES ('Steal Draft', v_tx_a);
    RAISE EXCEPTION 'Expected FK failure for cross-tenant receipt_drafts.linked_transaction_id';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;

  -- -------------------------------------------------------------------------
  -- 4. Impersonate `anon`: must have zero access to tables and RPC
  -- -------------------------------------------------------------------------
  PERFORM set_config('role', 'anon', true);
  PERFORM set_config('request.jwt.claims', '{}', true);

  BEGIN
    PERFORM 1 FROM public.accounts;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT accounts';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.transactions;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT transactions';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.budgets;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT budgets';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.recurring_bills;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT recurring_bills';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.receipt_drafts;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT receipt_drafts';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM public.create_transfer(v_acc_a1, v_acc_a2, 1000);
    RAISE EXCEPTION 'Expected insufficient_privilege for anon EXECUTE create_transfer';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

END $$;

ROLLBACK;
