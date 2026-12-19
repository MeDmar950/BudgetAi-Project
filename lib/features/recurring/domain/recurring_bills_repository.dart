import 'package:budget_ai/features/transactions/domain/transaction.dart';

import 'recurring_bill.dart';

/// Result returned when marking a recurring bill as paid for a cycle.
final class MarkBillPaidResult {
  final RecurringBill bill;
  final Transaction? transaction;
  final bool alreadyPaid;
  final String cycleKey;

  const MarkBillPaidResult({
    required this.bill,
    required this.transaction,
    required this.alreadyPaid,
    required this.cycleKey,
  });
}

/// Persistence contract for recurring bills and idempotent cycle payments.
///
/// Implementations must guarantee:
/// 1. Owner isolation (`ownerId`).
/// 2. Amounts are strictly positive.
/// 3. `markAsPaid` records a real expense [Transaction] **at most once per cycle**
///    with zero duplicate charges.
abstract interface class RecurringBillsRepository {
  /// Watches recurring bills belonging to [ownerId].
  Stream<List<RecurringBill>> watchBills({required String ownerId});

  /// Fetches all recurring bills belonging to [ownerId].
  Future<List<RecurringBill>> getBills({required String ownerId});

  /// Fetches a single recurring bill by [id] scoped to [ownerId].
  Future<RecurringBill?> getBillById({
    required String id,
    required String ownerId,
  });

  /// Inserts a new recurring bill.
  Future<RecurringBill> addBill(RecurringBill bill);

  /// Updates an existing recurring bill.
  Future<RecurringBill> updateBill(RecurringBill bill);

  /// Deletes a recurring bill by [id] scoped to [ownerId].
  Future<void> deleteBill({
    required String id,
    required String ownerId,
  });

  /// Marks a recurring bill as paid for the billing cycle of [paidAt].
  ///
  /// Returns `MarkBillPaidResult(alreadyPaid: true, transaction: null)` if the
  /// bill has already been paid for that cycle, preventing duplicate expenses.
  Future<MarkBillPaidResult> markAsPaid({
    required String billId,
    required String ownerId,
    required String accountId,
    DateTime? paidAt,
  });
}
