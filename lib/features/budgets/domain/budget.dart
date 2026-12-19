import 'package:budget_ai/core/money/money.dart';

/// Budget scope: either an overall monthly cap or a specific category envelope.
enum BudgetScope { overall, category }

/// Represents a monthly spending budget cap.
final class Budget {
  final String id;
  final BudgetScope scope;
  final String? category; // Null when scope == overall
  final Money limit;
  final int year;
  final int month;
  final bool alertAt80Percent;
  final bool includeRecurringBills;

  const Budget({
    required this.id,
    required this.scope,
    this.category,
    required this.limit,
    required this.year,
    required this.month,
    this.alertAt80Percent = true,
    this.includeRecurringBills = false,
  });

  Budget copyWith({
    String? id,
    BudgetScope? scope,
    String? category,
    Money? limit,
    int? year,
    int? month,
    bool? alertAt80Percent,
    bool? includeRecurringBills,
  }) {
    return Budget(
      id: id ?? this.id,
      scope: scope ?? this.scope,
      category: category ?? this.category,
      limit: limit ?? this.limit,
      year: year ?? this.year,
      month: month ?? this.month,
      alertAt80Percent: alertAt80Percent ?? this.alertAt80Percent,
      includeRecurringBills:
          includeRecurringBills ?? this.includeRecurringBills,
    );
  }
}
