# BudgetAI — Egypt-First Personal Finance App (Phase 2)

BudgetAI is a smart personal finance Flutter application tailored for Egypt, supporting **Arabic (RTL)** and **English (LTR)**, **Egyptian Pound (EGP)** integer minor units (`Money`), Dark & Light Material 3 themes inspired by our Figma Obsidian Glassmorphism design, and a clean repository architecture powered purely by local Dart mock data for Phase 2.

---

## 📱 App Screenshots

| Onboarding | Login | Home Dashboard | Transactions | Budgets |
| :---: | :---: | :---: | :---: | :---: |
| ![Onboarding](docs/screenshots/01_onboarding.png) | ![Login](docs/screenshots/02_login.png) | ![Dashboard](docs/screenshots/03_dashboard.png) | ![Transactions](docs/screenshots/04_transactions.png) | ![Budgets](docs/screenshots/05_budgets.png) |

| Analytics | Settings | OCR Receipt Scanner | Recurring Bills | AI Assistant Chat |
| :---: | :---: | :---: | :---: | :---: |
| ![Analytics](docs/screenshots/06_analytics.png) | ![Settings](docs/screenshots/07_settings.png) | ![OCR Scanner](docs/screenshots/08_ocr_scanner.png) | ![Recurring Bills](docs/screenshots/09_recurring_bills.png) | ![AI Chat](docs/screenshots/10_ai_chat.png) |

---

## ✨ Implemented Features (Phase 2 — Pure Mock Data UI)

- **Design System & Custom Assets**: Centralized `AppColors`, `AppTypography`, `AppSpacing`, `AppTheme` (Dark & Light), Cairo fonts, custom app launcher icons, and reusable widgets (`GlassCard`, `GradientPrimaryButton`, `AppTextField`, `EmptyStateWidget`, `ErrorStateWidget`, `LoadingStateWidget`, `MoneyDisplay`).
- **Full Navigation Shell (`go_router`)**: 5-tab floating glassmorphic bottom dock + deep-flow routes (`Splash`, `Onboarding`, `Login`, `Register`, `Forgot Password`, `Accounts List`, `Create Account`, `Add/Edit Transaction`, `Transaction Details`, `Create Budget`, `Quick Budgets`, `Bills Tracker`, `Recurring Bills`, `OCR Scanner`, `Draft Review`, `AI Assistant Chat`, `Import CSV`).
- **Accounts & Dashboard**: `MockAccountsRepository` (CIB Bank, Cash, Vodafone Cash, InstaPay) with Add/Edit/Archive/Delete BottomSheet and deterministic total balance calculation.
- **Transactions Ledger**: `MockTransactionsRepository` with live Search, Type Filters (`All / Income / Expense / Transfer`), `EmptyStateWidget`, Add/Edit screen enforcing distinct accounts on transfers, and Transaction Details screen.
- **Budgets & Categories**: `MockBudgetsRepository`, `BudgetModel`, animated progress bars (`AnimatedContainer`) shifting green / yellow / red, and Add/Edit/Delete form sheet.
- **Analytics & Cash Flow**: Live `BalanceCalculator` cash flow overview (strictly excluding internal transfers and drafts), custom spend trajectory curve, and dynamic category breakdown.
- **OCR Receipt Scanner & Recurring Bills**: Simulated OCR receipt scanning -> isolated Draft Review & Confirm flow (`SnackBar`), plus Recurring Bills & Subscriptions list with Add Bill dialog.
- **AI Financial Assistant**: Interactive advisory chat (`AiChatScreen`) with prominent non-authoritative disclaimer and guardrails refusing direct financial mutations.

---

## 🚀 Quick Start & How to Run

### Prerequisites
- Flutter SDK **3.27+** (Dart 3.7+)
- Chrome / Android Emulator / Windows Desktop

### Run Commands

```bash
# 1. Clone and enter the repository
git clone https://github.com/MeDmar950/BudgetAi-Project.git
cd BudgetAi-Project

# 2. Fetch dependencies (pure Flutter UI packages, zero backend/API packages)
flutter pub get

# 3. Generate localization files (Arabic & English)
flutter gen-l10n

# 4. Run the application
flutter run
```

---

## 🧪 Testing & Code Quality

```bash
# Static analysis (0 warnings / 0 errors)
flutter analyze

# Run full unit & widget test suite (110+ tests)
flutter test
```

---

## 🏛️ Architecture & Principles

BudgetAI follows a **Feature-First Clean Architecture**:
- `lib/core/`: `Money`, design tokens (`AppColors`, `AppTypography`, `AppSpacing`, `AppTheme`), Egyptian formatters, reusable widgets, and `go_router` navigation.
- `lib/features/<feature>/`: Self-contained features (`accounts`, `transactions`, `budgets`, `analytics`, `ocr`, `recurring`, `ai_assistant`, `auth`, `settings`) split into `domain/`, `data/` (mock repositories ready to swap in Phase 3), and `presentation/`.
- `lib/l10n/`: Arabic (`app_ar.arb`) and English (`app_en.arb`) localization bundles.

---

## 📚 Documentation Index

- [Phase 2 Submission Document](docs/PHASE2_SUBMISSION.md): Complete Part 1 documentation (Phase 1 updates, `lib/` folder tree, screens mapping, and team distribution).
- [Architecture Guide](docs/ARCHITECTURE.md): System architecture and layer boundaries.
- [Data Contracts](docs/DATA_CONTRACTS.md): Domain models and financial invariants.
- [Team Task Breakdown](docs/TEAM_TASK_BREAKDOWN.md): Contributor ownership matrix.
