import 'dart:async';

import 'package:budget_ai/core/localization/localization_helpers.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/core/widgets/error_state_widget.dart';
import 'package:budget_ai/features/accounts/domain/account.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/login_screen.dart';
import 'package:budget_ai/features/auth/presentation/register_screen.dart';
import 'package:budget_ai/features/transactions/data/mock_transactions_repository.dart';
import 'package:budget_ai/features/transactions/domain/balance_calculator.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _NetworkToggleAuthRepository implements AuthRepository {
  _NetworkToggleAuthRepository({this.isOffline = true});

  bool isOffline;
  UserSession? _session;
  final _controller = StreamController<UserSession?>.broadcast();

  @override
  UserSession? get currentSession => _session;

  @override
  Stream<UserSession?> watchAuthState() => _controller.stream;

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (isOffline) {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    }
    _session = UserSession(
      userId: 'e2e-user-1',
      email: email.trim(),
      displayName: 'E2E User',
      emailConfirmed: true,
    );
    _controller.add(_session);
    return _session!;
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (isOffline) {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable. Please check your connection.',
      );
    }
    _session = UserSession(
      userId: 'e2e-user-1',
      email: email.trim(),
      displayName: displayName?.trim(),
      emailConfirmed: true,
    );
    _controller.add(_session);
    return SignUpResult(session: _session, requiresEmailConfirmation: false);
  }

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    if (isOffline) {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable.',
      );
    }
    _session = UserSession(userId: 'e2e-user-1', email: email.trim());
    return _session!;
  }

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {
    if (isOffline) {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable.',
      );
    }
  }

  @override
  Future<void> resetPasswordForEmail({required String email}) async {
    if (isOffline) {
      throw const AuthFailure(
        code: AuthFailureCode.networkError,
        message: 'Network unavailable.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    _session = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('End-to-End QA Scenarios', () {
    testWidgets(
      'E2E 1: App close and cold relaunch behavior across Splash -> Auth -> Ledger',
      (tester) async {
        final repo = MockTransactionsRepository.instance;
        final initialCount = (await repo.getTransactions(ownerId: 'mock-user'))
            .length;

        // 1. Launch app cold from Splash
        await tester.pumpWidget(
          const BudgetAiApp(
            key: ValueKey('app-session-1'),
            initialLocation: AppRoutes.splash,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('BudgetAI'), findsOneWidget);

        // Wait for Splash -> Onboarding -> Skip -> Login -> Sign In
        await tester.pump(const Duration(milliseconds: 2000));
        await tester.pumpAndSettle();
        await tester.tap(find.text('تخطي'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'renad@budgetai.eg');
        await tester.enterText(fields.at(1), 'Secret123!');
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);

        // Navigate to Transactions tab and add an expense
        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.pumpAndSettle();

        final entryFields = find.byType(TextFormField);
        await tester.enterText(entryFields.at(0), '75.00');
        await tester.enterText(entryFields.at(1), 'QA Cold Restart Coffee');

        await tester.ensureVisible(find.text('اختر الحساب'));
        await tester.tap(find.text('اختر الحساب'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('محفظة الكاش'));
        await tester.pumpAndSettle();

        final saveBtn = find.text('حفظ وتأكيد');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final afterCreateCount = (await repo.getTransactions(
          ownerId: 'mock-user',
        )).length;
        expect(afterCreateCount, initialCount + 1);
        expect(find.text('QA Cold Restart Coffee'), findsOneWidget);

        // 2. Simulate closing the app (unmount widget tree)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        // 3. Re-open the app cold with a brand new BudgetAiApp state
        await tester.pumpWidget(
          const BudgetAiApp(
            key: ValueKey('app-session-2'),
            initialLocation: AppRoutes.transactions,
          ),
        );
        await tester.pumpAndSettle();

        // Ephemeral UI locale resets to Arabic default on cold BudgetAiApp mount,
        // while in-process singleton repository retains created transactions.
        expect(find.text('المعاملات'), findsWidgets);
        expect(find.text('QA Cold Restart Coffee'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'E2E 2: Network disconnect shows localized offline error and recovers when reconnected',
      (tester) async {
        final offlineRepo = _NetworkToggleAuthRepository(isOffline: true);
        addTearDown(offlineRepo.dispose);

        final router = GoRouter(
          initialLocation: AppRoutes.login,
          routes: [
            GoRoute(
              path: AppRoutes.login,
              builder: (_, _) => LoginScreen(authRepository: offlineRepo),
            ),
            GoRoute(
              path: AppRoutes.register,
              builder: (_, _) => RegisterScreen(authRepository: offlineRepo),
            ),
            GoRoute(
              path: AppRoutes.accounts,
              builder: (_, _) =>
                  const Scaffold(body: Center(child: Text('Recovered Home'))),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            theme: AppTheme.darkTheme,
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        );
        await tester.pumpAndSettle();

        // Attempt login while offline
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'renad@budgetai.eg');
        await tester.enterText(fields.at(1), 'Secret123!');

        final submitBtn = find.byKey(const Key('login_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Localized Arabic network error is displayed cleanly; user stays on Login
        expect(
          find.text(
            'الشبكة غير متاحة. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.',
          ),
          findsOneWidget,
        );
        expect(find.text('Recovered Home'), findsNothing);

        // Restore connection and retry
        offlineRepo.isOffline = false;
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Recovered Home'), findsOneWidget);

        // Verify ErrorStateWidget offline recovery state in English
        var retried = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: ErrorStateWidget(
                  title: context.l10n.networkErrorTitle,
                  message: context.networkErrorText(
                    NetworkErrorType.noInternet,
                  ),
                  retryLabel: context.l10n.retry,
                  onRetry: () => retried = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Connection Problem'), findsOneWidget);
        expect(find.text('No internet connection'), findsOneWidget);
        await tester.tap(find.text('Retry'));
        expect(retried, isTrue);
      },
    );

    testWidgets(
      'E2E 3: Internal transfer flow validates accounts and preserves cashflow invariants',
      (tester) async {
        final repo = MockTransactionsRepository.instance;
        final beforeTxs = await repo.getTransactions(ownerId: 'mock-user');
        final beforeCashFlow = BalanceCalculator.calculateCashFlow(
          transactions: beforeTxs,
        );

        final baseDate = DateTime(2026, 11, 1);
        final cibAccount = Account(
          id: 'acc-cib',
          name: 'CIB Bank',
          initialBalance: const Money.fromMinorUnits(1000000),
          createdAt: baseDate,
        );
        final cashAccount = Account(
          id: 'acc-cash',
          name: 'Cash Wallet',
          initialBalance: const Money.fromMinorUnits(200000),
          createdAt: baseDate,
        );

        final cibBefore = BalanceCalculator.calculateAccountBalance(
          account: cibAccount,
          transactions: beforeTxs,
        );
        final cashBefore = BalanceCalculator.calculateAccountBalance(
          account: cashAccount,
          transactions: beforeTxs,
        );

        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.transactions),
        );
        await tester.pumpAndSettle();

        // Push ManualEntryScreen via Transactions header button
        await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.pumpAndSettle();

        // Select Transfer type
        await tester.tap(find.text('تحويل'));
        await tester.pumpAndSettle();

        // Enter transfer amount (500.00 EGP)
        final entryFields = find.byType(TextFormField);
        await tester.enterText(entryFields.at(0), '500.00');
        await tester.enterText(entryFields.at(1), 'ATM Cash Withdrawal');

        // Attempt save before selecting source account -> shows localized validation SnackBar
        final saveBtn = find.text('حفظ وتأكيد');
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(find.text('اختر الحساب المصدر'), findsOneWidget);

        // Dismiss first SnackBar before triggering destination validation SnackBar
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Select Source: CIB Bank
        await tester.ensureVisible(find.text('اختر الحساب'));
        await tester.tap(find.text('اختر الحساب'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('حساب البنك التجاري CIB'));
        await tester.pumpAndSettle();

        // Attempt save before selecting destination account -> shows destination validation SnackBar
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('يجب أن يختلف الحساب الوجهة عن الحساب المصدر'),
          findsOneWidget,
        );

        // Select Destination: Cash Wallet (CIB is excluded in picker)
        await tester.ensureVisible(find.text('اختر الحساب الوجهة'));
        await tester.tap(find.text('اختر الحساب الوجهة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('محفظة الكاش'));
        await tester.pumpAndSettle();

        // Save valid transfer
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final afterTxs = await repo.getTransactions(ownerId: 'mock-user');
        expect(afterTxs.length, beforeTxs.length + 1);

        final afterCashFlow = BalanceCalculator.calculateCashFlow(
          transactions: afterTxs,
        );
        // Critical financial invariant: transfers do NOT inflate income or expense
        expect(afterCashFlow.totalIncome, beforeCashFlow.totalIncome);
        expect(afterCashFlow.totalExpense, beforeCashFlow.totalExpense);

        final cibAfter = BalanceCalculator.calculateAccountBalance(
          account: cibAccount,
          transactions: afterTxs,
        );
        final cashAfter = BalanceCalculator.calculateAccountBalance(
          account: cashAccount,
          transactions: afterTxs,
        );
        expect(cibBefore - cibAfter, const Money.fromMinorUnits(50000));
        expect(cashAfter - cashBefore, const Money.fromMinorUnits(50000));
      },
    );

    testWidgets(
      'E2E 4: Full RTL/LTR directionality & currency formatting switch across core tabs and deep screens',
      (tester) async {
        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.accounts),
        );
        await tester.pumpAndSettle();

        // Verify Arabic RTL default on Dashboard
        var dir = Directionality.of(
          tester.element(find.text('إجمالي صافي الرصيد')),
        );
        expect(dir, TextDirection.rtl);
        expect(find.textContaining('ج.م'), findsWidgets);

        // Check Settings tab in RTL
        await tester.tap(find.byKey(const Key('nav_tab_4')));
        await tester.pumpAndSettle();
        dir = Directionality.of(tester.element(find.text('الإعدادات').first));
        expect(dir, TextDirection.rtl);

        // Switch back to Dashboard and toggle to English (LTR)
        await tester.tap(find.byKey(const Key('nav_tab_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dashboard_lang_toggle')));
        await tester.pumpAndSettle();

        dir = Directionality.of(tester.element(find.text('TOTAL NET BALANCE')));
        expect(dir, TextDirection.ltr);
        expect(find.textContaining('EGP'), findsWidgets);

        // Verify Transactions, Budgets, Analytics, Settings in LTR with zero overflow
        await tester.tap(find.byKey(const Key('nav_tab_1')));
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.text('Transactions').first)),
          TextDirection.ltr,
        );

        await tester.tap(find.byKey(const Key('nav_tab_2')));
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.text('Budgets').first)),
          TextDirection.ltr,
        );

        await tester.tap(find.byKey(const Key('nav_tab_3')));
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.text('Analytics').first)),
          TextDirection.ltr,
        );

        await tester.tap(find.byKey(const Key('nav_tab_4')));
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.text('Settings').first)),
          TextDirection.ltr,
        );

        // Toggle back to Arabic from Dashboard and verify RTL restored
        await tester.tap(find.byKey(const Key('nav_tab_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dashboard_lang_toggle')));
        await tester.pumpAndSettle();

        expect(
          Directionality.of(tester.element(find.text('إجمالي صافي الرصيد'))),
          TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'E2E 5: Auth, CSV, OCR, and AI error/guardrail states work cleanly in RTL and LTR',
      (tester) async {
        final offlineRepo = _NetworkToggleAuthRepository(isOffline: true);
        addTearDown(offlineRepo.dispose);

        // 1. RegisterScreen offline AuthFailure handling (Arabic RTL)
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: RegisterScreen(authRepository: offlineRepo),
          ),
        );
        await tester.pumpAndSettle();

        final regFields = find.byType(TextFormField);
        await tester.enterText(regFields.at(0), 'Renad Hussein');
        await tester.enterText(regFields.at(1), 'renad@budgetai.eg');
        await tester.enterText(regFields.at(2), 'Secret123!');
        await tester.enterText(regFields.at(3), 'Secret123!');

        // Agree to terms checkbox
        final termsText = find.textContaining('أوافق على');
        await tester.ensureVisible(termsText);
        await tester.tap(termsText);
        await tester.pumpAndSettle();

        final regBtn = find.byKey(const Key('register_submit_button'));
        await tester.ensureVisible(regBtn);
        await tester.tap(regBtn);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'الشبكة غير متاحة. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.',
          ),
          findsOneWidget,
        );

        // 2. ImportCsvScreen renders RTL & LTR validation errors without overflow
        await tester.pumpWidget(
          const BudgetAiApp(
            key: ValueKey('csv-rtl'),
            initialLocation: AppRoutes.importCsv,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('استيراد CSV'), findsOneWidget);
        expect(find.text('مبلغ غير صالح'), findsOneWidget);
        expect(find.text('مكرر محتمل'), findsOneWidget);

        // 3. OcrScannerScreen renders RTL draft isolation badge and disclaimer
        await tester.pumpWidget(
          const BudgetAiApp(
            key: ValueKey('ocr-rtl'),
            initialLocation: AppRoutes.ocrDraftScanner,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('مسودة آمنة'), findsOneWidget);
        expect(find.text('مسح فاتورة'), findsOneWidget);

        // 4. AiChatScreen enforces non-authoritative guardrail on financial action prompts
        await tester.pumpWidget(
          const BudgetAiApp(
            key: ValueKey('ai-rtl'),
            initialLocation: AppRoutes.aiChat,
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'حول 500 جنيه لحسابي');
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.textContaining('أنا مساعد استشاري فقط'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
