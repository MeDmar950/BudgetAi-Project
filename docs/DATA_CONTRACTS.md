# Domain / Data Contracts

These contracts match the Supabase migrations in `supabase/migrations/` (`001_initial_schema.sql` through `007_ai_insights_and_chat.sql`) and the Dart domain models under `lib/features/*/domain/`.

All user-owned tables use `owner_id` (NOT `owner_user_id`; `uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE`), `currency_code` (`text NOT NULL DEFAULT 'EGP'`), `created_at`, and `updated_at` (`timestamptz` with update trigger). `profiles` uses `id` referencing `auth.users(id)`.

## Enum Mapping (Dart camelCase ↔ PostgreSQL snake_case)

| Dart Enum | Dart Value | PostgreSQL Value |
| :--- | :--- | :--- |
| `AccountType` | `bank` | `'bank'` |
| `AccountType` | `cash` | `'cash'` |
| `AccountType` | `vodafoneCash` | `'vodafone_cash'` |
| `AccountType` | `instaPay` | `'instapay'` |
| `AccountType` | `savings` | `'savings'` |
| `AccountType` | `other` | `'other'` |
| `TransactionType` | `income` | `'income'` |
| `TransactionType` | `expense` | `'expense'` |
| `TransactionType` | `transfer` | `'transfer'` |
| `BillFrequency` | `monthly` | `'monthly'` |
| `BillFrequency` | `quarterly` | `'quarterly'` |
| `BillFrequency` | `yearly` | `'yearly'` |
| `ReceiptDraftStatus` | `draft` | `'draft'` |
| `ReceiptDraftStatus` | `confirmed` | `'confirmed'` |
| `ReceiptDraftStatus` | `discarded` | `'discarded'` |
| `CategoryTransactionType` | `income` / `expense` / `transfer` / `both` | `'income'` / `'expense'` / `'transfer'` / `'both'` |
| `BudgetPeriod` | `weekly` / `monthly` / `yearly` | `'weekly'` / `'monthly'` / `'yearly'` |
| `AiInsightStatus` | `newInsight` / `accepted` / `dismissed` | `'new'` / `'accepted'` / `'dismissed'` |
| `AiChatRole` | `user` / `assistant` | `'user'` / `'assistant'` |

## Account (`public.accounts`)
- `id` (`uuid`, PK)
- `owner_id` (`uuid`, FK → `auth.users(id)`)
- `name` (`text`, non-empty)
- `name_ar` (`text`, nullable)
- `type` (`'bank' | 'cash' | 'vodafone_cash' | 'instapay' | 'savings' | 'other'`)
- `opening_balance_minor` (`bigint`, may be negative)
- `subtitle` (`text`, nullable)
- `subtitle_ar` (`text`, nullable)
- `include_in_total` (`boolean`, default `true`)
- `is_archived` (`boolean`, default `false`)
- `currency_code` (`text`, ISO 4217 uppercase, default `'EGP'`)
- `created_at` / `updated_at` (`timestamptz`)
- Unique key `(id, owner_id)` for tenant-safe composite foreign keys.
- Balance is **derived** from `opening_balance_minor` and non-draft transactions; never stored.

## Transaction (`public.transactions`)
- `id` (`uuid`, PK)
- `owner_id` (`uuid`, FK → `auth.users(id)`)
- `account_id` (`uuid`, composite FK `(account_id, owner_id) → accounts(id, owner_id)`)
- `destination_account_id` (`uuid`, nullable, composite FK `(destination_account_id, owner_id) → accounts(id, owner_id)`)
- `type` (`'income' | 'expense' | 'transfer'`)
- `amount_minor` (`bigint`, strictly positive `> 0`)
- `currency_code` (`text`, default `'EGP'`)
- `category` (`text`, non-empty)
- `description` (`text`, default `''`)
- `occurred_at` (`timestamptz`)
- `is_draft` (`boolean`, default `false`)
- `client_request_id` (`uuid`, nullable, unique per `owner_id` for idempotent transfers; added in `002`)
- `created_at` / `updated_at` (`timestamptz`)
- Unique key `(id, owner_id)` for tenant-safe composite foreign keys.
- Transfers are **one canonical row** created via `public.create_transfer(...)` (`SECURITY INVOKER`, `SET search_path = ''`, revoked from `PUBLIC`/`anon`).

## Budget (`public.budgets`)
- `id` (`uuid`, PK)
- `owner_id` (`uuid`, FK → `auth.users(id)`)
- `category` (`text`, non-empty)
- `limit_minor` (`bigint`, strictly positive `> 0`)
- `period` (`'weekly' | 'monthly' | 'yearly'`, default `'monthly'`)
- `currency_code` (`text`, default `'EGP'`)
- `created_at` / `updated_at` (`timestamptz`)
- `spent` is **derived** from non-draft expense transactions; never stored.

## Recurring Bill (`public.recurring_bills`)
- `id` (`uuid`, PK)
- `owner_id` (`uuid`, FK → `auth.users(id)`)
- `name` (`text`, non-empty)
- `amount_minor` (`bigint`, strictly positive `> 0`)
- `currency_code` (`text`, default `'EGP'`)
- `category` (`text`, non-empty)
- `frequency` (`'monthly' | 'quarterly' | 'yearly'`, default `'monthly'`)
- `day_of_month` (`smallint`, checked `1..28`)
- `is_active` (`boolean`, default `true`)
- `next_due_date` (`date`, nullable)
- `linked_account_id` (`uuid`, nullable, composite FK `(linked_account_id, owner_id) → accounts(id, owner_id) ON DELETE SET NULL (linked_account_id)`)
- `created_at` / `updated_at` (`timestamptz`)

## Receipt / OCR Draft (`public.receipt_drafts`)
- `id` (`uuid`, PK)
- `owner_id` (`uuid`, FK → `auth.users(id)`)
- `raw_ocr_text` (`text`, default `''`)
- `extracted_amount_minor` (`bigint`, nullable, `> 0` when set)
- `currency_code` (`text`, default `'EGP'`)
- `detected_merchant` (`text`, nullable)
- `detected_date` (`timestamptz`)
- `suggested_category` (`text`, nullable)
- `receipt_image_path` (`text`, nullable; private storage path only, rejects `http://` / `https://`)
- `status` (`'draft' | 'confirmed' | 'discarded'`, default `'draft'`)
- `linked_transaction_id` (`uuid`, nullable, composite FK `(linked_transaction_id, owner_id) → transactions(id, owner_id) ON DELETE SET NULL (linked_transaction_id)`)
- `created_at` / `updated_at` (`timestamptz`)
- Drafts never affect balances; no trigger creates transactions from drafts.

## Required Invariants
- Every user-owned table enables RLS with separate `SELECT`, `INSERT`, `UPDATE` (`USING` + `WITH CHECK`), and `DELETE` policies restricted to `authenticated` and `owner_id = (SELECT auth.uid())`. `anon` receives no access.
- Cross-user references are blocked by composite foreign keys `(fk_id, owner_id)`.
- `owner_id` cannot be reassigned on update (trigger-enforced).
- Transfers require `destination_account_id IS NOT NULL AND destination_account_id <> account_id`; non-transfers require `destination_account_id IS NULL`.
- All monetary values are integer minor units (`bigint`). Amounts are strictly positive except `accounts.opening_balance_minor`.
- Schema changes require team-lead review and authorization/data-integrity tests.

## Added in Migrations `004`–`007`

### Profile (`public.profiles`)
- `id` (`uuid`, PK & FK → `auth.users(id)` cascade; immutable via trigger)
- `display_name` (`text`), `avatar_url` (`text`, nullable)
- `locale` (`'ar' | 'en'`, default `'ar'`), `theme_mode` (`'dark' | 'light' | 'system'`, default `'dark'`)
- `default_currency` (`text`, default `'EGP'`), `notifications_enabled` (`boolean`, default `true`)
- Created automatically by `handle_new_user()` trigger on `auth.users` (sole `SECURITY DEFINER` exception). Users may `SELECT`/`UPDATE` only their own row; direct `INSERT`/`DELETE` blocked.

### Category (`public.categories`)
- `id` (`uuid`, PK), `owner_id` (`uuid`, nullable — `NULL` for read-only system rows)
- `name_key`, `name_en`, `name_ar` (`text`, unique case-insensitively per owner)
- `transaction_type` (`'income' | 'expense' | 'transfer' | 'both'`), `icon_key`, `color_token`, `is_archived`
- Existing `category` text columns on `transactions`, `budgets`, `recurring_bills`, and `receipt_drafts` remain text with no FK.

### Ledger Views & RPCs (`005`–`006`)
- `budgets`: adds `alert_threshold_percent` (`smallint`, `1..100`, default `80`) and unique `(owner_id, category, period, currency_code)`.
- View `account_balances` (`security_invoker = true`): computes exact `balance_minor` excluding drafts.
- RPC `budget_progress(p_period_start, p_period_end)`: returns `spent_minor`, `remaining_minor`, and `progress_status` (`safe` / `warning` ≥ threshold / `over` > 100%).
- RPC `cash_flow_summary(p_from, p_to)`: returns `income_minor`, `expense_minor`, `net_minor`, and `expense_by_category` (`jsonb`), excluding transfers and drafts.
- RPC `import_transactions(p_rows jsonb)`: atomic CSV import (max 500 rows, no transfers, idempotent via `client_request_id`).
- Private bucket `receipts` (10 MB, image/PDF MIME allowlist, `<auth.uid()>/` path policy). `receipt_drafts.receipt_image_path` enforces `<owner_id>/` prefix.
- RPC `confirm_receipt_draft(...)`: atomic, idempotent draft → expense transaction confirmation.
- RPC `record_recurring_bill_payment(...)`: atomic, idempotent bill payment advancing `next_due_date` (1–28 day rule).

### Advisory AI (`007`)
- `ai_insights`: `period_start`, `period_end`, `insight_type`, `title`, `message`, `suggested_action`, `actionable_category`, `source_metrics` (`jsonb`), `status` (`'new' | 'accepted' | 'dismissed'`). Clients may only `SELECT` and `UPDATE (status)`.
- `ai_chat_messages`: `role` (`'user' | 'assistant'`), `text`, optional `insight_id` (composite FK `(insight_id, owner_id)`). Clients may only `SELECT` and `INSERT` with `role = 'user'`.
- Edge Function stub: `supabase/functions/ai-assistant/index.ts` (interface only pending DECISION 004).
