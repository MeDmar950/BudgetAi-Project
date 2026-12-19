import 'dart:async';

import 'package:budget_ai/features/transactions/domain/transaction.dart';

import '../domain/recurring_bill.dart';
import '../domain/recurring_bills_repository.dart';

/// Reactive in-memory implementation of [RecurringBillsRepository] mirroring
/// `public.recurring_bills` and `public.recurring_bill_payments`
/// with a strict unique `(owner_id, bill_id, cycle_key)` duplicate guard.
class InMemoryRecurringBillsRepository implements RecurringBillsRepository {
  InMemoryRecurringBillsRepository({
    List<RecurringBill> initialBills = const [],
    this.onTransactionRecorded,
  }) {
    for (final bill in initialBills) {
      _rows[bill.id] = bill.toMap();
      if (bill.lastPaidCycleKey != null) {
        _paidCycleGuards.add(
          _guardKey(bill.ownerId, bill.id, bill.lastPaidCycleKey!),
        );
      }
    }
  }

  /// Optional callback invoked exactly once when a real expense transaction is created.
  final void Function(Transaction transaction)? onTransactionRecorded;

  final Map<String, Map<String, dynamic>> _rows = {};
  final Set<String> _paidCycleGuards = {};
  final List<Map<String, dynamic>> _paymentLog = [];
  final StreamController<List<RecurringBill>> _controller =
      StreamController<List<RecurringBill>>.broadcast();

  /// Read-only snapshot of recorded cycle payments (`recurring_bill_payments`).
  List<Map<String, dynamic>> get paymentLog => List.unmodifiable(
    _paymentLog.map((row) => Map<String, dynamic>.unmodifiable(row)),
  );

  String _guardKey(String ownerId, String billId, String cycleKey) =>
      '$ownerId::$billId::$cycleKey';

  List<RecurringBill> _billsForOwner(String ownerId) {
    final items = _rows.values
        .where((row) => row['owner_id'] == ownerId)
        .map(RecurringBill.fromMap)
        .toList();
    return List.unmodifiable(items);
  }

  void _emit(String ownerId) {
    if (!_controller.isClosed) {
      _controller.add(_billsForOwner(ownerId));
    }
  }

  static String canonicalTransactionCategory(
    String billCategory, {
    String? billName,
  }) {
    switch (billCategory) {
      case 'Housing & Utilities':
        final lower = (billName ?? '').toLowerCase();
        if (lower.contains('rent') ||
            lower.contains('إيجار') ||
            lower.contains('ايجار')) {
          return 'Housing';
        }
        return 'Tech & Utilities';
      case 'Transportation':
        return 'Transport';
      case 'Food & Dining':
        return 'Dining & Drinks';
      default:
        return billCategory;
    }
  }

  @override
  Stream<List<RecurringBill>> watchBills({required String ownerId}) async* {
    yield _billsForOwner(ownerId);
    yield* _controller.stream.map(
      (list) => list.where((b) => b.ownerId == ownerId).toList(growable: false),
    );
  }

  @override
  Future<List<RecurringBill>> getBills({required String ownerId}) async {
    return _billsForOwner(ownerId);
  }

  @override
  Future<RecurringBill?> getBillById({
    required String id,
    required String ownerId,
  }) async {
    final row = _rows[id];
    if (row == null || row['owner_id'] != ownerId) return null;
    return RecurringBill.fromMap(row);
  }

  @override
  Future<RecurringBill> addBill(RecurringBill bill) async {
    if (!bill.amount.isPositive) {
      throw ArgumentError('Recurring bill amount must be strictly positive.');
    }
    final now = DateTime.now().toUtc();
    final created = bill.copyWith(
      createdAt: bill.createdAt ?? now,
      updatedAt: now,
      nextDueDate:
          bill.nextDueDate ??
          RecurringBill.computeUpcomingDueDate(
            dayOfMonth: bill.dayOfMonth,
            frequency: bill.frequency,
          ),
    );
    _rows[created.id] = created.toMap();
    if (created.lastPaidCycleKey != null) {
      _paidCycleGuards.add(
        _guardKey(created.ownerId, created.id, created.lastPaidCycleKey!),
      );
    }
    _emit(created.ownerId);
    return created;
  }

  @override
  Future<RecurringBill> updateBill(RecurringBill bill) async {
    if (!bill.amount.isPositive) {
      throw ArgumentError('Recurring bill amount must be strictly positive.');
    }
    final existingRow = _rows[bill.id];
    if (existingRow == null || existingRow['owner_id'] != bill.ownerId) {
      throw StateError(
        'Recurring bill ${bill.id} not found for owner ${bill.ownerId}',
      );
    }
    final existing = RecurringBill.fromMap(existingRow);
    // Preserve payment history so editing name/amount cannot reset duplicate guard.
    final updated = bill.copyWith(
      lastPaidCycleKey: bill.lastPaidCycleKey ?? existing.lastPaidCycleKey,
      lastPaidAt: bill.lastPaidAt ?? existing.lastPaidAt,
      lastPaymentTransactionId:
          bill.lastPaymentTransactionId ?? existing.lastPaymentTransactionId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _rows[updated.id] = updated.toMap();
    _emit(updated.ownerId);
    return updated;
  }

  @override
  Future<void> deleteBill({
    required String id,
    required String ownerId,
  }) async {
    final existingRow = _rows[id];
    if (existingRow != null && existingRow['owner_id'] == ownerId) {
      _rows.remove(id);
      _emit(ownerId);
    }
  }

  @override
  Future<MarkBillPaidResult> markAsPaid({
    required String billId,
    required String ownerId,
    required String accountId,
    DateTime? paidAt,
  }) async {
    final existingRow = _rows[billId];
    if (existingRow == null || existingRow['owner_id'] != ownerId) {
      throw StateError(
        'Recurring bill $billId not found for owner $ownerId',
      );
    }

    final current = RecurringBill.fromMap(existingRow);
    final paymentTime = paidAt ?? DateTime.now();
    final cycleKey = current.cycleKeyFor(paymentTime);
    final guardKey = _guardKey(ownerId, billId, cycleKey);

    // CRITICAL INVARIANT: Prevent duplicate charge in the same billing cycle.
    if (_paidCycleGuards.contains(guardKey) ||
        current.lastPaidCycleKey == cycleKey) {
      return MarkBillPaidResult(
        bill: current,
        transaction: null,
        alreadyPaid: true,
        cycleKey: cycleKey,
      );
    }

    final txId = 'rec_pay_${billId}_$cycleKey';
    final expenseTx = Transaction(
      id: txId,
      ownerId: ownerId,
      amount: current.amount,
      type: TransactionType.expense,
      accountId: accountId,
      category: canonicalTransactionCategory(
        current.category,
        billName: current.name,
      ),
      merchant: current.name,
      description: 'Recurring bill payment ($cycleKey)',
      dateTime: paymentTime,
      isDraft: false,
      isRecurring: true,
    );

    final updatedBill = current.copyWith(
      accountId: accountId,
      lastPaidCycleKey: cycleKey,
      lastPaidAt: paymentTime,
      lastPaymentTransactionId: txId,
      nextDueDate: current.computeNextCycleDueDate(paymentTime),
      updatedAt: DateTime.now().toUtc(),
    );

    _paidCycleGuards.add(guardKey);
    _paymentLog.add({
      'owner_id': ownerId,
      'bill_id': billId,
      'cycle_key': cycleKey,
      'transaction_id': txId,
      'amount_minor': current.amount.minorUnits,
      'paid_at': paymentTime.toUtc().toIso8601String(),
    });
    _rows[billId] = updatedBill.toMap();
    onTransactionRecorded?.call(expenseTx);
    _emit(ownerId);

    return MarkBillPaidResult(
      bill: updatedBill,
      transaction: expenseTx,
      alreadyPaid: false,
      cycleKey: cycleKey,
    );
  }

  void dispose() {
    _controller.close();
  }
}
