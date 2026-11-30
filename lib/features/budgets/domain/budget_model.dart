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

  BudgetModel copyWith({String? category, Money? limit, Money? spent}) =>
      BudgetModel(
        id: id,
        category: category ?? this.category,
        limit: limit ?? this.limit,
        spent: spent ?? this.spent,
      );
}
