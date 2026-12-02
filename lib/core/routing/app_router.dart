import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_list_screen.dart';
import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/accounts/presentation/create_account_screen.dart';
import '../../features/ai_assistant/presentation/ai_chat_screen.dart';
import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/budgets/presentation/bills_tracker_screen.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/budgets/presentation/create_budget_screen.dart';
import '../../features/budgets/presentation/simple_budgets_screen.dart';
import '../../features/ocr/presentation/ocr_scanner_screen.dart';
import '../../features/ocr/presentation/receipt_scanner_screen.dart';
import '../../features/recurring/presentation/recurring_bills_screen.dart';
import '../../features/settings/presentation/import_csv_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/manual_entry_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../../features/transactions/domain/transaction.dart';
import 'app_routes.dart';
import 'main_shell_scaffold.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Builds the application GoRouter with stateful shell navigation for the 5 tabs
/// and top-level routes for launch, auth, and all Figma deep flows.
GoRouter createAppRouter({
  required VoidCallback onToggleLanguage,
  required Locale Function() getLocale,
  required VoidCallback onToggleTheme,
  required ThemeMode Function() getThemeMode,
  required MockAuthRepository authRepository,
  String initialLocation = AppRoutes.splash,
}) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    routes: [
      // Launch & Auth Top-Level Routes (outside bottom navigation shell)
      GoRoute(
        path: AppRoutes.splash,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            LoginScreen(authRepository: authRepository),
      ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            RegisterScreen(authRepository: authRepository),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ForgotPasswordScreen(authRepository: authRepository),
      ),

      // Deep Flow & Secondary Figma Screens
      GoRoute(
        path: AppRoutes.accountsList,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AccountsListScreen(),
      ),
      GoRoute(
        path: AppRoutes.createAccount,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CreateAccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.transactionDetails,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          return TransactionDetailsScreen(
            transaction: extra is Transaction ? extra : null,
            ledgerView: extra is LedgerTransactionView ? extra : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.addTransaction,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ManualEntryScreen(
          transaction: state.extra is Transaction
              ? state.extra as Transaction
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.createBudget,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CreateBudgetScreen(),
      ),
      GoRoute(
        path: AppRoutes.simpleBudgets,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SimpleBudgetsScreen(),
      ),
      GoRoute(
        path: AppRoutes.billsTracker,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const BillsTrackerScreen(),
      ),
      GoRoute(
        path: AppRoutes.recurringBills,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecurringBillsScreen(),
      ),
      GoRoute(
        path: AppRoutes.ocrScan,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ReceiptScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.ocrDraftScanner,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OcrScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiChat,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AiChatScreen(),
      ),
      GoRoute(
        path: AppRoutes.importCsv,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ImportCsvScreen(),
      ),

      // 5-Tab Stateful Navigation Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          // 0: Dashboard & Overview
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.accounts,
                builder: (context, state) => AccountsScreen(
                  onToggleLanguage: onToggleLanguage,
                  currentLocale: getLocale(),
                  authRepository: authRepository,
                ),
              ),
            ],
          ),

          // 1: Transactions
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),

          // 2: Budgets
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budgets,
                builder: (context, state) => const BudgetsScreen(),
              ),
            ],
          ),

          // 3: Analytics
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),

          // 4: Settings & Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => SettingsScreen(
                  onToggleLanguage: onToggleLanguage,
                  currentLocale: getLocale(),
                  onToggleTheme: onToggleTheme,
                  themeMode: getThemeMode(),
                  authRepository: authRepository,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
