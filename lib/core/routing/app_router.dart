import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/accounts/presentation/add_account_screen.dart';
import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/budgets/domain/budget.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/budgets/presentation/create_budget_screen.dart';
import '../../features/home/presentation/home_dashboard_screen.dart';
import '../../features/ocr/presentation/ocr_scanner_screen.dart';
import '../../features/recurring/presentation/recurring_bills_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/presentation/add_transaction_screen.dart';
import '../../features/transactions/presentation/import_csv_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import 'app_routes.dart';
import 'main_shell_scaffold.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Builds the application GoRouter with stateful shell navigation for the 5 tabs
/// and top-level routes for splash, onboarding, auth, and detail/creation flows.
GoRouter createAppRouter({
  required VoidCallback onToggleLanguage,
  required Locale Function() getLocale,
  required VoidCallback onToggleTheme,
  required ThemeMode Function() getThemeMode,
  required MockAuthRepository authRepository,
  String initialLocation = AppRoutes.splash,
}) {
  final drillDownCategory = ValueNotifier<String?>(null);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    routes: [
      // Launch & Auth Top-Level Routes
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

      // Accounts Flows
      GoRoute(
        path: AppRoutes.accountsList,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AccountsScreen(
          onToggleLanguage: onToggleLanguage,
          currentLocale: getLocale(),
        ),
      ),
      GoRoute(
        path: AppRoutes.addAccount,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AddAccountScreen(
          isFirstTimeSetup: state.extra as bool? ?? false,
        ),
      ),

      // Transactions Flows
      GoRoute(
        path: AppRoutes.addTransaction,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AddTransactionScreen(
          existingTransaction: state.extra as Transaction?,
        ),
      ),
      GoRoute(
        path: AppRoutes.transactionDetails,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => TransactionDetailsScreen(
          transaction: state.extra! as Transaction,
        ),
      ),
      GoRoute(
        path: AppRoutes.importCsv,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ImportCsvScreen(),
      ),

      // Budgets Flows
      GoRoute(
        path: AppRoutes.createBudget,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => CreateBudgetScreen(
          existingBudget: state.extra as Budget?,
        ),
      ),

      // OCR Receipt Scanner & Recurring Bills
      GoRoute(
        path: AppRoutes.ocrScan,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OcrScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.recurringBills,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecurringBillsScreen(),
      ),

      // 5-Tab Stateful Navigation Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          // 0: Home Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.accounts,
                builder: (context, state) => HomeDashboardScreen(
                  onToggleLanguage: onToggleLanguage,
                  currentLocale: getLocale(),
                  userDisplayName: authRepository.currentSession?.displayName,
                  onNavigateToTab: (idx) => StatefulNavigationShell.of(
                    context,
                  ).goBranch(idx),
                ),
              ),
            ],
          ),

          // 1: Smart Analytics
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) => AnalyticsScreen(
                  onOpenBudgets: () =>
                      StatefulNavigationShell.of(context).goBranch(2),
                  onDrillDownCategory: (category) {
                    drillDownCategory.value = category;
                    StatefulNavigationShell.of(context).goBranch(3);
                  },
                ),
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

          // 3: Transactions
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                builder: (context, state) => ValueListenableBuilder<String?>(
                  valueListenable: drillDownCategory,
                  builder: (context, cat, _) => TransactionsScreen(
                    initialCategoryFilter: cat,
                  ),
                ),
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
