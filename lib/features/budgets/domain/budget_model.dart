import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';

/// How healthy a budget is. Used to pick the color of the progress bar.
enum BudgetState { safe, warning, over }

extension BudgetStateStyle on BudgetState {
  Color get color => switch (this) {
    BudgetState.safe => AppColors.success, // green
    BudgetState.warning => AppColors.warning, // yellow
    BudgetState.over => AppColors.error, // red
  };

  // Text + icon are shown next to the color, so the state is never color-only.
  String get label => switch (this) {
    BudgetState.safe => 'On track',
    BudgetState.warning => 'Near limit',
    BudgetState.over => 'Over budget',
  };

  IconData get icon => switch (this) {
    BudgetState.safe => Icons.check_circle_outline,
    BudgetState.warning => Icons.warning_amber_rounded,
    BudgetState.over => Icons.error_outline,
  };
}

/// Threshold alert levels for 80% and 100% budget notifications.
enum BudgetAlertLevel { none, warning80, reached100, exceeded100 }

extension BudgetAlertLevelStyle on BudgetAlertLevel {
  bool get isTriggered => this != BudgetAlertLevel.none;

  Color get color => switch (this) {
    BudgetAlertLevel.none => AppColors.success,
    BudgetAlertLevel.warning80 => AppColors.warning,
    BudgetAlertLevel.reached100 => AppColors.error,
    BudgetAlertLevel.exceeded100 => AppColors.error,
  };

  IconData get icon => switch (this) {
    BudgetAlertLevel.none => Icons.check_circle_outline,
    BudgetAlertLevel.warning80 => Icons.warning_amber_rounded,
    BudgetAlertLevel.reached100 => Icons.notifications_active_outlined,
    BudgetAlertLevel.exceeded100 => Icons.error_outline,
  };

  String get badgeLabel => switch (this) {
    BudgetAlertLevel.none => 'On track',
    BudgetAlertLevel.warning80 => '80% Alert',
    BudgetAlertLevel.reached100 => '100% Reached',
    BudgetAlertLevel.exceeded100 => 'Over 100%',
  };

  String get description => switch (this) {
    BudgetAlertLevel.none => 'Spending is within your limit.',
    BudgetAlertLevel.warning80 => 'You reached 80% or more of this budget.',
    BudgetAlertLevel.reached100 => 'You reached 100% of this budget limit.',
    BudgetAlertLevel.exceeded100 => 'You exceeded 100% of this budget limit.',
  };
}

/// Threshold alert for 80% warning or 100% limit reached/exceeded.
final class BudgetAlert {
  const BudgetAlert({
    required this.budgetId,
    required this.category,
    required this.level,
    required this.spent,
    required this.limit,
    required this.percent,
    required this.remaining,
  });

  final String budgetId;
  final String category;
  final BudgetAlertLevel level;
  final Money spent;
  final Money limit;
  final double percent;
  final Money remaining;

  String keyForMonth(DateTime month) =>
      '${budgetId}_${level.name}_${month.year}-${month.month.toString().padLeft(2, '0')}';
}

/// One monthly budget: a spending limit for one category.
/// Money values use the project's [Money] class (integer minor units).
class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.category,
    required this.limit,
    required this.spent,
  });

  final String id;
  final String category;
  final Money limit; // how much is allowed to spend
  final Money spent; // how much is already spent

  /// 0.0 = nothing spent, 0.5 = half, 1.0 = exactly at the limit, 1.2 = over.
  double get percent {
    if (limit.minorUnits <= 0) return 0.0;
    return spent.minorUnits / limit.minorUnits;
  }

  Money get remaining => limit - spent;

  /// Green below 80%, yellow from 80% to 100%, red above 100%.
  BudgetState get state {
    if (percent > 1.0) return BudgetState.over;
    if (percent >= 0.8) return BudgetState.warning;
    return BudgetState.safe;
  }

  /// Alert threshold: 80% warning, 100% reached, or over 100%.
  BudgetAlertLevel get alertLevel {
    if (limit.minorUnits <= 0) return BudgetAlertLevel.none;
    if (percent > 1.0) return BudgetAlertLevel.exceeded100;
    if (percent >= 1.0) return BudgetAlertLevel.reached100;
    if (percent >= 0.8) return BudgetAlertLevel.warning80;
    return BudgetAlertLevel.none;
  }

  bool get hasAlert => alertLevel.isTriggered;

  BudgetModel copyWith({String? category, Money? limit, Money? spent}) =>
      BudgetModel(
        id: id,
        category: category ?? this.category,
        limit: limit ?? this.limit,
        spent: spent ?? this.spent,
      );
}
