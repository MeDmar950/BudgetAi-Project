import 'recurring_bill.dart';

/// Contract for persisting recurring bills and recording idempotent payments.
abstract interface class RecurringBillsRepository {
  Future<List<RecurringBill>> getRecurringBills({
    required String ownerId,
    bool activeOnly = false,
  });

  Future<RecurringBill> createRecurringBill({
    required String ownerId,
    required RecurringBill bill,
    String? linkedAccountId,
  });

  Future<RecurringBill> updateRecurringBill({
    required String ownerId,
    required RecurringBill bill,
    String? linkedAccountId,
  });

  Future<void> deleteRecurringBill({
    required String id,
    required String ownerId,
  });

  /// Records a payment through `public.record_recurring_bill_payment`.
  /// Returns the created (or idempotently matched) transaction ID.
  Future<String> recordPayment({
    required String billId,
    required String accountId,
    required DateTime paidOn,
    required String clientRequestId,
  });
}
