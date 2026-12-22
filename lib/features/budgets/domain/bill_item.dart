import '../../../core/money/money.dart';

/// A recurring or monthly bill tracked alongside budgets.
class BillItem {
  BillItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.dueDay,
    required this.category,
    this.isRecurring = true,
    Set<String>? paidMonthKeys,
  }) : paidMonthKeys = paidMonthKeys ?? <String>{};

  final String id;
  final String title;
  final Money amount;
  final int dueDay;
  final String category;
  final bool isRecurring;
  final Set<String> paidMonthKeys;

  static String monthKey(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  bool isPaidForMonth(DateTime month) =>
      paidMonthKeys.contains(monthKey(month));

  DateTime dueDateIn(DateTime month) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final clampedDay = dueDay.clamp(1, lastDay);
    return DateTime(month.year, month.month, clampedDay);
  }

  BillItem copyWith({
    String? title,
    Money? amount,
    int? dueDay,
    String? category,
    bool? isRecurring,
    Set<String>? paidMonthKeys,
  }) {
    return BillItem(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      dueDay: dueDay ?? this.dueDay,
      category: category ?? this.category,
      isRecurring: isRecurring ?? this.isRecurring,
      paidMonthKeys: paidMonthKeys ?? Set<String>.from(this.paidMonthKeys),
    );
  }
}

/// Payment status of a tracked bill for the selected month.
enum BillStatus { paid, overdue, dueSoon, upcoming }

/// Aggregate summary of bills for a selected billing month.
final class BillSummary {
  const BillSummary({
    required this.totalCount,
    required this.paidCount,
    required this.unpaidCount,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
  });

  final int totalCount;
  final int paidCount;
  final int unpaidCount;
  final Money totalAmount;
  final Money paidAmount;
  final Money remainingAmount;
}
