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
  (NULL, 'dining_drinks',   'Dining & Drinks',   'طعام ومشروبات',  'expense',  'local_cafe',     'amber'),
  (NULL, 'groceries',       'Groceries',         'بقالة',          'expense',  'shopping_cart',  'emerald'),
  (NULL, 'transport',       'Transport',         'مواصلات',        'expense',  'directions_car', 'blue'),
  (NULL, 'housing',         'Housing',           'سكن',            'expense',  'home',           'indigo'),
  (NULL, 'utilities',       'Utilities',         'مرافق وفواتير',  'expense',  'bolt',           'cyan'),
  (NULL, 'shopping',        'Shopping',          'تسوق',           'expense',  'local_offer',    'pink'),
  (NULL, 'entertainment',   'Entertainment',     'ترفيه',          'expense',  'movie',          'purple'),
  (NULL, 'subscriptions',   'Subscriptions',     'اشتراكات',       'expense',  'tv',             'violet'),
  (NULL, 'health_medical',  'Health & Medical',  'صحة وعلاج',      'expense',  'medical',        'rose'),
  (NULL, 'salary',          'Salary',            'راتب',           'income',   'payments',       'green'),
  (NULL, 'freelance',       'Freelance',         'عمل حر',         'income',   'work',           'teal'),
  (NULL, 'transfer',        'Transfer',          'تحويل',          'transfer', 'swap_horiz',     'slate'),
  (NULL, 'other',           'Other',             'أخرى',           'both',     'category',       'gray')
ON CONFLICT (
  COALESCE(owner_id, '00000000-0000-0000-0000-000000000000'::uuid),
  pg_catalog.lower(pg_catalog.btrim(name_key))
) DO NOTHING;
