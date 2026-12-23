# BudgetAI — Egypt-First Personal Finance App (Final Submission — Group 8)

**BudgetAI** is a full-stack Flutter personal finance application tailored for Egypt, supporting **Arabic (RTL)** and **English (LTR)**, **Egyptian Pound (EGP)** integer minor units (`Money`), Dark & Light Material 3 themes inspired by our Obsidian Glassmorphism design, and a **Hybrid Persistence Architecture** powered by **Supabase PostgreSQL (with Row-Level Security)** and automatic **Local-First (`SharedPreferences`) fallback**.

---

## 📱 App Screenshots

| Onboarding | Login | Home Dashboard | Transactions | Budgets |
| :---: | :---: | :---: | :---: | :---: |
| ![Onboarding](docs/screenshots/01_onboarding.png) | ![Login](docs/screenshots/02_login.png) | ![Dashboard](docs/screenshots/03_dashboard.png) | ![Transactions](docs/screenshots/04_transactions.png) | ![Budgets](docs/screenshots/05_budgets.png) |

| Analytics | Settings | OCR Receipt Scanner | Recurring Bills | AI Assistant Chat |
| :---: | :---: | :---: | :---: | :---: |
| ![Analytics](docs/screenshots/06_analytics.png) | ![Settings](docs/screenshots/07_settings.png) | ![OCR Scanner](docs/screenshots/08_ocr_scanner.png) | ![Recurring Bills](docs/screenshots/09_recurring_bills.png) | ![AI Chat](docs/screenshots/10_ai_chat.png) |

---

## ✨ Key Implemented Features

- **Hybrid Backend & Cloud Sync (Supabase + SharedPreferences)**:
  - Automatic `DataSourceMode.hybridCloud` when `SUPABASE_URL` & `SUPABASE_ANON_KEY` are supplied via `--dart-define-from-file=.env`, with seamless `DataSourceMode.localOnly` fallback when run without `.env`.
  - Complete SQL schema (`supabase/migrations/001`–`007` + bundled [`supabase/all_migrations.sql`](supabase/all_migrations.sql)) with **Row-Level Security (RLS)** on every table, `handle_new_user()` profile trigger, atomic `create_transfer` RPC, `budget_progress` RPC, and `receipts` storage bucket.
- **Authentication & Route Protection**:
  - Email/Password sign-up & login, Password Reset, and **real Google OAuth (PKCE)** via Supabase (`io.budgetai.app://login-callback` on Android/iOS, `Uri.base.origin` on Web).
  - Centralized `Provider` (`ChangeNotifier`) DI container (`AppDependencies`) and reactive `GoRouter` `AuthRedirectGuard`.
- **Accounts & Dashboard**: Full CRUD (Add, Edit, Archive/Unarchive, Delete) for Egyptian channels (Bank, Cash, Vodafone Cash, InstaPay) synced with Supabase `public.accounts` and deterministic `BalanceCalculator` balances.
- **Transactions Ledger & Atomic Transfers**: Live search, type/category filters, Add/Edit/Delete transactions, distinct-account atomic transfers (`create_transfer` RPC), and CSV import.
- **Budgets, Alerts & Recurring Bills**: Monthly budgets synced with `public.budgets`, live expense tracking (excluding internal transfers & drafts), 80% / 100% threshold alerts, and `public.recurring_bills` management.
- **Analytics & Cash Flow**: Live period-filtered cash flow metrics, spend trajectory chart, and category breakdown driven by official `TransactionsController` & `AccountsController`.
- **OCR Receipt Scanner & Draft Isolation**: Scan receipt -> review/edit isolated draft -> confirm into a real transaction (never mutates balances while unconfirmed).
- **Grounded AI Financial Assistant**: Advisory chat (`AiChatScreen`) grounded in live user balances, spending, and budget limits from `BalanceCalculator`, with strict guardrails refusing direct financial mutations.
- **Bilingual Localization & Responsive Polish**: Full AR (RTL) / EN (LTR) localization (`LocalizedErrorMapper`, ARB bundles), unified `AppStateLayout`, and verified **0 overflows across all 22 routes at 320×568 @ 1.3× text scale**.

---

## 🚀 Quick Start & How to Run

### Prerequisites
- Flutter SDK **3.27+** (Dart **3.7+**)
- Chrome / Android Emulator / Android Device / Windows Desktop

### Option A — Instant Run (Local-First Offline Mode, No Setup Needed)

```bash
# 1. Clone the repository
git clone https://github.com/MeDmar950/BudgetAi-Project.git
cd BudgetAi-Project

# 2. Fetch dependencies & generate localizations
flutter pub get
flutter gen-l10n

# 3. Run immediately (falls back cleanly to SharedPreferences local mode)
flutter run
```

### Option B — Full Cloud Mode (Supabase PostgreSQL + Google Sign-In)

1. Run [`supabase/all_migrations.sql`](supabase/all_migrations.sql) once in your **Supabase SQL Editor**.
2. In **Supabase Dashboard → Authentication → Providers → Google**, enable Google with your Web OAuth Client ID & Secret, and add `io.budgetai.app://login-callback` (mobile) and `http://localhost:3000` (web) under **URL Configuration → Redirect URLs**.
3. Copy `.env.example` to `.env` (never committed to git) and fill in your `SUPABASE_URL` and `SUPABASE_ANON_KEY`:
   ```env
   SUPABASE_URL=https://<your-project-ref>.supabase.co
   SUPABASE_ANON_KEY=<your-supabase-anon-key>
   ```
4. Run or build with `--dart-define-from-file=.env`:
   ```bash
   # Android Emulator / Device
   flutter run --dart-define-from-file=.env

   # Chrome Web
   flutter run -d chrome --web-port=3000 --dart-define-from-file=.env

   # Release Android APK
   flutter build apk --release --dart-define-from-file=.env
   ```

---

## 🧪 Testing & Code Quality

```bash
# Static analysis (0 warnings / 0 errors)
flutter analyze

# Full unit & widget test suite (228 tests passing)
flutter test
```

---

## 🏛️ Architecture Overview

BudgetAI follows a **Feature-First Clean Architecture**:
- `lib/core/`: `Money` (integer minor units), `SupabaseConfig`, `AppDependencies` (DI), `AppSettingsController`, `AuthRedirectGuard` & `AppRouter`, design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppTheme`), `LocalizedErrorMapper`, and shared widgets.
- `lib/features/<feature>/`: Self-contained modules (`auth`, `accounts`, `transactions`, `budgets`, `analytics`, `ocr`, `recurring`, `ai_assistant`, `settings`) cleanly split into `domain/`, `data/` (Supabase + Local fallback repositories), and `presentation/`.
- `supabase/`: PostgreSQL migrations (`001`–`007` + `all_migrations.sql`), Edge Function (`ai-assistant`), and SQL verification tests.

---

## 👥 Group 8 Team Members

| Member | Student ID | Primary Ownership |
|---|---|---|
| **Ziad Ahmed Mohamed** *(Team Lead)* | `241008872` | Unified DI/Provider State, `AuthRedirectGuard`, Hybrid Integration & Final Deliverables |
| **Mostafa Salama Mostafa** | `251008755` | Supabase Schema (`001`–`007`), RLS, Edge Function, `SupabaseAuthRepository` & Google OAuth |
| **Menna Qassem** | `241009090` | Hybrid `AccountsRepository`, `AccountsController`, Accounts CRUD & Dashboard |
| **Abdallah Mostafa Gaber** | `241008572` | `SupabaseTransactionsRepository`, Atomic `create_transfer`, `TransactionsController` & Ledger UI |
| **Abdelrhman Ahmed Mohamed** | `241008607` | Hybrid `BudgetsController`, 80%/100% Alerts, Bills Tracker & Budgets UI |
| **Mohammed Ahmed** | `241008731` | Live `AnalyticsScreen`, Period Filtering & Cash Flow Visualizations |
| **Mohamed Gaber** | `241008648` | OCR Draft Review & Confirmation Flow, Recurring Bills Persistence |
| **Mohamed Hossam** | `241008729` | Grounded `AiFinancialSnapshot` / `AiClient` / `AiChatScreen`, Onboarding & CSV Import |
| **Shahd Khaled** | `241008844` | `AppStateLayout`, Responsive Polish & 22-Screen Overflow Audit |
| **Renad Hussein** | `241009319` | `LocalizedErrorMapper`, AR/EN Localization Audit & QA E2E Report |

---

## 📚 Final Submission Deliverables & Documentation

- [Final Project Report (PDF)](docs/Group8_Final_Report.pdf)
- [Final Project Presentation (PPTX)](docs/Group8_Final_Presentation.pptx)
- [QA & E2E Test Report](docs/QA_E2E_REPORT.md)
- [Architecture Guide](docs/ARCHITECTURE.md)
- [Data Contracts](docs/DATA_CONTRACTS.md)
- [Bundled Supabase Migrations SQL](supabase/all_migrations.sql)
