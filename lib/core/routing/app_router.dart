import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_list_screen.dart';
import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/accounts/presentation/create_account_screen.dart';
import '../../features/ai_assistant/presentation/ai_chat_screen.dart';
import '../../features/analytics/presentation/analytics_screen.dart';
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
import '../../features/transactions/data/mock_transactions_repository.dart';
import '../../features/transactions/domain/transaction.dart';
import '../../features/transactions/presentation/manual_entry_screen.dart';
import '../../features/transactions/presentation/transaction_details_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../di/app_dependencies.dart';
import 'app_routes.dart';
import 'auth_redirect_guard.dart';
import 'main_shell_scaffold.dart';

/// Resolves auth-based navigation redirects for [location].
String? resolveAuthRedirect({
  required bool isAuthenticated,
  required String location,
}) => AuthRedirectGuard.evaluate(
  isAuthenticated: isAuthenticated,
  matchedLocation: location,
  redirectAuthenticatedFromAuth: true,
);

/// Builds the application GoRouter with stateful shell navigation for the 5 tabs,
/// reactive [AuthController] refresh notifications, and [AuthRedirectGuard]
/// route protection.
GoRouter createAppRouter({
  required AppDependencies dependencies,
  String initialLocation = AppRoutes.splash,
  bool redirectAuthenticatedFromAuth = false,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final rootNavigatorKey =
      navigatorKey ?? GlobalKey<NavigatorState>(debugLabel: 'root');
  final settings = dependencies.settingsController;
  final authRepo = dependencies.authRepository;
  final authController = dependencies.authController;

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    refreshListenable: authController,
    redirect: (context, state) => AuthRedirectGuard.evaluate(
      isAuthenticated: authController.isAuthenticated,
      matchedLocation: state.matchedLocation,
      redirectAuthenticatedFromAuth: redirectAuthenticatedFromAuth,
    ),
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
            LoginScreen(authController: authController),
      ),
      GoRoute(
        path: AppRoutes.register,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            RegisterScreen(authController: authController),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ForgotPasswordScreen(authController: authController),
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
        builder: (context, state) =>
            AiChatScreen(client: dependencies.aiClient),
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
                builder: (context, state) => ListenableBuilder(
                  listenable: settings,
                  builder: (context, _) => AccountsScreen(
                    onToggleLanguage: settings.toggleLocale,
                    currentLocale: settings.locale,
                    authRepository: authRepo,
                    accountsController: dependencies.accountsController,
                    transactionsRepository:
                        dependencies.transactionsRepository
                            is MockTransactionsRepository
                        ? dependencies.transactionsRepository
                              as MockTransactionsRepository
                        : null,
                  ),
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
                builder: (context, state) => ListenableBuilder(
                  listenable: settings,
                  builder: (context, _) => SettingsScreen(
                    onToggleLanguage: settings.toggleLocale,
                    currentLocale: settings.locale,
                    onToggleTheme: settings.toggleTheme,
                    themeMode: settings.themeMode,
                    authController: authController,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
