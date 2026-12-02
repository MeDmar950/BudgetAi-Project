import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/transactions/data/mock_transactions_repository.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repository = MockTransactionsRepository.instance;

  test('seed contains eight real transactions', () async {
    final transactions = await repository.getTransactions(ownerId: 'mock-user');
    expect(transactions, hasLength(8));
  });

  test('create update and delete are shared and emitted', () async {
    final original = Transaction(
      id: 'test-create',
      ownerId: 'mock-user',
      amount: const Money.fromMinorUnits(1234),
      type: TransactionType.expense,
      accountId: 'acc-cash',
      category: 'Groceries',
      dateTime: DateTime(2026, 12, 1),
    );
    await repository.createTransaction(original);
    expect(await repository.getById(original.id), original);

    final updated = original.copyWith(
      amount: const Money.fromMinorUnits(1500),
      description: 'Updated',
    );
    await repository.updateTransaction(updated);
    expect((await repository.getById(original.id))?.amount.minorUnits, 1500);

    await repository.deleteTransaction(id: original.id, ownerId: 'mock-user');
    expect(await repository.getById(original.id), isNull);
  });

  test('transfer must use distinct accounts', () {
    expect(
      () => Transaction(
        id: 'bad-transfer',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(100),
        type: TransactionType.transfer,
        accountId: 'acc-cash',
        destinationAccountId: 'acc-cash',
        category: 'Transfer',
        dateTime: DateTime(2026, 12, 1),
      ),
      throwsArgumentError,
    );
  });

  test('amount must be strictly positive', () {
    expect(
      () => Transaction(
        id: 'bad-amount',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(0),
        type: TransactionType.expense,
        accountId: 'acc-cash',
        category: 'Groceries',
        dateTime: DateTime(2026, 12, 1),
      ),
      throwsArgumentError,
    );
  });
}
