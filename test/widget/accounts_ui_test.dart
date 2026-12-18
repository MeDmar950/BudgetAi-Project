import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/accounts/data/accounts_repository.dart';
import 'package:budget_ai/features/accounts/data/accounts_storage.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_controller.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_list_screen.dart';
import 'package:budget_ai/features/accounts/presentation/create_account_screen.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_screen.dart';
import 'package:budget_ai/features/transactions/data/mock_transactions_repository.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

Future<AccountsController> _loadedController() async {
  final controller = AccountsController(
    AccountsRepository(storage: InMemoryAccountsStorage()),
  );
  await controller.load();
  return controller;
}

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  AccountsController? controller,
}) {
  final app = MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
  if (controller == null) return app;
  return ChangeNotifierProvider<AccountsController>.value(
    value: controller,
    child: app,
  );
}

void main() {
  group('AccountsScreen & AccountFormSheet', () {
    testWidgets(
      'renders total balance, quick actions, ListView.builder accounts, and recent transactions',
      (tester) async {
        final accountsController = await _loadedController();
        addTearDown(accountsController.dispose);

        await tester.pumpWidget(
          _wrap(
            AccountsScreen(
              onToggleLanguage: () {},
              currentLocale: const Locale('ar'),
              accountsController: accountsController,
              transactionsRepository: MockTransactionsRepository.instance,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('إجمالي صافي الرصيد'), findsOneWidget);
        expect(
          find.byKey(const Key('quick_action_add_account')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_action_add_transaction')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('dashboard_accounts_list')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('account_card_acc-cib')), findsOneWidget);
        expect(find.byKey(const Key('account_card_acc-cash')), findsOneWidget);
        expect(
          find.byKey(const Key('account_card_acc-vodafone')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('account_card_acc-instapay')),
          findsOneWidget,
        );
        expect(find.text('بنك CIB'), findsOneWidget);
        expect(find.text('كاش'), findsWidgets);
        expect(find.text('فودافون كاش'), findsWidgets);
        expect(find.text('إنستاباي'), findsWidgets);
        expect(find.text('أحدث المعاملات'), findsOneWidget);
      },
    );

    testWidgets(
      'validates Add Account form, updates state, and shows SnackBar',
      (tester) async {
        final accountsController = await _loadedController();
        addTearDown(accountsController.dispose);

        await tester.pumpWidget(
          _wrap(
            AccountsScreen(
              onToggleLanguage: () {},
              currentLocale: const Locale('en'),
              accountsController: accountsController,
              transactionsRepository: MockTransactionsRepository.instance,
            ),
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();

        // Open Add Account BottomSheet via Quick Action
        await tester.tap(find.byKey(const Key('quick_action_add_account')));
        await tester.pumpAndSettle();

        // Submit empty form to trigger validation
        await tester.ensureVisible(
          find.byKey(const Key('account_form_submit_btn')),
        );
        await tester.tap(find.byKey(const Key('account_form_submit_btn')));
        await tester.pumpAndSettle();

        expect(find.text('This field is required'), findsWidgets);

        // Fill valid account details
        await tester.enterText(
          find.byKey(const Key('account_form_name_field')),
          'Banque Misr',
        );
        await tester.enterText(
          find.byKey(const Key('account_form_balance_field')),
          '3200.50',
        );
        await tester.ensureVisible(
          find.byKey(const Key('account_form_submit_btn')),
        );
        await tester.tap(find.byKey(const Key('account_form_submit_btn')));
        await tester.pumpAndSettle();

        // SnackBar & reactive ListView.builder update verified
        expect(
          find.text('Account "Banque Misr" added successfully'),
          findsOneWidget,
        );
        expect(find.text('Banque Misr'), findsOneWidget);
      },
    );

    testWidgets('edits and deletes an account via BottomSheet with SnackBar', (
      tester,
    ) async {
      final accountsController = await _loadedController();
      addTearDown(accountsController.dispose);

      await tester.pumpWidget(
        _wrap(
          AccountsScreen(
            onToggleLanguage: () {},
            currentLocale: const Locale('en'),
            accountsController: accountsController,
            transactionsRepository: MockTransactionsRepository.instance,
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Cash card to edit
      await tester.ensureVisible(
        find.byKey(const Key('account_card_acc-cash')),
      );
      await tester.tap(find.byKey(const Key('account_card_acc-cash')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('account_form_name_field')),
        'Home Cash Box',
      );
      await tester.ensureVisible(
        find.byKey(const Key('account_form_submit_btn')),
      );
      await tester.tap(find.byKey(const Key('account_form_submit_btn')));
      await tester.pumpAndSettle();

      expect(
        find.text('Account "Home Cash Box" updated successfully'),
        findsOneWidget,
      );
      expect(find.text('Home Cash Box'), findsOneWidget);

      // Re-open edited card and delete it
      await tester.ensureVisible(
        find.byKey(const Key('account_card_acc-cash')),
      );
      await tester.tap(find.byKey(const Key('account_card_acc-cash')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('account_form_delete_btn')),
      );
      await tester.tap(find.byKey(const Key('account_form_delete_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Account deleted successfully'), findsOneWidget);
      expect(find.text('Home Cash Box'), findsNothing);
    });
    testWidgets('accounts list and create screen use saved controller data', (
      tester,
    ) async {
      final accountsController = await _loadedController();
      addTearDown(accountsController.dispose);

      final router = GoRouter(
        initialLocation: '/accounts',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/accounts',
            builder: (context, state) => const AccountsListScreen(),
          ),
          GoRoute(
            path: '/create-account',
            builder: (context, state) => const CreateAccountScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AccountsController>.value(
          value: accountsController,
          child: MaterialApp.router(
            locale: const Locale('en'),
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('accounts_list_view')), findsOneWidget);
      expect(find.text('CIB Bank'), findsOneWidget);
      expect(find.text('4 active'), findsOneWidget);

      router.push('/create-account');
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, 'Banque Misr');
      await tester.enterText(fields.at(1), '1250.25');
      await tester.ensureVisible(find.text('Save Account'));
      await tester.tap(find.text('Save Account'));
      await tester.pumpAndSettle();

      expect(
        accountsController.accounts.any(
          (account) => account.name == 'Banque Misr',
        ),
        isTrue,
      );
    });
  });
}
