import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';

/// How frequently a recurring bill repeats.
enum BillFrequency { monthly, quarterly, yearly }

/// A recurring bill or subscription persisted in `recurring_bills`.
final class RecurringBill {
  final String id;
  final String ownerId;
  final String name;
  final Money amount;
  final String category;
  final String? accountId;
  final BillFrequency frequency;
  final int dayOfMonth; // 1–28 to avoid end-of-month issues
  final bool isActive;
  final DateTime? nextDueDate;
  final String? lastPaidCycleKey;
  final DateTime? lastPaidAt;
  final String? lastPaymentTransactionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RecurringBill({
    required this.id,
    this.ownerId = 'demo-user-001',
    required this.name,
    required this.amount,
    required this.category,
    this.accountId,
    this.frequency = BillFrequency.monthly,
    required this.dayOfMonth,
    this.isActive = true,
    this.nextDueDate,
    this.lastPaidCycleKey,
    this.lastPaidAt,
    this.lastPaymentTransactionId,
    this.createdAt,
    this.updatedAt,
  });

  RecurringBill copyWith({
    String? id,
    String? ownerId,
    String? name,
    Money? amount,
    String? category,
    String? accountId,
    bool clearAccountId = false,
    BillFrequency? frequency,
    int? dayOfMonth,
    bool? isActive,
    DateTime? nextDueDate,
    String? lastPaidCycleKey,
    DateTime? lastPaidAt,
    String? lastPaymentTransactionId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      accountId: clearAccountId ? null : (accountId ?? this.accountId),
      frequency: frequency ?? this.frequency,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      isActive: isActive ?? this.isActive,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      lastPaidCycleKey: lastPaidCycleKey ?? this.lastPaidCycleKey,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
      lastPaymentTransactionId:
          lastPaymentTransactionId ?? this.lastPaymentTransactionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Deterministic billing cycle key for [referenceDate] to prevent duplicate charges.
  ///
  /// - monthly:   `YYYY-MM` (e.g. `2026-12`)
  /// - quarterly: `YYYY-Q#` (e.g. `2026-Q4`)
  /// - yearly:    `YYYY`    (e.g. `2026`)
  String cycleKeyFor(DateTime referenceDate) {
    final year = referenceDate.year;
    switch (frequency) {
      case BillFrequency.monthly:
        return '$year-${referenceDate.month.toString().padLeft(2, '0')}';
      case BillFrequency.quarterly:
        final quarter = ((referenceDate.month - 1) ~/ 3) + 1;
        return '$year-Q$quarter';
      case BillFrequency.yearly:
        return '$year';
    }
  }

  /// Returns `true` if this bill has already been marked paid for the cycle of [referenceDate].
  bool isPaidForCycle([DateTime? referenceDate]) {
    if (lastPaidCycleKey == null) return false;
    return lastPaidCycleKey == cycleKeyFor(referenceDate ?? DateTime.now());
  }

  /// Computes the next due date strictly after the current cycle of [referenceDate].
  /// Clamps day safely against short months and leap years.
  DateTime computeNextCycleDueDate([DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    switch (frequency) {
      case BillFrequency.monthly:
        return _safeDate(ref.year, ref.month + 1, dayOfMonth);
      case BillFrequency.quarterly:
        return _safeDate(ref.year, ref.month + 3, dayOfMonth);
      case BillFrequency.yearly:
        return _safeDate(ref.year + 1, ref.month, dayOfMonth);
    }
  }

  /// Computes the upcoming due date relative to [fromDate] (current cycle if not passed yet).
  static DateTime computeUpcomingDueDate({
    required int dayOfMonth,
    required BillFrequency frequency,
    DateTime? fromDate,
  }) {
    final now = fromDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final candidate = _safeDate(now.year, now.month, dayOfMonth);
    if (!candidate.isBefore(today)) {
      return candidate;
    }
    switch (frequency) {
      case BillFrequency.monthly:
        return _safeDate(now.year, now.month + 1, dayOfMonth);
      case BillFrequency.quarterly:
        return _safeDate(now.year, now.month + 3, dayOfMonth);
      case BillFrequency.yearly:
        return _safeDate(now.year + 1, now.month, dayOfMonth);
    }
  }

  static DateTime _safeDate(int year, int month, int desiredDay) {
    final normalizedMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(
      normalizedMonth.year,
      normalizedMonth.month + 1,
      0,
    ).day;
    final clampedDay = desiredDay.clamp(1, daysInMonth);
    return DateTime(normalizedMonth.year, normalizedMonth.month, clampedDay);
  }

  /// Returns a human-readable frequency label.
  String get frequencyLabel {
    switch (frequency) {
      case BillFrequency.monthly:
        return 'شهري';
      case BillFrequency.quarterly:
        return 'ربع سنوي';
      case BillFrequency.yearly:
        return 'سنوي';
    }
  }

  /// Serializes this recurring bill matching the `recurring_bills` SQL schema.
  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc();
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'amount_minor': amount.minorUnits,
      'currency_code': amount.currency.code,
      'category': category,
      'account_id': accountId,
      'frequency': frequency.name,
      'day_of_month': dayOfMonth,
      'is_active': isActive,
      'next_due_date': nextDueDate?.toUtc().toIso8601String(),
      'last_paid_cycle_key': lastPaidCycleKey,
      'last_paid_at': lastPaidAt?.toUtc().toIso8601String(),
      'last_payment_transaction_id': lastPaymentTransactionId,
      'created_at': (createdAt ?? now).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? now).toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a [RecurringBill] from a `recurring_bills` row map.
  factory RecurringBill.fromMap(Map<String, dynamic> map) {
    final freqName = map['frequency'] as String? ?? 'monthly';
    final freq = BillFrequency.values.firstWhere(
      (f) => f.name == freqName,
      orElse: () => BillFrequency.monthly,
    );
    final currencyCode = map['currency_code'] as String? ?? 'EGP';
    final currency = Currency(
      code: currencyCode,
      symbolEn: currencyCode,
      symbolAr: currencyCode == 'EGP' ? 'ج.م' : currencyCode,
    );
    return RecurringBill(
      id: map['id'] as String,
      ownerId: map['owner_id'] as String? ?? 'demo-user-001',
      name: map['name'] as String,
      amount: Money.fromMinorUnits(map['amount_minor'] as int, currency),
      category: map['category'] as String? ?? 'Other',
      accountId: map['account_id'] as String?,
      frequency: freq,
      dayOfMonth: map['day_of_month'] as int? ?? 1,
      isActive: map['is_active'] as bool? ?? true,
      nextDueDate: map['next_due_date'] != null
          ? DateTime.parse(map['next_due_date'] as String)
          : null,
      lastPaidCycleKey: map['last_paid_cycle_key'] as String?,
      lastPaidAt: map['last_paid_at'] != null
          ? DateTime.parse(map['last_paid_at'] as String)
          : null,
      lastPaymentTransactionId: map['last_payment_transaction_id'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringBill &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
