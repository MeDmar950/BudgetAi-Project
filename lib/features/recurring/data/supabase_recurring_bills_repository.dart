import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../domain/recurring_bill.dart';
import '../domain/recurring_bills_repository.dart';

/// Maps between Supabase `public.recurring_bills` rows and [RecurringBill].
abstract final class RecurringBillMapper {
  static RecurringBill fromRow(Map<String, dynamic> row) {
    final amountMinor = row['amount_minor'] is int
        ? row['amount_minor'] as int
        : int.parse(row['amount_minor'].toString());
    final day = row['day_of_month'] is int
        ? row['day_of_month'] as int
        : int.parse(row['day_of_month'].toString());
    final rawNextDue = row['next_due_date']?.toString();

    return RecurringBill(
      id: row['id'].toString(),
      name: row['name']?.toString() ?? '',
      amount: Money.fromMinorUnits(amountMinor, Currency.egp),
      category: row['category']?.toString() ?? '',
      frequency: frequencyFromString(row['frequency']?.toString()),
      dayOfMonth: day,
      isActive: row['is_active'] != false,
      nextDueDate: rawNextDue != null ? DateTime.tryParse(rawNextDue) : null,
    );
  }

  static BillFrequency frequencyFromString(String? value) => switch (value) {
    'quarterly' => BillFrequency.quarterly,
    'yearly' => BillFrequency.yearly,
    _ => BillFrequency.monthly,
  };

  static String frequencyToString(BillFrequency frequency) =>
      switch (frequency) {
        BillFrequency.monthly => 'monthly',
        BillFrequency.quarterly => 'quarterly',
        BillFrequency.yearly => 'yearly',
      };

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Supabase-backed implementation of [RecurringBillsRepository].
final class SupabaseRecurringBillsRepository
    implements RecurringBillsRepository {
  SupabaseRecurringBillsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<RecurringBill>> getRecurringBills({
    required String ownerId,
    bool activeOnly = false,
  }) async {
    var query = _client
        .from('recurring_bills')
        .select()
        .eq('owner_id', ownerId);
    if (activeOnly) {
      query = query.eq('is_active', true);
    }
    final rows = await query.order('next_due_date');
    return (rows as List)
        .whereType<Map>()
        .map((r) => RecurringBillMapper.fromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<RecurringBill> createRecurringBill({
    required String ownerId,
    required RecurringBill bill,
    String? linkedAccountId,
  }) async {
    final row = await _client
        .from('recurring_bills')
        .insert({
          'owner_id': ownerId,
          'name': bill.name.trim(),
          'amount_minor': bill.amount.minorUnits,
          'currency_code': bill.amount.currency.code,
          'category': bill.category.trim(),
          'frequency': RecurringBillMapper.frequencyToString(bill.frequency),
          'day_of_month': bill.dayOfMonth,
          'is_active': bill.isActive,
          if (bill.nextDueDate != null)
            'next_due_date': RecurringBillMapper.formatIsoDate(
              bill.nextDueDate!,
            ),
          'linked_account_id': ?linkedAccountId,
        })
        .select()
        .single();
    return RecurringBillMapper.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<RecurringBill> updateRecurringBill({
    required String ownerId,
    required RecurringBill bill,
    String? linkedAccountId,
  }) async {
    final row = await _client
        .from('recurring_bills')
        .update({
          'name': bill.name.trim(),
          'amount_minor': bill.amount.minorUnits,
          'currency_code': bill.amount.currency.code,
          'category': bill.category.trim(),
          'frequency': RecurringBillMapper.frequencyToString(bill.frequency),
          'day_of_month': bill.dayOfMonth,
          'is_active': bill.isActive,
          'next_due_date': bill.nextDueDate != null
              ? RecurringBillMapper.formatIsoDate(bill.nextDueDate!)
              : null,
          'linked_account_id': linkedAccountId,
        })
        .eq('id', bill.id)
        .eq('owner_id', ownerId)
        .select()
        .single();
    return RecurringBillMapper.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteRecurringBill({
    required String id,
    required String ownerId,
  }) async {
    await _client
        .from('recurring_bills')
        .delete()
        .eq('id', id)
        .eq('owner_id', ownerId);
  }

  @override
  Future<String> recordPayment({
    required String billId,
    required String accountId,
    required DateTime paidOn,
    required String clientRequestId,
  }) async {
    final result = await _client.rpc(
      'record_recurring_bill_payment',
      params: {
        'p_bill_id': billId,
        'p_account_id': accountId,
        'p_paid_on': RecurringBillMapper.formatIsoDate(paidOn),
        'p_client_request_id': clientRequestId,
      },
    );
    final map = Map<String, dynamic>.from(result as Map);
    return map['id'].toString();
  }
}
