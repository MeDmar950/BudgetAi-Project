import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/accounts/data/mock_accounts_repository.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_screen.dart';
import 'package:budget_ai/features/transactions/data/mock_transactions_repository.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  group('AccountsScreen & AccountFormSheet', () {
    testWidgets(
      'renders total balance, quick actions, ListView.builder accounts, and recent transactions',
      (tester) async {
        final accountsRepo = MockAccountsRepository.seeded();
        addTearDown(accountsRepo.dispose);

        await tester.pumpWidget(
          _wrap(
            AccountsScreen(
              onToggleLanguage: () {},
              currentLocale: const Locale('ar'),
              accountsRepository: accountsRepo,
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
        final accountsRepo = MockAccountsRepository.seeded();
        addTearDown(accountsRepo.dispose);

        await tester.pumpWidget(
          _wrap(
            AccountsScreen(
              onToggleLanguage: () {},
              currentLocale: const Locale('en'),
              accountsRepository: accountsRepo,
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
      final accountsRepo = MockAccountsRepository.seeded();
      addTearDown(accountsRepo.dispose);

      await tester.pumpWidget(
        _wrap(
          AccountsScreen(
            onToggleLanguage: () {},
            currentLocale: const Locale('en'),
            accountsRepository: accountsRepo,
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
  });
}
