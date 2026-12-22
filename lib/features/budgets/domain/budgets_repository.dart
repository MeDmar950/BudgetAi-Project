import '../../../core/money/money.dart';
import '../domain/budget_model.dart';

/// Budget period values matching `public.budgets.period`.
enum BudgetPeriod { weekly, monthly, yearly }

/// Progress snapshot returned by `public.budget_progress`.
final class BudgetProgress {
  const BudgetProgress({
    required this.budgetId,
    required this.category,
    required this.period,
    required this.currencyCode,
    required this.limit,
    required this.spent,
    required this.remaining,
    required this.alertThresholdPercent,
    required this.state,
  });

  final String budgetId;
  final String category;
  final BudgetPeriod period;
  final String currencyCode;
  final Money limit;
  final Money spent;
  final Money remaining;
  final int alertThresholdPercent;
  final BudgetState state;

  BudgetModel toBudgetModel() =>
      BudgetModel(id: budgetId, category: category, limit: limit, spent: spent);
}

/// Contract for persisting budgets and fetching server-computed progress.
abstract interface class BudgetsRepository {
  Future<List<BudgetProgress>> getBudgetProgress({
    required DateTime periodStart,
    required DateTime periodEnd,
  });

  Future<BudgetModel> createBudget({
    required String ownerId,
    required String category,
    required Money limit,
    BudgetPeriod period = BudgetPeriod.monthly,
    int alertThresholdPercent = 80,
  });

  Future<BudgetModel> updateBudget({
    required String id,
    required String ownerId,
    required String category,
    required Money limit,
    BudgetPeriod period = BudgetPeriod.monthly,
    int alertThresholdPercent = 80,
  });

  Future<void> deleteBudget({required String id, required String ownerId});
}
