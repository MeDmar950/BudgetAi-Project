-- BudgetAI RLS Isolation & Atomic Transfer Verification Script
-- Execute inside a transaction (rolled back cleanly at the end).

BEGIN;

DO $$
DECLARE
  v_user_a uuid := '11111111-1111-1111-1111-111111111111';
  v_user_b uuid := '22222222-2222-2222-2222-222222222222';
  v_acc_a1 uuid;
  v_acc_a2 uuid;
  v_acc_b1 uuid;
  v_budget_a uuid;
  v_tx_a uuid;
  v_transfer public.transactions%ROWTYPE;
  v_count int;
BEGIN
  -- Seed two test users in auth.users (triggers profile creation).
  INSERT INTO auth.users (id, instance_id, email, encrypted_password, email_confirmed_at, aud, role, raw_user_meta_data, created_at, updated_at)
  VALUES
    (v_user_a, '00000000-0000-0000-0000-000000000000', 'user_a@budgetai.test', 'hash', now(), 'authenticated', 'authenticated', '{"display_name":"User A"}', now(), now()),
    (v_user_b, '00000000-0000-0000-0000-000000000000', 'user_b@budgetai.test', 'hash', now(), 'authenticated', 'authenticated', '{"display_name":"User B"}', now(), now());

  -- Impersonate User A
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_user_a::text, 'role', 'authenticated')::text, true);

  INSERT INTO public.accounts (name, account_type, opening_balance_minor)
  VALUES ('CIB Bank', 'bank', 100000)
  RETURNING id INTO v_acc_a1;

  INSERT INTO public.accounts (name, account_type, opening_balance_minor)
  VALUES ('Cash Wallet', 'cash', 20000)
  RETURNING id INTO v_acc_a2;

  INSERT INTO public.budgets (name, category, limit_minor, period_type, period_start)
  VALUES ('Groceries Monthly', 'Groceries', 300000, 'monthly', date_trunc('month', now())::date)
  RETURNING id INTO v_budget_a;

  INSERT INTO public.transactions (account_id, type, amount_minor, category, description)
  VALUES (v_acc_a1, 'income', 50000, 'Salary', 'Monthly salary')
  RETURNING id INTO v_tx_a;

  -- Verify atomic transfer RPC succeeds for User A
  SELECT * INTO v_transfer
  FROM public.create_transfer(v_acc_a1, v_acc_a2, 40000, 'ATM Withdrawal', 'Cash out');

  ASSERT v_transfer.owner_id = v_user_a, 'Transfer owner_id must match User A';
  ASSERT v_transfer.type = 'transfer', 'Transfer type must be transfer';
  ASSERT v_transfer.amount_minor = 40000, 'Transfer amount must be 40000';

  -- Verify owner_id spoofing is blocked on insert
  BEGIN
    INSERT INTO public.accounts (owner_id, name) VALUES (v_user_b, 'Spoofed');
    RAISE EXCEPTION 'Expected RLS failure for spoofed owner_id';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- Impersonate User B
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_user_b::text, 'role', 'authenticated')::text, true);

  SELECT count(*) INTO v_count FROM public.accounts;
  ASSERT v_count = 0, 'User B must not see User A accounts';

  SELECT count(*) INTO v_count FROM public.transactions;
  ASSERT v_count = 0, 'User B must not see User A transactions';

  SELECT count(*) INTO v_count FROM public.budgets;
  ASSERT v_count = 0, 'User B must not see User A budgets';

  SELECT count(*) INTO v_count FROM public.profiles;
  ASSERT v_count = 1, 'User B must only see own profile';

  -- Create User B account
  INSERT INTO public.accounts (name, account_type, opening_balance_minor)
  VALUES ('Vodafone Cash', 'wallet', 5000)
  RETURNING id INTO v_acc_b1;

  -- Verify User B cannot attach transaction to User A account
  BEGIN
    INSERT INTO public.transactions (account_id, type, amount_minor, category)
    VALUES (v_acc_a1, 'expense', 1000, 'Steal');
    RAISE EXCEPTION 'Expected RLS failure for cross-tenant account_id';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- Verify User B cannot transfer to/from User A account via RPC
  BEGIN
    PERFORM public.create_transfer(v_acc_b1, v_acc_a1, 1000);
    RAISE EXCEPTION 'Expected authorization failure for cross-tenant transfer';
  EXCEPTION WHEN insufficient_privilege THEN
    NULL;
  END;

  -- Verify User B cannot update User A budget
  UPDATE public.budgets SET limit_minor = 1 WHERE id = v_budget_a;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  ASSERT v_count = 0, 'User B must not update User A budget';
END $$;

ROLLBACK;
