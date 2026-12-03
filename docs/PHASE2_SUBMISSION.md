# BudgetAI — Phase 2 Project Submission Documentation

- **Course:** Professional Training in Mobile Apps
- **Project:** BudgetAI (Egypt-First Personal Finance Mobile App)
- **Repository:** https://github.com/MeDmar950/BudgetAi-Project
- **Scope Compliance:** 100% Flutter UI Implementation using local Dart mock data only (zero REST APIs, zero `http`/`dio`, zero Firebase/Supabase/database dependencies on `main`).

---

## 1.1 Phase 1 Updates

### App Summary (From Phase 1)
**BudgetAI** is an Egypt-first personal finance application designed to help users track multi-wallet balances (Bank, Cash, Vodafone Cash, InstaPay), log income/expenses/transfers, manage monthly category budgets with threshold alerts, inspect cash flow analytics, scan paper receipts via an OCR draft-confirmation workflow, track recurring bills/subscriptions, and consult an advisory AI financial assistant—fully supporting **Arabic (RTL)** and **English (LTR)** with **EGP** formatting.

### Changelog After Phase 1 Feedback
1. **Obsidian Glassmorphism Design System Refinement**: Consolidated all color tokens into `AppColors` (`lib/core/theme/app_colors.dart`), typography scale tokens into `AppTypography` (`lib/core/theme/app_typography.dart`), and spacing constants into `AppSpacing` (`lib/core/theme/app_spacing.dart`), supporting seamless **Dark & Light themes** with zero hard-coded colors or font sizes in feature screens.
2. **Full-Flow Navigation Expansion**: Added dedicated sub-screens for `Forgot Password`, `Accounts List`, `Create Account`, `Manual Entry / Edit Transaction`, `Transaction Details`, `Create Budget`, `Quick Budgets Manager`, `Bills Tracker`, `Recurring Bills`, `OCR Draft Scanner`, `Draft Review`, `AI Assistant Chat`, and `Import CSV` using `go_router` with a 5-tab `StatefulShellRoute` bottom dock.
3. **Egyptian Localization & Formatters**: Added dedicated Egyptian currency, date, and number formatters (`lib/core/localization/`) with Eastern/Western Arabic digit support and full `flutter gen-l10n` ARB bundles (`app_ar.arb`, `app_en.arb`).
4. **Financial Correctness & Repository Layer**: Built a clean mock repository layer (`MockAccountsRepository`, `MockTransactionsRepository`, `MockBudgetsRepository`, `MockAuthRepository`, `MockOcrData`, `MockRecurringData`, `AiClient`) with integer minor-unit `Money` arithmetic and `BalanceCalculator` invariants (internal transfers and unconfirmed OCR drafts never inflate income/expense).
5. **Custom App Icon & Polish**: Registered Cairo fonts and brand assets in `pubspec.yaml`, generated custom launcher icons for Android, Web, and Windows from `assets/images/app_logo.png`, and added `EmptyStateWidget`, `ErrorStateWidget`, and `LoadingStateWidget`.

---

## 1.2 Project Structure (`lib/`)

```text
lib/
├── main.dart                                  # App entry point, ThemeMode & Locale state, MaterialApp.router
├── l10n/                                      # Localization ARB files & generated AppLocalizations (AR/EN)
│   ├── app_ar.arb
│   ├── app_en.arb
│   └── app_localizations*.dart
├── core/                                      # Shared foundation across all features
│   ├── constants/app_assets.dart              # Registered image & icon asset path constants
│   ├── localization/                          # Egyptian currency, date & number formatters + BuildContext helpers
│   ├── money/                                 # Integer minor-unit Money & Currency value objects
│   ├── routing/                               # AppRoutes constants, GoRouter config, and 5-tab MainShellScaffold
│   ├── theme/                                 # AppColors, AppTypography, AppSpacing, AppTheme (Dark & Light)
│   └── widgets/                               # Reusable UI kit (GlassCard, GradientPrimaryButton, AppTextField,
│                                              # FigmaBrandHeader, FigmaInputField, MoneyDisplay, Empty/Error/Loading states)
└── features/                                  # Feature-first Clean Architecture modules (domain / data / presentation)
    ├── auth/                                  # Splash, Onboarding, Login, Register, Forgot Password, MockAuthRepository
    ├── accounts/                              # Dashboard Home, Accounts List, Create/Edit Account, MockAccountsRepository
    ├── transactions/                          # Transactions Ledger (Search/Filters), Manual Entry, Details,
    │                                          # BalanceCalculator, MockTransactionsRepository
    ├── budgets/                               # Budgets overview, Animated progress cards, Create/Edit sheets,
    │                                          # Bills Tracker, MockBudgetsRepository
    ├── analytics/                             # Live BalanceCalculator Cash Flow overview, Trajectory chart, Category breakdown
    ├── ocr/                                   # Receipt Scanner, Mock OCR Scanner, Isolated Draft Review & Confirm
    ├── recurring/                             # Recurring Bills & Subscriptions list + Add Bill dialog
    ├── ai_assistant/                          # Advisory AI Chat screen, Insight Bubbles, Non-authoritative guardrails
    └── settings/                              # Profile, Language & Theme toggles, Import CSV, Quick Feature Links, Logout
```

---

## 1.3 Screens Mapping

| # | Design Screen | Flutter Widget | File Path | Route (`AppRoutes`) | App Screenshot |
|---|---|---|---|---|---|
| 1 | Splash | `SplashScreen` | `lib/features/auth/presentation/splash_screen.dart` | `/splash` | — |
| 2 | Onboarding | `OnboardingScreen` | `lib/features/auth/presentation/onboarding_screen.dart` | `/onboarding` | `docs/screenshots/01_onboarding.png` |
| 3 | Login | `LoginScreen` | `lib/features/auth/presentation/login_screen.dart` | `/login` | `docs/screenshots/02_login.png` |
| 4 | Register | `RegisterScreen` | `lib/features/auth/presentation/register_screen.dart` | `/register` | — |
| 5 | Forgot Password | `ForgotPasswordScreen` | `lib/features/auth/presentation/forgot_password_screen.dart` | `/forgot-password` | — |
| 6 | Home Dashboard | `AccountsScreen` | `lib/features/accounts/presentation/accounts_screen.dart` | `/` | `docs/screenshots/03_dashboard.png` |
| 7 | Accounts List | `AccountsListScreen` | `lib/features/accounts/presentation/accounts_list_screen.dart` | `/accounts/list` | — |
| 8 | Create / Edit Account | `CreateAccountScreen` / `AccountFormSheet` | `lib/features/accounts/presentation/create_account_screen.dart` | `/accounts/create` | — |
| 9 | Transactions Ledger | `TransactionsScreen` | `lib/features/transactions/presentation/transactions_screen.dart` | `/transactions` | `docs/screenshots/04_transactions.png` |
| 10 | Add / Edit Transaction | `ManualEntryScreen` | `lib/features/transactions/presentation/manual_entry_screen.dart` | `/transactions/add` | — |
| 11 | Transaction Details | `TransactionDetailsScreen` | `lib/features/transactions/presentation/transaction_details_screen.dart` | `/transactions/details` | — |
| 12 | Budgets Overview | `BudgetsScreen` | `lib/features/budgets/presentation/budgets_screen.dart` | `/budgets` | `docs/screenshots/05_budgets.png` |
| 13 | Quick Budgets (Animated) | `SimpleBudgetsScreen` / `BudgetFormSheet` | `lib/features/budgets/presentation/simple_budgets_screen.dart` | `/budgets/manage` | — |
| 14 | Create Budget | `CreateBudgetScreen` | `lib/features/budgets/presentation/create_budget_screen.dart` | `/budgets/create` | — |
| 15 | Bills Tracker | `BillsTrackerScreen` | `lib/features/budgets/presentation/bills_tracker_screen.dart` | `/budgets/bills` | — |
| 16 | Analytics & Cash Flow | `AnalyticsScreen` | `lib/features/analytics/presentation/analytics_screen.dart` | `/analytics` | `docs/screenshots/06_analytics.png` |
| 17 | Settings & Profile | `SettingsScreen` | `lib/features/settings/presentation/settings_screen.dart` | `/settings` | `docs/screenshots/07_settings.png` |
| 18 | Import CSV | `ImportCsvScreen` | `lib/features/settings/presentation/import_csv_screen.dart` | `/settings/import-csv` | — |
| 19 | OCR Receipt Scanner | `OcrScannerScreen` / `ReceiptScannerScreen` | `lib/features/ocr/presentation/ocr_scanner_screen.dart` | `/ocr/draft-scan` & `/ocr/scan` | `docs/screenshots/08_ocr_scanner.png` |
| 20 | OCR Draft Review | `DraftReviewScreen` | `lib/features/ocr/presentation/draft_review_screen.dart` | Pushed from Scanner | — |
| 21 | Recurring Bills | `RecurringBillsScreen` | `lib/features/recurring/presentation/recurring_bills_screen.dart` | `/recurring/bills` | `docs/screenshots/09_recurring_bills.png` |
| 22 | AI Assistant Chat | `AiChatScreen` | `lib/features/ai_assistant/presentation/ai_chat_screen.dart` | `/ai/chat` | `docs/screenshots/10_ai_chat.png` |

*(Note: Add your Phase 1 Figma design screenshots side-by-side next to the rendered app screenshots from `docs/screenshots/` before final PDF export.)*

---

## 1.4 Team Task Distribution

| # | Member Name | Student ID | Owned Feature / Module | Key Screens, Widgets & Files Implemented |
|---|---|---|---|---|
| 1 | Ziad Mahmoud (Team Lead) | `[Add ID]` | Architecture, Figma Design System, Routing & Integration | `app_theme.dart`, `app_colors.dart`, `app_typography.dart`, `glass_card.dart`, `gradient_primary_button.dart`, `app_router.dart`, `main_shell_scaffold.dart` |
| 2 | Renad Hussein | `[Add ID]` | Localization (AR/EN) & Egyptian Formatters | `app_ar.arb`, `app_en.arb`, `egyptian_currency_formatter.dart`, `egyptian_date_formatter.dart`, `egyptian_number_formatter.dart` |
| 3 | Shahd Khaled | `[Add ID]` | Core Reusable UI Kit & State Widgets | `app_button.dart`, `app_card.dart`, `app_text_field.dart`, `money_display.dart`, `empty_state_widget.dart`, `error_state_widget.dart`, `loading_state_widget.dart` |
| 4 | `[Member 4 Name]` | `[Add ID]` | Splash, Onboarding, Auth & Settings UI | `splash_screen.dart`, `onboarding_screen.dart`, `login_screen.dart`, `register_screen.dart`, `forgot_password_screen.dart`, `settings_screen.dart`, `mock_auth_repository.dart` |
| 5 | Menna Kasem | `[Add ID]` | Accounts & Home Dashboard | `mock_accounts_repository.dart`, `accounts_screen.dart`, `accounts_list_screen.dart`, `create_account_screen.dart`, `account_form_sheet.dart` |
| 6 | Abdallah | `[Add ID]` | Transactions Ledger & Add/Edit Flow | `mock_transactions_repository.dart`, `transactions_screen.dart`, `manual_entry_screen.dart`, `transaction_details_screen.dart` |
| 7 | Abdulrahman | `[Add ID]` | Budgets & Categories | `budget_model.dart`, `mock_budgets_repository.dart`, `simple_budgets_screen.dart`, `budget_form_sheet.dart`, `budgets_screen.dart` |
| 8 | `[Member 8 Name]` | `[Add ID]` | Analytics & Cash Flow | `analytics_screen.dart`, `BalanceCalculator` integration, spend trajectory chart & live category breakdown |
| 9 | Mohamed Gaber | `[Add ID]` | OCR Receipt Scanner & Recurring Bills | `mock_ocr_data.dart`, `ocr_scanner_screen.dart`, `draft_review_screen.dart`, `recurring_bill.dart`, `mock_recurring_data.dart`, `recurring_bills_screen.dart` |
| 10 | `[Member 10 Name]` | `[Add ID]` | AI Assistant Chat & Phase 2 Documentation | `ai_client.dart`, `ai_insight_bubble.dart`, `ai_chat_screen.dart`, `PHASE2_SUBMISSION.md` |
