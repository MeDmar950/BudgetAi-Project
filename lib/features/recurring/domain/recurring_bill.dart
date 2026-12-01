import 'package:budget_ai/core/money/money.dart';

/// How frequently a recurring bill repeats.
enum BillFrequency { monthly, quarterly, yearly }

/// A recurring bill or subscription that repeats on a schedule.
final class RecurringBill {
  final String id;
  final String name;
  final Money amount;
  final String category;
  final BillFrequency frequency;
  final int dayOfMonth; // 1–28 to avoid end-of-month issues
  final bool isActive;
  final DateTime? nextDueDate;

  const RecurringBill({
    required this.id,
    required this.name,
    required this.amount,
    required this.category,
    this.frequency = BillFrequency.monthly,
    required this.dayOfMonth,
    this.isActive = true,
    this.nextDueDate,
  });

  RecurringBill copyWith({
    String? id,
    String? name,
    Money? amount,
    String? category,
    BillFrequency? frequency,
    int? dayOfMonth,
    bool? isActive,
    DateTime? nextDueDate,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      isActive: isActive ?? this.isActive,
      nextDueDate: nextDueDate ?? this.nextDueDate,
    );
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
}
