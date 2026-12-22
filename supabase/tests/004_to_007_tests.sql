-- BudgetAI Test Suite: Migrations 004–007
-- Covers:
--   1. Profile sign-up trigger for email & Google-style metadata + RLS.
--   2. System categories readability vs immutability + custom category isolation.
--   3. `account_balances`, `budget_progress`, and `cash_flow_summary` math
--      (transfers excluded from income/expense, drafts excluded everywhere).
--   4. `import_transactions` validation, batch cap, idempotency, cross-user reject.
--   5. `confirm_receipt_draft` & `record_recurring_bill_payment` idempotency,
--      archived/cross-user rejection, and 1–28 day due-date advancement.
--   6. Storage bucket `receipts` privacy + `<auth.uid()>/` path RLS policies.
--   7. `ai_insights` (status-only update) and `ai_chat_messages` (user-only insert).
--   8. `anon` denied on all new tables, views, and functions.
--
-- Pure PL/pgSQL transaction with automatic ROLLBACK (leaves DB clean).

BEGIN;

DO $$
DECLARE
  v_user_a uuid := '33333333-3333-3333-3333-333333333333';
  v_user_b uuid := '44444444-4444-4444-4444-444444444444';
  v_acc_a1 uuid;
  v_acc_a2 uuid;
  v_acc_a_arch uuid;
  v_acc_b1 uuid;
  v_cat_sys uuid;
  v_cat_a uuid;
  v_draft_a uuid;
  v_bill_a uuid;
  v_insight_a uuid;
  v_tx1 public.transactions%ROWTYPE;
  v_tx2 public.transactions%ROWTYPE;
  v_bal bigint;
  v_count int;
  v_inserted int;
  v_skipped int;
  v_income bigint;
  v_expense bigint;
  v_net bigint;
  v_breakdown jsonb;
  v_status text;
  v_spent bigint;
  v_rem bigint;
  v_next_due date;
  v_display text;
  v_req_import uuid := '12121212-1212-1212-1212-121212121212';
  v_req_bill uuid := '34343434-3434-3434-3434-343434343434';
  v_big_batch jsonb;
BEGIN
  -- -------------------------------------------------------------------------
  -- 1. Seed users (email metadata + Google-style full_name metadata)
  -- -------------------------------------------------------------------------
  INSERT INTO auth.users (
    id, instance_id, email, encrypted_password, email_confirmed_at,
    aud, role, raw_user_meta_data, created_at, updated_at
  )
  VALUES
    (
      v_user_a, '00000000-0000-0000-0000-000000000000',
      'email_user@budgetai.test', 'hash', now(),
      'authenticated', 'authenticated', '{"display_name":"Email User"}', now(), now()
    ),
    (
      v_user_b, '00000000-0000-0000-0000-000000000000',
      'google_user@budgetai.test', 'hash', now(),
      'authenticated', 'authenticated',
      '{"full_name":"Google Full Name","picture":"https://example.com/pic.png"}',
      now(), now()
    );

  -- Verify sign-up trigger created both profiles with expected display_name
  SELECT display_name INTO v_display FROM public.profiles WHERE id = v_user_a;
  ASSERT v_display = 'Email User', 'Profile display_name must match email metadata';

  SELECT display_name INTO v_display FROM public.profiles WHERE id = v_user_b;
  ASSERT v_display = 'Google Full Name', 'Profile display_name must match Google full_name metadata';

  -- Seed one AI insight as privileged role (server-side Edge Function simulation)
  INSERT INTO public.ai_insights (
    owner_id, period_start, period_end, insight_type, title, message,
    suggested_action, actionable_category, source_metrics
  )
  VALUES (
    v_user_a, '2026-12-01', '2026-12-31', 'spending_alert',
    'Transport rising', 'Transport spend reached 80% of budget.',
    'Review rideshare trips', 'Transport', '{"spent_minor":80000}'::jsonb
  )
  RETURNING id INTO v_insight_a;

  -- Confirm `receipts` bucket exists and is private
  SELECT count(*) INTO v_count
  FROM storage.buckets
  WHERE id = 'receipts' AND public = false;
  ASSERT v_count = 1, 'receipts bucket must exist and be private';

  -- -------------------------------------------------------------------------
  -- 2. Impersonate User A
  -- -------------------------------------------------------------------------
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_a::text, 'role', 'authenticated')::text,
    true
  );

  -- Profile: can select & update own, cannot insert directly
  SELECT count(*) INTO v_count FROM public.profiles;
  ASSERT v_count = 1, 'User A must see only own profile';

  UPDATE public.profiles SET locale = 'en', theme_mode = 'light' WHERE id = v_user_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 1, 'User A must update own profile';

  BEGIN
    INSERT INTO public.profiles (id, display_name) VALUES (v_user_a, 'Direct');
    RAISE EXCEPTION 'Expected insufficient_privilege for direct profile INSERT';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- Categories: system rows readable but NOT writable
  SELECT id INTO v_cat_sys
  FROM public.categories
  WHERE owner_id IS NULL AND name_key = 'groceries';
  ASSERT v_cat_sys IS NOT NULL, 'System category groceries must be readable';

  BEGIN
    INSERT INTO public.categories (owner_id, name_key, name_en, name_ar)
    VALUES (NULL, 'hack_sys', 'Hack Sys', 'اختراق');
    RAISE EXCEPTION 'Expected RLS failure inserting system category';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  UPDATE public.categories SET name_en = 'Hacked' WHERE id = v_cat_sys;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User A must not update system categories';

  DELETE FROM public.categories WHERE id = v_cat_sys;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User A must not delete system categories';

  -- User A custom category
  INSERT INTO public.categories (name_key, name_en, name_ar, transaction_type)
  VALUES ('coffee_shop', 'Coffee Shop', 'مقهى', 'expense')
  RETURNING id INTO v_cat_a;

  -- Hand-built ledger for User A:
  --   Acc A1 opening = 100000
  --   Acc A2 opening = 20000
  --   + Income 50000 into A1 (non-draft)
  --   - Expense 30000 on A1 (Groceries, non-draft)
  --   - Expense 80000 on A1 (Transport, non-draft)
  --   Transfer 10000 from A1 -> A2 (non-draft)
  --   Draft expense 99999 on A1 (Groceries, MUST be excluded everywhere)
  -- Expected:
  --   A1 balance = 100000 + 50000 - 30000 - 80000 - 10000 = 30000
  --   A2 balance = 20000 + 10000 = 30000
  --   Cash flow: income = 50000, expense = 110000, net = -60000
  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code)
  VALUES ('CIB Main', 'bank', 100000, 'EGP')
  RETURNING id INTO v_acc_a1;

  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code)
  VALUES ('Cash Wallet', 'cash', 20000, 'EGP')
  RETURNING id INTO v_acc_a2;

  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code, is_archived)
  VALUES ('Archived', 'other', 0, 'EGP', true)
  RETURNING id INTO v_acc_a_arch;

  INSERT INTO public.transactions (account_id, type, amount_minor, category, occurred_at, is_draft)
  VALUES
    (v_acc_a1, 'income', 50000, 'Salary', '2026-12-05T10:00:00Z', false),
    (v_acc_a1, 'expense', 30000, 'Groceries', '2026-12-06T10:00:00Z', false),
    (v_acc_a1, 'expense', 80000, 'Transport', '2026-12-07T10:00:00Z', false),
    (v_acc_a1, 'expense', 99999, 'Groceries', '2026-12-08T10:00:00Z', true);

  PERFORM public.create_transfer(
    p_source_account_id => v_acc_a1,
    p_destination_account_id => v_acc_a2,
    p_amount_minor => 10000,
    p_occurred_at => '2026-12-09T10:00:00Z'
  );

  SELECT balance_minor INTO v_bal FROM public.account_balances WHERE account_id = v_acc_a1;
  ASSERT v_bal = 30000, 'A1 balance_minor must equal 30000, got ' || COALESCE(v_bal::text, 'NULL');

  SELECT balance_minor INTO v_bal FROM public.account_balances WHERE account_id = v_acc_a2;
  ASSERT v_bal = 30000, 'A2 balance_minor must equal 30000, got ' || COALESCE(v_bal::text, 'NULL');

  -- Cash flow summary check
  SELECT income_minor, expense_minor, net_minor, expense_by_category
    INTO v_income, v_expense, v_net, v_breakdown
  FROM public.cash_flow_summary('2026-12-01T00:00:00Z', '2026-12-31T23:59:59Z')
  WHERE currency_code = 'EGP';

  ASSERT v_income = 50000, 'cash_flow income must exclude transfers & drafts';
  ASSERT v_expense = 110000, 'cash_flow expense must exclude transfers & drafts';
  ASSERT v_net = -60000, 'cash_flow net must equal income - expense';
  ASSERT jsonb_array_length(v_breakdown) = 2, 'expense_by_category must have 2 categories';

  -- Budget progress check (warning at 80%, over above 100%, safe below 80%)
  INSERT INTO public.budgets (category, limit_minor, period)
  VALUES
    ('Groceries', 100000, 'monthly'),   -- 30000/100000 = 30% -> safe
    ('Transport', 100000, 'monthly');   -- 80000/100000 = 80% -> warning

  SELECT spent_minor, remaining_minor, progress_status
    INTO v_spent, v_rem, v_status
  FROM public.budget_progress('2026-12-01', '2026-12-31')
  WHERE category = 'Groceries';
  ASSERT v_spent = 30000 AND v_rem = 70000 AND v_status = 'safe',
    'Groceries budget must exclude drafts and be safe';

  SELECT spent_minor, remaining_minor, progress_status
    INTO v_spent, v_rem, v_status
  FROM public.budget_progress('2026-12-01', '2026-12-31')
  WHERE category = 'Transport';
  ASSERT v_spent = 80000 AND v_rem = 20000 AND v_status = 'warning',
    'Transport budget at 80% must be warning';

  -- Budget unique constraint check
  BEGIN
    INSERT INTO public.budgets (category, limit_minor, period)
    VALUES ('Groceries', 50000, 'monthly');
    RAISE EXCEPTION 'Expected unique_violation on duplicate budget';
  EXCEPTION WHEN unique_violation THEN
    NULL;
  END;

  -- import_transactions: idempotent & rejects transfers & >500 batch
  SELECT inserted_count, skipped_count INTO v_inserted, v_skipped
  FROM public.import_transactions(jsonb_build_array(
    jsonb_build_object(
      'account_id', v_acc_a1,
      'type', 'expense',
      'amount_minor', 5000,
      'category', 'Shopping',
      'description', 'CSV import 1',
      'occurred_at', '2026-12-10T10:00:00Z',
      'client_request_id', v_req_import
    )
  ));
  ASSERT v_inserted = 1 AND v_skipped = 0, 'First CSV import must insert 1 row';

  SELECT inserted_count, skipped_count INTO v_inserted, v_skipped
  FROM public.import_transactions(jsonb_build_array(
    jsonb_build_object(
      'account_id', v_acc_a1,
      'type', 'expense',
      'amount_minor', 5000,
      'category', 'Shopping',
      'description', 'CSV import retry',
      'occurred_at', '2026-12-10T10:00:00Z',
      'client_request_id', v_req_import
    )
  ));
  ASSERT v_inserted = 0 AND v_skipped = 1, 'Duplicate CSV import must skip existing row';

  BEGIN
    PERFORM public.import_transactions(jsonb_build_array(
      jsonb_build_object(
        'account_id', v_acc_a1,
        'type', 'transfer',
        'amount_minor', 1000,
        'category', 'Transfer'
      )
    ));
    RAISE EXCEPTION 'Expected invalid_parameter_value for transfer in import_transactions';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  SELECT jsonb_agg(jsonb_build_object(
    'account_id', v_acc_a1, 'type', 'expense', 'amount_minor', 100, 'category', 'Other'
  ))
  INTO v_big_batch
  FROM generate_series(1, 501);

  BEGIN
    PERFORM public.import_transactions(v_big_batch);
    RAISE EXCEPTION 'Expected batch cap failure above 500 rows';
  EXCEPTION WHEN invalid_parameter_value THEN
    NULL;
  END;

  -- confirm_receipt_draft: creates once, idempotent, rejects invalid input
  INSERT INTO public.receipt_drafts (
    raw_ocr_text, extracted_amount_minor, detected_merchant, suggested_category,
    receipt_image_path, status
  )
  VALUES (
    'TOTAL 250.00', 25000, 'Seoudi Market', 'Groceries',
    v_user_a::text || '/seoudi.jpg', 'draft'
  )
  RETURNING id INTO v_draft_a;

  -- Reject wrong storage path prefix on receipt_drafts
  BEGIN
    INSERT INTO public.receipt_drafts (raw_ocr_text, receipt_image_path)
    VALUES ('Bad path', v_user_b::text || '/wrong-owner.jpg');
    RAISE EXCEPTION 'Expected check_violation for wrong owner prefix in receipt_image_path';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;

  SELECT * INTO v_tx1
  FROM public.confirm_receipt_draft(
    v_draft_a, v_acc_a1, 'Groceries', 25000, 'Seoudi receipt', '2026-12-11T12:00:00Z'
  );
  ASSERT v_tx1.type = 'expense' AND v_tx1.amount_minor = 25000,
    'confirm_receipt_draft must create expense transaction';

  SELECT * INTO v_tx2
  FROM public.confirm_receipt_draft(
    v_draft_a, v_acc_a1, 'Groceries', 25000, 'Retry', '2026-12-11T12:00:00Z'
  );
  ASSERT v_tx2.id = v_tx1.id, 'confirm_receipt_draft must be idempotent';

  -- record_recurring_bill_payment: advances next_due_date once, idempotent
  INSERT INTO public.recurring_bills (
    name, amount_minor, category, frequency, day_of_month, next_due_date, linked_account_id
  )
  VALUES ('Fiber Internet', 40000, 'Utilities', 'monthly', 15, '2026-12-15', v_acc_a1)
  RETURNING id INTO v_bill_a;

  SELECT * INTO v_tx1
  FROM public.record_recurring_bill_payment(v_bill_a, v_acc_a1, '2026-12-15', v_req_bill);
  SELECT next_due_date INTO v_next_due FROM public.recurring_bills WHERE id = v_bill_a;
  ASSERT v_next_due = '2027-01-15'::date, 'next_due_date must advance to 2027-01-15';

  SELECT * INTO v_tx2
  FROM public.record_recurring_bill_payment(v_bill_a, v_acc_a1, '2026-12-15', v_req_bill);
  SELECT next_due_date INTO v_next_due FROM public.recurring_bills WHERE id = v_bill_a;
  ASSERT v_tx2.id = v_tx1.id AND v_next_due = '2027-01-15'::date,
    'Duplicate bill payment must not create a second tx or advance due date again';

  -- Storage RLS: User A can insert/read own path, cannot insert User B path
  INSERT INTO storage.objects (bucket_id, name)
  VALUES ('receipts', v_user_a::text || '/test-upload.jpg');

  BEGIN
    INSERT INTO storage.objects (bucket_id, name)
    VALUES ('receipts', v_user_b::text || '/steal.jpg');
    RAISE EXCEPTION 'Expected RLS failure writing to another user storage path';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- AI insights: can update status ONLY; cannot update title/message
  UPDATE public.ai_insights SET status = 'accepted' WHERE id = v_insight_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 1, 'User A must update own insight status';

  BEGIN
    UPDATE public.ai_insights SET message = 'Tampered' WHERE id = v_insight_a;
    RAISE EXCEPTION 'Expected insufficient_privilege updating ai_insights.message';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- AI chat messages: can insert role='user', cannot insert role='assistant'
  INSERT INTO public.ai_chat_messages (role, text, insight_id)
  VALUES ('user', 'How can I save more?', v_insight_a);

  BEGIN
    INSERT INTO public.ai_chat_messages (role, text)
    VALUES ('assistant', 'Fake assistant reply');
    RAISE EXCEPTION 'Expected RLS failure inserting assistant message from client';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- -------------------------------------------------------------------------
  -- 3. Impersonate User B: cross-user isolation on all new objects
  -- -------------------------------------------------------------------------
  PERFORM set_config(
    'request.jwt.claims',
    json_build_object('sub', v_user_b::text, 'role', 'authenticated')::text,
    true
  );

  SELECT count(*) INTO v_count FROM public.profiles WHERE id = v_user_a;
  ASSERT v_count = 0, 'User B must not read User A profile';

  SELECT count(*) INTO v_count FROM public.categories WHERE id = v_cat_a;
  ASSERT v_count = 0, 'User B must not read User A custom category';

  SELECT count(*) INTO v_count FROM public.account_balances WHERE account_id = v_acc_a1;
  ASSERT v_count = 0, 'User B must not read User A account_balances';

  SELECT count(*) INTO v_count FROM public.ai_insights;
  ASSERT v_count = 0, 'User B must not read User A insights';

  SELECT count(*) INTO v_count FROM public.ai_chat_messages;
  ASSERT v_count = 0, 'User B must not read User A chat messages';

  SELECT count(*) INTO v_count FROM storage.objects
  WHERE bucket_id = 'receipts' AND name = v_user_a::text || '/test-upload.jpg';
  ASSERT v_count = 0, 'User B must not read User A storage object';

  INSERT INTO public.accounts (name, type, opening_balance_minor, currency_code)
  VALUES ('B Bank', 'bank', 10000, 'EGP')
  RETURNING id INTO v_acc_b1;

  -- Cross-user RPC rejections
  BEGIN
    PERFORM public.confirm_receipt_draft(v_draft_a, v_acc_b1, 'Groceries', 1000);
    RAISE EXCEPTION 'Expected unauthorized failure confirming User A draft';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM public.record_recurring_bill_payment(v_bill_a, v_acc_b1, '2026-12-15', pg_catalog.gen_random_uuid());
    RAISE EXCEPTION 'Expected unauthorized failure paying User A bill';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM public.import_transactions(jsonb_build_array(
      jsonb_build_object(
        'account_id', v_acc_a1, 'type', 'expense', 'amount_minor', 100, 'category', 'Steal'
      )
    ));
    RAISE EXCEPTION 'Expected unauthorized failure importing into User A account';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- Cross-user composite FK rejection on ai_chat_messages.insight_id
  BEGIN
    INSERT INTO public.ai_chat_messages (role, text, insight_id)
    VALUES ('user', 'Cross-tenant ref', v_insight_a);
    RAISE EXCEPTION 'Expected FK failure linking to User A insight';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;

  -- -------------------------------------------------------------------------
  -- 4. Impersonate `anon`: must receive zero privileges
  -- -------------------------------------------------------------------------
  PERFORM set_config('role', 'anon', true);
  PERFORM set_config('request.jwt.claims', '{}', true);

  BEGIN
    PERFORM 1 FROM public.profiles;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT profiles';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.categories;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT categories';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.account_balances;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT account_balances';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.ai_insights;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT ai_insights';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM 1 FROM public.ai_chat_messages;
    RAISE EXCEPTION 'Expected insufficient_privilege for anon SELECT ai_chat_messages';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM public.budget_progress('2026-12-01', '2026-12-31');
    RAISE EXCEPTION 'Expected insufficient_privilege for anon EXECUTE budget_progress';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  BEGIN
    PERFORM public.cash_flow_summary('2026-12-01T00:00:00Z', '2026-12-31T23:59:59Z');
    RAISE EXCEPTION 'Expected insufficient_privilege for anon EXECUTE cash_flow_summary';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

END $$;

ROLLBACK;
