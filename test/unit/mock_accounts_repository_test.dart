import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/accounts/data/mock_accounts_repository.dart';
import 'package:budget_ai/features/accounts/domain/account.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MockAccountsRepository', () {
    test('seeds CIB Bank, Cash, Vodafone Cash, and InstaPay', () {
      final repo = MockAccountsRepository.seeded();
      final accounts = repo.getAccounts();

      expect(accounts, hasLength(4));
      expect(accounts.map((a) => a.name), [
        'CIB Bank',
        'Cash',
        'Vodafone Cash',
        'InstaPay',
      ]);
      expect(accounts.map((a) => a.localizedName(true)), [
        'بنك CIB',
        'كاش',
        'فودافون كاش',
        'إنستاباي',
      ]);
    });

    test(
      'adds, updates, archives, and deletes accounts with notifications',
      () {
        final repo = MockAccountsRepository.seeded();
        var notifyCount = 0;
        repo.addListener(() => notifyCount++);

        final created = repo.addAccount(
          name: 'QNB Alahli',
          type: AccountType.bank,
          initialBalance: const Money.fromMinorUnits(150050),
          subtitle: '••9001',
        );
        expect(repo.getAccounts(), hasLength(5));
        expect(repo.getById(created.id)?.initialBalance.minorUnits, 150050);
        expect(notifyCount, 1);

        final updated = repo.updateAccount(
          created.copyWith(
            name: 'QNB Savings',
            initialBalance: const Money.fromMinorUnits(250000),
          ),
        );
        expect(repo.getById(updated.id)?.name, 'QNB Savings');
        expect(repo.getById(updated.id)?.initialBalance.minorUnits, 250000);
        expect(notifyCount, 2);

        repo.toggleArchive(created.id);
        expect(repo.getAccounts(), hasLength(4));
        expect(repo.getArchivedAccounts(), hasLength(2));
        expect(notifyCount, 3);

        repo.deleteAccount(created.id);
        expect(repo.getById(created.id), isNull);
        expect(notifyCount, 4);
      },
    );

    test('rejects empty name and negative initial balance', () {
      final repo = MockAccountsRepository.seeded();

      expect(
        () => repo.addAccount(
          name: '   ',
          type: AccountType.cash,
          initialBalance: const Money.fromMinorUnits(100),
        ),
        throwsArgumentError,
      );

      expect(
        () => repo.addAccount(
          name: 'Wallet',
          type: AccountType.cash,
          initialBalance: const Money.fromMinorUnits(-50),
        ),
        throwsArgumentError,
      );
    });

    test('computes total and per-account balances deterministically', () {
      final repo = MockAccountsRepository.seeded();
      final txs = [
        Transaction(
          id: 'tx-inc',
          ownerId: 'mock-user',
          amount: const Money.fromMinorUnits(100000),
          type: TransactionType.income,
          accountId: 'acc-cib',
          category: 'Salary',
          dateTime: DateTime(2026, 12, 1),
        ),
        Transaction(
          id: 'tx-exp',
          ownerId: 'mock-user',
          amount: const Money.fromMinorUnits(50000),
          type: TransactionType.expense,
          accountId: 'acc-cash',
          category: 'Groceries',
          dateTime: DateTime(2026, 12, 1),
        ),
      ];

      final cib = repo.getById('acc-cib')!;
      final cash = repo.getById('acc-cash')!;

      expect(repo.balanceForAccount(cib, txs).minorUnits, 1525000);
      expect(repo.balanceForAccount(cash, txs).minorUnits, 165000);
      // Total seeded = 2,485,040 + 100,000 - 50,000 = 2,535,040
      expect(repo.totalBalance(txs).minorUnits, 2535040);
    });
  });
}
