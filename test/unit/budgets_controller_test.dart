import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/budgets/domain/bill_item.dart';
import 'package:budget_ai/features/budgets/domain/budget_model.dart';
import 'package:budget_ai/features/budgets/presentation/budgets_controller.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetsController (live spent, alerts, bills tracker)', () {
    test(
      'computes live spent from confirmed expense transactions only (excludes transfers and drafts)',
      () {
        final month = DateTime(2026, 12, 1);
        final controller = BudgetsController(initialMonth: month);

        controller.syncTransactions([
          Transaction(
            id: 't1',
            ownerId: 'u1',
            amount: const Money.fromMinorUnits(25000),
            type: TransactionType.expense,
            accountId: 'acc-1',
            category: 'Food & Groceries',
            description: 'Carrefour',
            dateTime: DateTime(2026, 12, 5),
          ),
          // Internal transfer -> MUST NOT count toward spent
          Transaction(
            id: 't2',
            ownerId: 'u1',
            amount: const Money.fromMinorUnits(40000),
            type: TransactionType.transfer,
            accountId: 'acc-1',
            destinationAccountId: 'acc-2',
            category: 'Food & Groceries',
            description: 'Wallet move',
            dateTime: DateTime(2026, 12, 6),
          ),
          // Unconfirmed OCR draft -> MUST NOT count toward spent
          Transaction(
            id: 't3',
            ownerId: 'u1',
            amount: const Money.fromMinorUnits(30000),
            type: TransactionType.expense,
            accountId: 'acc-1',
            category: 'Food & Groceries',
            description: 'OCR draft',
            dateTime: DateTime(2026, 12, 7),
            isDraft: true,
          ),
          // Income -> MUST NOT count toward spent
          Transaction(
            id: 't4',
            ownerId: 'u1',
            amount: const Money.fromMinorUnits(100000),
            type: TransactionType.income,
            accountId: 'acc-1',
            category: 'Food & Groceries',
            description: 'Refund',
            dateTime: DateTime(2026, 12, 8),
          ),
        ]);

        final spent = controller.calculateSpent(category: 'Food & Groceries');
        expect(spent.minorUnits, 25000);
        controller.dispose();
      },
    );

    test('triggers 80% / 100% threshold alerts and supports dismissing', () async {
      final controller = BudgetsController(initialMonth: DateTime(2026, 12, 1));
      await controller.createBudget(
        category: 'Coffee',
        limit: const Money.fromMinorUnits(10000),
      );
      controller.syncTransactions([
        Transaction(
          id: 'c1',
          ownerId: 'u1',
          amount: const Money.fromMinorUnits(8500),
          type: TransactionType.expense,
          accountId: 'acc-1',
          category: 'Coffee',
          description: 'Latte',
          dateTime: DateTime(2026, 12, 10),
        ),
      ]);

      final alerts = controller.activeAlerts;
      expect(
        alerts.any(
          (a) =>
              a.category == 'Coffee' && a.level == BudgetAlertLevel.warning80,
        ),
        isTrue,
      );

      final coffeeAlert = alerts.firstWhere((a) => a.category == 'Coffee');
      controller.dismissAlert(coffeeAlert);
      expect(
        controller.activeAlerts.any((a) => a.category == 'Coffee'),
        isFalse,
      );
      controller.dispose();
    });

    test('tracks bills, prevents duplicate monthly pay marks, and computes summary', () {
      final month = DateTime(2026, 12, 1);
      final controller = BudgetsController(initialMonth: month);

      final bill1 = BillItem(
        id: controller.newBillId(),
        title: 'WE Internet',
        amount: const Money.fromMinorUnits(25000),
        dueDay: 15,
        category: 'Bills & Utilities',
      );
      final bill2 = BillItem(
        id: controller.newBillId(),
        title: 'Rent',
        amount: const Money.fromMinorUnits(500000),
        dueDay: 1,
        category: 'Housing',
      );

      controller.saveBill(bill1);
      controller.saveBill(bill2);
      controller.markBillPaid(bill1.id);
      controller.markBillPaid(bill1.id); // idempotent for same month

      final summary = controller.billSummary;
      expect(summary.totalCount, 2);
      expect(summary.paidCount, 1);
      expect(summary.unpaidCount, 1);
      expect(summary.paidAmount.minorUnits, 25000);
      expect(summary.remainingAmount.minorUnits, 500000);

      controller.unmarkBillPaid(bill1.id);
      expect(controller.billSummary.paidCount, 0);
      controller.dispose();
    });
  });
}
