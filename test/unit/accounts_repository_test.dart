import 'dart:convert';

import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/accounts/data/accounts_repository.dart';
import 'package:budget_ai/features/accounts/data/accounts_storage.dart';
import 'package:budget_ai/features/accounts/domain/account.dart';
import 'package:budget_ai/features/accounts/presentation/accounts_controller.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingWriteStorage implements AccountsStorage {
  _FailingWriteStorage(this.payload);

  String? payload;
  bool failWrites = false;

  @override
  Future<String?> readAccounts() async => payload;

  @override
  Future<void> writeAccounts(String nextPayload) async {
    if (failWrites) throw StateError('write failed');
    payload = nextPayload;
  }
}

void main() {
  group('AccountsRepository', () {
    test('seeds defaults on first launch and persists them', () async {
      final storage = InMemoryAccountsStorage();
      final repo = AccountsRepository(storage: storage);
      addTearDown(repo.dispose);

      await repo.load();

      expect(repo.getAccounts().map((account) => account.name), [
        'CIB Bank',
        'Cash',
        'Vodafone Cash',
        'InstaPay',
      ]);
      expect(repo.getArchivedAccounts(), hasLength(1));
      expect(storage.payload, isNotNull);

      final decoded = jsonDecode(storage.payload!) as Map<String, dynamic>;
      expect(decoded['version'], 1);
      expect(decoded['accounts'], hasLength(5));
    });

    test('reloads CRUD and archive changes from saved data', () async {
      final storage = InMemoryAccountsStorage();
      var nextId = 0;
      final repo = AccountsRepository(
        storage: storage,
        idGenerator: () => 'acc-test-${++nextId}',
        clock: () => DateTime(2026, 12, 18, 12),
      );
      addTearDown(repo.dispose);
      await repo.load();

      final created = await repo.addAccount(
        name: '  QNB Alahli  ',
        type: AccountType.bank,
        initialBalance: const Money.fromMinorUnits(150050),
        subtitle: '  ••9001  ',
      );
      expect(created.id, 'acc-test-1');
      expect(created.name, 'QNB Alahli');
      expect(created.subtitle, '••9001');

      final updated = await repo.updateAccount(
        created.copyWith(
          name: 'QNB Savings',
          initialBalance: const Money.fromMinorUnits(250000),
          subtitle: null,
          subtitleAr: null,
        ),
      );
      expect(updated.name, 'QNB Savings');
      expect(updated.subtitle, isNull);

      await repo.archiveAccount(created.id);
      expect(repo.getById(created.id)?.isArchived, isTrue);
      expect(
        repo.getAccounts().any((account) => account.id == created.id),
        isFalse,
      );

      await repo.unarchiveAccount(created.id);
      expect(repo.getById(created.id)?.isArchived, isFalse);

      final reloaded = AccountsRepository(storage: storage);
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.getById(created.id)?.name, 'QNB Savings');
      expect(reloaded.getById(created.id)?.initialBalance.minorUnits, 250000);

      await reloaded.deleteAccount(created.id);
      final afterDelete = AccountsRepository(storage: storage);
      addTearDown(afterDelete.dispose);
      await afterDelete.load();
      expect(afterDelete.getById(created.id), isNull);
    });

    test('does not reseed after every account is deleted', () async {
      final storage = InMemoryAccountsStorage();
      final repo = AccountsRepository(storage: storage);
      addTearDown(repo.dispose);
      await repo.load();

      for (final account in repo.getAccounts(includeArchived: true)) {
        await repo.deleteAccount(account.id);
      }
      expect(repo.getAccounts(includeArchived: true), isEmpty);

      final reloaded = AccountsRepository(storage: storage);
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.getAccounts(includeArchived: true), isEmpty);
    });

    test('rejects invalid accounts and unknown ids', () async {
      final repo = AccountsRepository(storage: InMemoryAccountsStorage());
      addTearDown(repo.dispose);
      await repo.load();

      await expectLater(
        repo.addAccount(
          name: '   ',
          type: AccountType.cash,
          initialBalance: const Money.fromMinorUnits(100),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repo.addAccount(
          name: 'Wallet',
          type: AccountType.cash,
          initialBalance: const Money.fromMinorUnits(-50),
        ),
        throwsArgumentError,
      );
      await expectLater(repo.archiveAccount('missing'), throwsArgumentError);
      await expectLater(repo.deleteAccount('missing'), throwsArgumentError);
    });

    test('reports corrupt saved data without overwriting it', () async {
      final storage = InMemoryAccountsStorage('not-json');
      final repo = AccountsRepository(storage: storage);
      addTearDown(repo.dispose);

      await expectLater(repo.load(), throwsFormatException);
      expect(repo.isLoaded, isFalse);
      expect(storage.payload, 'not-json');
    });

    test('keeps in-memory state unchanged when persistence fails', () async {
      final storage = _FailingWriteStorage(null);
      final repo = AccountsRepository(storage: storage);
      addTearDown(repo.dispose);
      await repo.load();
      final before = repo.getAccounts(includeArchived: true).length;

      storage.failWrites = true;
      await expectLater(
        repo.addAccount(
          name: 'Banque Misr',
          type: AccountType.bank,
          initialBalance: const Money.fromMinorUnits(100000),
        ),
        throwsStateError,
      );

      expect(repo.getAccounts(includeArchived: true), hasLength(before));
    });

    test('computes live total and per-account balances', () async {
      final repo = AccountsRepository(storage: InMemoryAccountsStorage());
      addTearDown(repo.dispose);
      await repo.load();
      final transactions = [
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
      expect(repo.balanceForAccount(cib, transactions).minorUnits, 1525000);
      expect(repo.balanceForAccount(cash, transactions).minorUnits, 165000);
      expect(repo.totalBalance(transactions).minorUnits, 2535040);
    });
  });

  group('AccountsController', () {
    test('exposes loading, saved accounts, and save errors', () async {
      final storage = _FailingWriteStorage(null);
      final controller = AccountsController(
        AccountsRepository(storage: storage),
      );
      addTearDown(controller.dispose);

      expect(await controller.load(), isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.accounts, hasLength(4));
      expect(controller.archivedAccounts, hasLength(1));

      storage.failWrites = true;
      final created = await controller.addAccount(
        name: 'Banque Misr',
        type: AccountType.bank,
        initialBalance: const Money.fromMinorUnits(320050),
      );

      expect(created, isNull);
      expect(controller.isSaving, isFalse);
      expect(controller.hasError, isTrue);
      expect(controller.accounts, hasLength(4));
    });

    test('notifies listeners for archive and delete actions', () async {
      final controller = AccountsController(
        AccountsRepository(storage: InMemoryAccountsStorage()),
      );
      addTearDown(controller.dispose);
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      final archived = await controller.archiveAccount('acc-cash');
      expect(archived?.isArchived, isTrue);
      expect(controller.accounts, hasLength(3));
      expect(controller.archivedAccounts, hasLength(2));

      expect(await controller.deleteAccount('acc-cash'), isTrue);
      expect(controller.accountById('acc-cash'), isNull);
      expect(notifications, greaterThanOrEqualTo(4));
    });
  });
}
