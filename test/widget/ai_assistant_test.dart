import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/accounts/data/accounts_repository.dart';
import 'package:budget_ai/features/accounts/data/accounts_storage.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_controller.dart';
import 'package:budget_ai/features/ai_assistant/presentation/ai_chat_screen.dart';
import 'package:budget_ai/features/budgets/data/mock_budgets_repository.dart';
import 'package:budget_ai/features/budgets/presentation/budgets_controller.dart';
import 'package:budget_ai/features/transactions/data/mock_transactions_repository.dart';
import 'package:budget_ai/features/transactions/presentation/transactions_controller.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  testWidgets('AiChatScreen shows disclaimer and replies to user prompt', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const AiChatScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('المساعد استشاري فقط'), findsOneWidget);

    await tester.tap(find.text('ازاي أوفر أكتر؟'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.textContaining('50/30/20'), findsOneWidget);
  });

  testWidgets(
    'AiChatScreen enforces non-authoritative guardrail on transfers',
    (tester) async {
      await tester.pumpWidget(
        _wrap(const AiChatScreen(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Please transfer 500 EGP');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.textContaining('cannot execute transfers'), findsOneWidget);
    },
  );

  testWidgets(
    'AiChatScreen grounds live strip and replies with Provider controllers',
    (tester) async {
      final accountsCtrl = AccountsController(
        AccountsRepository(storage: InMemoryAccountsStorage()),
      );
      await accountsCtrl.load();

      final txCtrl = TransactionsController(
        repository: MockTransactionsRepository.instance,
        ownerId: 'mock-user',
      );
      await txCtrl.load();

      final budgetsCtrl = BudgetsController(
        localRepository: MockBudgetsRepository(),
      );
      await budgetsCtrl.createBudget(
        category: 'Coffee',
        limit: Money.fromMajor(100),
      );

      addTearDown(() {
        accountsCtrl.dispose();
        txCtrl.dispose();
        budgetsCtrl.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AccountsController>.value(
              value: accountsCtrl,
            ),
            ChangeNotifierProvider<TransactionsController>.value(value: txCtrl),
            ChangeNotifierProvider<BudgetsController>.value(value: budgetsCtrl),
          ],
          child: _wrap(const AiChatScreen(), locale: const Locale('en')),
        ),
      );
      await tester.pumpAndSettle();

      // Live ledger strip & badge appear with BalanceCalculator figures.
      expect(find.text('Live'), findsOneWidget);
      expect(find.textContaining('Live Ledger Context'), findsOneWidget);

      // Expand the live snapshot strip to verify account & alert chips render.
      await tester.tap(find.textContaining('Live Ledger Context'));
      await tester.pumpAndSettle();
      expect(find.textContaining('CIB Bank'), findsWidgets);
      expect(find.textContaining('Entertainment'), findsWidgets);

      // Ask for budget limits and confirm grounded response renders.
      await tester.tap(find.text('Budget limits'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('Live budget limits status'), findsOneWidget);

      // Guardrail must still hold when live data is connected.
      await tester.enterText(
        find.byType(TextField),
        'Transfer 200 EGP to Cash',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('cannot execute transfers'), findsOneWidget);
    },
  );
}
