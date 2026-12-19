import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/state/budget_ai_controller.dart';
import 'package:budget_ai/features/ocr/domain/receipt_draft.dart';
import 'package:budget_ai/features/recurring/data/in_memory_recurring_bills_repository.dart';
import 'package:budget_ai/features/recurring/domain/recurring_bill.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryRecurringBillsRepository', () {
    late InMemoryRecurringBillsRepository repo;
    late List<Transaction> recorded;

    setUp(() {
      recorded = [];
      repo = InMemoryRecurringBillsRepository(
        onTransactionRecorded: recorded.add,
      );
    });

    tearDown(() {
      repo.dispose();
    });

    test('supports full CRUD (add, update, delete) with owner isolation', () async {
      final bill = RecurringBill(
        id: 'bill-1',
        ownerId: 'owner-1',
        name: 'إنترنت WE',
        amount: Money.fromMajor(250),
        category: 'Housing & Utilities',
        frequency: BillFrequency.monthly,
        dayOfMonth: 15,
      );

      final added = await repo.addBill(bill);
      expect(added.name, 'إنترنت WE');
      expect(await repo.getBills(ownerId: 'owner-1'), hasLength(1));
      expect(await repo.getBills(ownerId: 'owner-2'), isEmpty);

      final updated = await repo.updateBill(
        added.copyWith(name: 'إنترنت WE فايبر', amount: Money.fromMajor(350)),
      );
      expect(updated.name, 'إنترنت WE فايبر');
      expect(updated.amount, Money.fromMajor(350));

      await repo.deleteBill(id: bill.id, ownerId: 'owner-1');
      expect(await repo.getBills(ownerId: 'owner-1'), isEmpty);
    });

    test('markAsPaid records exactly ONE expense transaction per billing cycle', () async {
      final bill = await repo.addBill(
        RecurringBill(
          id: 'bill-rent',
          ownerId: 'owner-1',
          name: 'إيجار الشقة',
          amount: Money.fromMajor(5000),
          category: 'Housing & Utilities',
          frequency: BillFrequency.monthly,
          dayOfMonth: 1,
        ),
      );

      final decDate = DateTime(2026, 12, 5);
      final firstPay = await repo.markAsPaid(
        billId: bill.id,
        ownerId: 'owner-1',
        accountId: 'acc_checking',
        paidAt: decDate,
      );

      expect(firstPay.alreadyPaid, isFalse);
      expect(firstPay.cycleKey, '2026-12');
      expect(firstPay.transaction, isNotNull);
      expect(firstPay.transaction!.type, TransactionType.expense);
      expect(firstPay.transaction!.isDraft, isFalse);
      expect(firstPay.transaction!.isRecurring, isTrue);
      expect(firstPay.bill.lastPaidCycleKey, '2026-12');
      expect(firstPay.bill.nextDueDate, DateTime(2027, 1, 1));
      expect(recorded, hasLength(1));

      // Attempt duplicate payment in SAME cycle (2026-12)
      final dupPay = await repo.markAsPaid(
        billId: bill.id,
        ownerId: 'owner-1',
        accountId: 'acc_checking',
        paidAt: DateTime(2026, 12, 20),
      );

      expect(dupPay.alreadyPaid, isTrue);
      expect(dupPay.transaction, isNull);
      expect(recorded, hasLength(1)); // ZERO duplicate!
      expect(repo.paymentLog, hasLength(1));

      // Next cycle (2027-01) SHOULD succeed
      final nextCyclePay = await repo.markAsPaid(
        billId: bill.id,
        ownerId: 'owner-1',
        accountId: 'acc_checking',
        paidAt: DateTime(2027, 1, 2),
      );

      expect(nextCyclePay.alreadyPaid, isFalse);
      expect(nextCyclePay.cycleKey, '2027-01');
      expect(recorded, hasLength(2));
      expect(repo.paymentLog, hasLength(2));
    });

    test('updating bill metadata preserves payment history duplicate guard', () async {
      final bill = await repo.addBill(
        RecurringBill(
          id: 'bill-net',
          ownerId: 'owner-1',
          name: 'Netflix',
          amount: Money.fromMajor(250),
          category: 'Entertainment',
          frequency: BillFrequency.monthly,
          dayOfMonth: 10,
        ),
      );

      await repo.markAsPaid(
        billId: bill.id,
        ownerId: 'owner-1',
        accountId: 'acc_checking',
        paidAt: DateTime(2026, 12, 10),
      );

      await repo.updateBill(
        bill.copyWith(name: 'Netflix Premium', amount: Money.fromMajor(300)),
      );

      final retry = await repo.markAsPaid(
        billId: bill.id,
        ownerId: 'owner-1',
        accountId: 'acc_checking',
        paidAt: DateTime(2026, 12, 15),
      );

      expect(retry.alreadyPaid, isTrue);
      expect(recorded, hasLength(1));
    });

    test('generates accurate quarterly and yearly cycle keys', () {
      final quarterly = RecurringBill(
        id: 'q1',
        name: 'Insurance',
        amount: Money.fromMajor(800),
        category: 'Health & Medical',
        frequency: BillFrequency.quarterly,
        dayOfMonth: 1,
      );
      expect(quarterly.cycleKeyFor(DateTime(2026, 1, 1)), '2026-Q1');
      expect(quarterly.cycleKeyFor(DateTime(2026, 12, 1)), '2026-Q4');

      final yearly = RecurringBill(
        id: 'y1',
        name: 'Club',
        amount: Money.fromMajor(1500),
        category: 'Entertainment',
        frequency: BillFrequency.yearly,
        dayOfMonth: 1,
      );
      expect(yearly.cycleKeyFor(DateTime(2026, 6, 15)), '2026');
    });
  });

  group('BudgetAiController integration (OCR + Recurring invariants)', () {
    test('OCR draft stays isolated until confirmed, then updates balance once', () async {
      final controller = BudgetAiController(
        referenceNow: DateTime(2026, 12, 19),
      );
      addTearDown(controller.dispose);

      final checking = controller.activeAccounts.first;
      final balanceBefore = controller.accountBalance(checking);
      final txCountBefore = controller.transactions.length;

      final savedDraft = await controller.saveReceiptDraft(
        ReceiptDraft(
          id: 'ocr-ctrl-1',
          ownerId: controller.ownerId,
          rawOcrText: 'Carrefour\nTotal: 200.00',
          extractedAmount: Money.parse('200.00'),
          detectedMerchant: 'Carrefour',
          detectedDate: DateTime(2026, 12, 19),
          suggestedCategory: 'Groceries',
        ),
      );

      // Draft MUST NOT mutate balances or live transactions
      expect(savedDraft.isDraft, isTrue);
      expect(controller.pendingReceiptDrafts, hasLength(1));
      expect(controller.accountBalance(checking), balanceBefore);
      expect(controller.transactions.length, txCountBefore);

      // Confirm draft -> creates real Transaction and drops balance
      final tx = await controller.confirmReceiptDraft(
        draft: savedDraft,
        accountId: checking.id,
        confirmedCategory: 'Groceries',
        confirmedAmount: Money.parse('200.00'),
      );

      expect(tx.isDraft, isFalse);
      expect(controller.pendingReceiptDrafts, isEmpty);
      expect(controller.transactions.length, txCountBefore + 1);
      expect(
        controller.accountBalance(checking),
        balanceBefore - Money.parse('200.00'),
      );
    });

    test('markRecurringBillAsPaid debits balance exactly once per cycle', () async {
      final controller = BudgetAiController(
        referenceNow: DateTime(2026, 12, 19),
      );
      addTearDown(controller.dispose);

      final checking = controller.activeAccounts.first;
      final balanceBefore = controller.accountBalance(checking);
      final bill = controller.recurringBills.first;

      final first = await controller.markRecurringBillAsPaid(
        billId: bill.id,
        accountId: checking.id,
        paidAt: DateTime(2026, 12, 19),
      );
      expect(first.alreadyPaid, isFalse);
      expect(
        controller.accountBalance(checking),
        balanceBefore - bill.amount,
      );

      final duplicate = await controller.markRecurringBillAsPaid(
        billId: bill.id,
        accountId: checking.id,
        paidAt: DateTime(2026, 12, 25),
      );
      expect(duplicate.alreadyPaid, isTrue);
      expect(
        controller.accountBalance(checking),
        balanceBefore - bill.amount,
      );
    });
  });
}
