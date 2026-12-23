import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../accounts/domain/account.dart';
import '../../budgets/domain/budget_model.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/domain/transaction.dart';

/// Deterministic per-account balance summary derived from [BalanceCalculator].
final class AiAccountBalanceItem {
  const AiAccountBalanceItem({
    required this.id,
    required this.name,
    this.nameAr,
    required this.type,
    required this.balance,
    this.includeInTotal = true,
  });

  final String id;
  final String name;
  final String? nameAr;
  final AccountType type;
  final Money balance;
  final bool includeInTotal;

  /// Returns the localized account display name.
  String localizedName(bool isArabic) {
    if (isArabic && nameAr != null && nameAr!.trim().isNotEmpty) {
      return nameAr!;
    }
    return name;
  }
}

/// Deterministic category budget utilization snapshot for advisory grounding.
final class AiBudgetStatusItem {
  const AiBudgetStatusItem({
    required this.budgetId,
    required this.category,
    required this.limit,
    required this.spent,
    required this.remaining,
    required this.percent,
    required this.alertLevel,
  });

  final String budgetId;
  final String category;
  final Money limit;
  final Money spent;
  final Money remaining;
  final double percent;
  final BudgetAlertLevel alertLevel;

  bool get isNearOrOverLimit => alertLevel.isTriggered;
  bool get isOverLimit => percent > 1.0;
  int get percentRounded => (percent * 100).round();
}

/// Confirmed expense aggregate for a single category (excludes transfers & drafts).
final class AiCategorySpendItem {
  const AiCategorySpendItem({
    required this.category,
    required this.amount,
    required this.sharePercent,
  });

  final String category;
  final Money amount;
  final double sharePercent;

  int get sharePercentRounded => (sharePercent * 100).round();
}

/// Deterministic financial snapshot passed to [AiClient] so advice and insights
/// are grounded in real balances, cash flow, and budget caps computed by
/// [BalanceCalculator] and [BudgetsController].
final class AiFinancialSnapshot {
  const AiFinancialSnapshot({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    this.totalTransferred = const Money.zero(),
    this.transferCount = 0,
    this.draftCount = 0,
    this.accounts = const [],
    this.budgets = const [],
    this.topExpenseCategories = const [],
  });

  final Money totalBalance;
  final Money monthlyIncome;
  final Money monthlyExpense;
  final Money totalTransferred;
  final int transferCount;
  final int draftCount;
  final List<AiAccountBalanceItem> accounts;
  final List<AiBudgetStatusItem> budgets;
  final List<AiCategorySpendItem> topExpenseCategories;

  Money get netSavings => monthlyIncome - monthlyExpense;

  double get savingsRatePercent {
    if (monthlyIncome.minorUnits <= 0) return 0.0;
    return (netSavings.minorUnits / monthlyIncome.minorUnits) * 100.0;
  }

  List<AiBudgetStatusItem> get alertBudgets =>
      budgets.where((b) => b.isNearOrOverLimit).toList(growable: false);

  List<String> get overBudgetCategories =>
      alertBudgets.map((b) => b.category).toList(growable: false);

  AiAccountBalanceItem? get topAccount =>
      accounts.isEmpty ? null : accounts.first;

  AiCategorySpendItem? get topExpenseCategory =>
      topExpenseCategories.isEmpty ? null : topExpenseCategories.first;

  Money get totalBudgetLimit {
    final currency = totalBalance.currency;
    var sum = 0;
    for (final b in budgets) {
      sum += b.limit.minorUnits;
    }
    return Money.fromMinorUnits(sum, currency);
  }

  Money get totalBudgetSpent {
    final currency = totalBalance.currency;
    var sum = 0;
    for (final b in budgets) {
      sum += b.spent.minorUnits;
    }
    return Money.fromMinorUnits(sum, currency);
  }

  Money get totalBudgetRemaining => totalBudgetLimit - totalBudgetSpent;

  double get overallBudgetPercent {
    final limitMinor = totalBudgetLimit.minorUnits;
    if (limitMinor <= 0) return 0.0;
    return totalBudgetSpent.minorUnits / limitMinor;
  }

  /// Builds a deterministic snapshot from live domain state using [BalanceCalculator].
  ///
  /// Strictly enforces financial invariants:
  /// - Archived accounts are excluded from active balances.
  /// - Only accounts with [Account.includeInTotal] contribute to [totalBalance].
  /// - Draft transactions (`isDraft == true`) are excluded from balances & totals.
  /// - Transfers are excluded from income, expense, and category spending.
  factory AiFinancialSnapshot.fromState({
    required Iterable<Account> accounts,
    required Iterable<Transaction> transactions,
    required Iterable<BudgetModel> budgets,
    DateTime? activeMonth,
    Currency currency = Currency.egp,
  }) {
    final txList = transactions.toList(growable: false);
    final activeAccounts = accounts
        .where((account) => !account.isArchived)
        .toList(growable: false);

    final accountItems =
        activeAccounts
            .map(
              (account) => AiAccountBalanceItem(
                id: account.id,
                name: account.name,
                nameAr: account.nameAr,
                type: account.type,
                balance: BalanceCalculator.calculateAccountBalance(
                  account: account,
                  transactions: txList,
                ),
                includeInTotal: account.includeInTotal,
              ),
            )
            .toList()
          ..sort(
            (a, b) => b.balance.minorUnits.compareTo(a.balance.minorUnits),
          );

    final totalBalance = BalanceCalculator.calculateTotalNetWorth(
      accounts: activeAccounts.where((account) => account.includeInTotal),
      transactions: txList,
      currency: currency,
    );

    final scopedTransactions = activeMonth == null
        ? txList
        : txList
              .where(
                (tx) =>
                    tx.dateTime.year == activeMonth.year &&
                    tx.dateTime.month == activeMonth.month,
              )
              .toList(growable: false);

    final draftCount = scopedTransactions.where((tx) => tx.isDraft).length;
    final cashFlow = BalanceCalculator.calculateCashFlow(
      transactions: scopedTransactions,
      currency: currency,
    );

    final categoryTotals = <String, int>{};
    var totalConfirmedExpenseMinor = 0;
    for (final tx in scopedTransactions) {
      if (tx.isDraft || tx.type != TransactionType.expense) continue;
      categoryTotals.update(
        tx.category,
        (current) => current + tx.amount.minorUnits,
        ifAbsent: () => tx.amount.minorUnits,
      );
      totalConfirmedExpenseMinor += tx.amount.minorUnits;
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategories = sortedCategories
        .map(
          (entry) => AiCategorySpendItem(
            category: entry.key,
            amount: Money.fromMinorUnits(entry.value, currency),
            sharePercent: totalConfirmedExpenseMinor > 0
                ? entry.value / totalConfirmedExpenseMinor
                : 0.0,
          ),
        )
        .toList(growable: false);

    final budgetItems =
        budgets
            .map(
              (budget) => AiBudgetStatusItem(
                budgetId: budget.id,
                category: budget.category,
                limit: budget.limit,
                spent: budget.spent,
                remaining: budget.remaining,
                percent: budget.percent,
                alertLevel: budget.alertLevel,
              ),
            )
            .toList()
          ..sort((a, b) => b.percent.compareTo(a.percent));

    return AiFinancialSnapshot(
      totalBalance: totalBalance,
      monthlyIncome: cashFlow.totalIncome,
      monthlyExpense: cashFlow.totalExpense,
      totalTransferred: cashFlow.totalTransferred,
      transferCount: cashFlow.transferCount,
      draftCount: draftCount,
      accounts: List<AiAccountBalanceItem>.unmodifiable(accountItems),
      budgets: List<AiBudgetStatusItem>.unmodifiable(budgetItems),
      topExpenseCategories: List<AiCategorySpendItem>.unmodifiable(
        topCategories,
      ),
    );
  }
}
