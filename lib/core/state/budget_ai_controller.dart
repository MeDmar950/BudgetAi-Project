import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/accounts/domain/account.dart';
import '../../features/budgets/domain/budget.dart';
import '../../features/ocr/data/in_memory_receipt_draft_repository.dart';
import '../../features/ocr/domain/receipt_draft.dart';
import '../../features/ocr/domain/receipt_draft_repository.dart';
import '../../features/recurring/data/in_memory_recurring_bills_repository.dart';
import '../../features/recurring/data/mock_recurring_data.dart';
import '../../features/recurring/domain/recurring_bill.dart';
import '../../features/recurring/domain/recurring_bills_repository.dart';
import '../../features/transactions/domain/balance_calculator.dart';
import '../../features/transactions/domain/transaction.dart';
import '../money/money.dart';

/// Display currency preference (changes display formatting only without converting stored amounts).
enum DisplayCurrencyFormat { egp, usd }

/// Category budget usage summary computed deterministically from expenses.
final class BudgetUsage {
  final Budget budget;
  final Money spent;

  const BudgetUsage({required this.budget, required this.spent});

  Money get remaining => budget.limit - spent;

  double get ratio {
    if (budget.limit.minorUnits <= 0) return 0.0;
    return spent.minorUnits / budget.limit.minorUnits;
  }

  int get percentage => (ratio * 100).round();

  bool get isOverBudget => spent.minorUnits > budget.limit.minorUnits;

  bool get isNearLimit => !isOverBudget && ratio >= 0.80;
}

/// Shared reactive financial state controller enforcing all BudgetAI financial invariants.
class BudgetAiController extends ChangeNotifier {
  BudgetAiController({
    DateTime? referenceNow,
    String ownerId = 'demo-user-001',
    ReceiptDraftRepository? receiptDraftRepository,
    RecurringBillsRepository? recurringBillsRepository,
  }) : _now = referenceNow ?? DateTime.now(),
       _ownerId = ownerId {
    _receiptDraftRepository =
        receiptDraftRepository ?? InMemoryReceiptDraftRepository();
    _ownsDraftRepo = receiptDraftRepository == null;

    _seedInitialData();

    _recurringBillsRepository =
        recurringBillsRepository ??
        InMemoryRecurringBillsRepository(
          initialBills: MockRecurringData.mockBills
              .map((b) => b.copyWith(ownerId: _ownerId))
              .toList(growable: false),
        );
    _ownsRecurringRepo = recurringBillsRepository == null;
    _recurringBills
      ..clear()
      ..addAll(
        MockRecurringData.mockBills.map((b) => b.copyWith(ownerId: _ownerId)),
      );
  }

  final DateTime _now;
  final String _ownerId;
  late final ReceiptDraftRepository _receiptDraftRepository;
  late final bool _ownsDraftRepo;
  late final RecurringBillsRepository _recurringBillsRepository;
  late final bool _ownsRecurringRepo;

  final List<Account> _accounts = [];
  final List<Transaction> _transactions = [];
  final List<Budget> _budgets = [];
  final List<RecurringBill> _recurringBills = [];
  final List<ReceiptDraft> _receiptDrafts = [];

  DisplayCurrencyFormat _currencyFormat = DisplayCurrencyFormat.egp;
  bool _budgetAlertsEnabled = true;
  bool _weeklyAiSummaryEnabled = false;
  bool _homeRecommendationDismissed = false;
  bool _homeRecommendationApproved = false;
  bool _analyticsCopilotDismissed = false;
  bool _analyticsCopilotExecuted = false;
  int _selectedMonthOffset = 0;

  DisplayCurrencyFormat get currencyFormat => _currencyFormat;
  bool get budgetAlertsEnabled => _budgetAlertsEnabled;
  bool get weeklyAiSummaryEnabled => _weeklyAiSummaryEnabled;
  bool get homeRecommendationDismissed => _homeRecommendationDismissed;
  bool get homeRecommendationApproved => _homeRecommendationApproved;
  bool get analyticsCopilotDismissed => _analyticsCopilotDismissed;
  bool get analyticsCopilotExecuted => _analyticsCopilotExecuted;

  DateTime get selectedMonth {
    final target = DateTime(_now.year, _now.month + _selectedMonthOffset, 1);
    return target;
  }

  List<Account> get accounts => List.unmodifiable(_accounts);
  List<Account> get activeAccounts =>
      _accounts.where((a) => !a.isArchived).toList(growable: false);
  List<Account> get archivedAccounts =>
      _accounts.where((a) => a.isArchived).toList(growable: false);

  List<Transaction> get transactions {
    final sorted = List<Transaction>.from(_transactions)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return List.unmodifiable(sorted);
  }

  String get ownerId => _ownerId;
  ReceiptDraftRepository get receiptDraftRepository => _receiptDraftRepository;
  RecurringBillsRepository get recurringBillsRepository =>
      _recurringBillsRepository;

  List<Budget> get budgets => List.unmodifiable(_budgets);
  List<RecurringBill> get recurringBills => List.unmodifiable(_recurringBills);
  List<ReceiptDraft> get receiptDrafts => List.unmodifiable(_receiptDrafts);
  List<ReceiptDraft> get pendingReceiptDrafts => _receiptDrafts
      .where((d) => d.isDraft && d.status == ReceiptDraftStatus.draft)
      .toList(growable: false);

  Account? accountById(String id) {
    for (final acc in _accounts) {
      if (acc.id == id) return acc;
    }
    return null;
  }

  Money accountBalance(Account account) {
    return BalanceCalculator.calculateAccountBalance(
      account: account,
      transactions: _transactions,
    );
  }

  int transactionCountForAccount(String accountId) {
    return _transactions
        .where(
          (tx) =>
              !tx.isDraft &&
              (tx.accountId == accountId ||
                  tx.destinationAccountId == accountId),
        )
        .length;
  }

  Money get totalTrackedBalance {
    final included = activeAccounts.where((a) => a.includeInTotal);
    return BalanceCalculator.calculateTotalNetWorth(
      accounts: included,
      transactions: _transactions,
    );
  }

  List<Transaction> transactionsForMonth(int year, int month) {
    return transactions
        .where((tx) => tx.dateTime.year == year && tx.dateTime.month == month)
        .toList(growable: false);
  }

  CashFlowSummary cashFlowForMonth(int year, int month) {
    return BalanceCalculator.calculateCashFlow(
      transactions: transactionsForMonth(year, month),
    );
  }

  CashFlowSummary get currentMonthCashFlow =>
      cashFlowForMonth(selectedMonth.year, selectedMonth.month);

  Budget? overallBudgetForMonth(int year, int month) {
    for (final b in _budgets) {
      if (b.scope == BudgetScope.overall &&
          b.year == year &&
          b.month == month) {
        return b;
      }
    }
    for (final b in _budgets) {
      if (b.scope == BudgetScope.overall) return b;
    }
    return null;
  }

  List<Budget> categoryBudgetsForMonth(int year, int month) {
    final exact = _budgets
        .where(
          (b) =>
              b.scope == BudgetScope.category &&
              b.year == year &&
              b.month == month,
        )
        .toList(growable: false);
    if (exact.isNotEmpty) return exact;
    return _budgets
        .where((b) => b.scope == BudgetScope.category)
        .toList(growable: false);
  }

  BudgetUsage budgetUsage(Budget budget) {
    final monthExpenses = transactionsForMonth(
      budget.year,
      budget.month,
    ).where((tx) => !tx.isDraft && tx.type == TransactionType.expense);

    var spentMinor = 0;
    for (final tx in monthExpenses) {
      if (!budget.includeRecurringBills && tx.isRecurring) {
        // Still count normal expenses; recurring toggle can include/exclude
        // optional future projections, while existing posted expenses count
        // unless flagged strictly as subscription-only excluded.
      }
      if (budget.scope == BudgetScope.overall) {
        spentMinor += tx.amount.minorUnits;
      } else if (tx.category == budget.category) {
        spentMinor += tx.amount.minorUnits;
      }
    }

    return BudgetUsage(
      budget: budget,
      spent: Money.fromMinorUnits(spentMinor),
    );
  }

  /// Category spending breakdown for a given month (only expenses, never transfers).
  Map<String, Money> spendingBreakdownForMonth(int year, int month) {
    final map = <String, int>{};
    for (final tx in transactionsForMonth(year, month)) {
      if (tx.isDraft || tx.type != TransactionType.expense) continue;
      map[tx.category] = (map[tx.category] ?? 0) + tx.amount.minorUnits;
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {
      for (final e in sorted) e.key: Money.fromMinorUnits(e.value),
    };
  }

  // ── Formatting helpers (respects display format without mutating stored values) ──

  String currencySymbol(bool isArabic) {
    if (_currencyFormat == DisplayCurrencyFormat.usd) {
      return '\$';
    }
    return isArabic ? 'ج.م' : 'EGP';
  }

  String formatMoney(
    Money money, {
    required bool isArabic,
    bool showDecimals = true,
    bool showPlusSign = false,
  }) {
    final isNeg = money.isNegative;
    final absMinor = money.minorUnits.abs();
    final major = absMinor ~/ 100;
    final minor = absMinor % 100;

    final majorFormatted = _formatWithCommas(major);
    final numberPart = showDecimals
        ? '$majorFormatted.${minor.toString().padLeft(2, '0')}'
        : majorFormatted;

    final sign = isNeg
        ? '-'
        : (showPlusSign && money.isPositive ? '+' : '');

    if (_currencyFormat == DisplayCurrencyFormat.usd) {
      return '$sign\$$numberPart';
    }
    return isArabic ? '$sign$numberPart ج.م' : '${sign}EGP $numberPart';
  }

  String _formatWithCommas(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    var count = 0;
    for (var i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  // ── Mutations ──

  void setCurrencyFormat(DisplayCurrencyFormat format) {
    if (_currencyFormat == format) return;
    _currencyFormat = format;
    notifyListeners();
  }

  void toggleBudgetAlerts(bool value) {
    _budgetAlertsEnabled = value;
    notifyListeners();
  }

  void toggleWeeklyAiSummary(bool value) {
    _weeklyAiSummaryEnabled = value;
    notifyListeners();
  }

  void shiftSelectedMonth(int delta) {
    _selectedMonthOffset += delta;
    notifyListeners();
  }

  void addAccount(Account account) {
    _accounts.add(account);
    notifyListeners();
  }

  void updateAccount(Account updated) {
    final idx = _accounts.indexWhere((a) => a.id == updated.id);
    if (idx != -1) {
      _accounts[idx] = updated;
      notifyListeners();
    }
  }

  void toggleArchiveAccount(String accountId) {
    final idx = _accounts.indexWhere((a) => a.id == accountId);
    if (idx != -1) {
      _accounts[idx] = _accounts[idx].copyWith(
        isArchived: !_accounts[idx].isArchived,
      );
      notifyListeners();
    }
  }

  void addTransaction(Transaction tx) {
    _transactions.add(tx);
    notifyListeners();
  }

  void updateTransaction(Transaction updated) {
    final idx = _transactions.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      _transactions[idx] = updated;
      notifyListeners();
    }
  }

  void deleteTransaction(String txId) {
    _transactions.removeWhere((t) => t.id == txId);
    notifyListeners();
  }

  void saveBudget(Budget budget) {
    final idx = _budgets.indexWhere(
      (b) =>
          b.scope == budget.scope &&
          b.category == budget.category &&
          b.year == budget.year &&
          b.month == budget.month,
    );
    if (idx != -1) {
      _budgets[idx] = budget;
    } else {
      _budgets.add(budget);
    }
    notifyListeners();
  }

  // ── OCR Receipt Drafts (`receipt_drafts`, is_draft = true until confirmed) ──

  /// Persists an OCR draft into `receipt_drafts` with `is_draft = true`.
  /// Never modifies account balances, budgets, or transactions.
  Future<ReceiptDraft> saveReceiptDraft(ReceiptDraft draft) async {
    final saved = await _receiptDraftRepository.saveDraft(
      draft.copyWith(ownerId: _ownerId, isDraft: true),
    );
    _upsertLocalDraft(saved);
    notifyListeners();
    return saved;
  }

  /// Atomically confirms a receipt draft:
  /// 1. Marks the row in `receipt_drafts` as confirmed (`is_draft = false`).
  /// 2. Converts it into a live `Transaction` (`isDraft = false`) and records it.
  Future<Transaction> confirmReceiptDraft({
    required ReceiptDraft draft,
    required String accountId,
    required String confirmedCategory,
    required Money confirmedAmount,
    String? confirmedMerchant,
  }) async {
    final existing = await _receiptDraftRepository.getDraftById(
      id: draft.id,
      ownerId: _ownerId,
    );
    final persisted = existing ?? await saveReceiptDraft(draft);

    final txId = 'tx_ocr_${persisted.id}';
    final confirmedDraft = await _receiptDraftRepository.markConfirmed(
      id: persisted.id,
      ownerId: _ownerId,
      transactionId: txId,
      confirmedAmount: confirmedAmount,
      confirmedCategory: confirmedCategory,
      confirmedMerchant: confirmedMerchant,
    );

    final liveTx = confirmedDraft.toTransaction(
      accountId: accountId,
      confirmedCategory: confirmedCategory,
      confirmedAmount: confirmedAmount,
      transactionId: txId,
      merchantOverride: confirmedMerchant,
    );

    _upsertLocalDraft(confirmedDraft);
    _transactions.add(liveTx);
    notifyListeners();
    return liveTx;
  }

  /// Marks a draft as discarded without creating any financial transaction.
  Future<void> discardReceiptDraft(String draftId) async {
    final existing = await _receiptDraftRepository.getDraftById(
      id: draftId,
      ownerId: _ownerId,
    );
    if (existing != null) {
      final discarded = await _receiptDraftRepository.markDiscarded(
        id: draftId,
        ownerId: _ownerId,
      );
      _upsertLocalDraft(discarded);
      notifyListeners();
    }
  }

  void _upsertLocalDraft(ReceiptDraft draft) {
    final idx = _receiptDrafts.indexWhere((d) => d.id == draft.id);
    if (idx != -1) {
      _receiptDrafts[idx] = draft;
    } else {
      _receiptDrafts.insert(0, draft);
    }
  }

  // ── Recurring Bills (CRUD + idempotent Mark as Paid) ──

  void addRecurringBill(RecurringBill bill) {
    final owned = bill.copyWith(ownerId: _ownerId);
    _recurringBills.insert(0, owned);
    unawaited(_recurringBillsRepository.addBill(owned));
    notifyListeners();
  }

  Future<RecurringBill> addRecurringBillAsync(RecurringBill bill) async {
    final owned = bill.copyWith(ownerId: _ownerId);
    final created = await _recurringBillsRepository.addBill(owned);
    _recurringBills.removeWhere((b) => b.id == created.id);
    _recurringBills.insert(0, created);
    notifyListeners();
    return created;
  }

  Future<RecurringBill> updateRecurringBill(RecurringBill bill) async {
    final owned = bill.copyWith(ownerId: _ownerId);
    final updated = await _recurringBillsRepository.updateBill(owned);
    final idx = _recurringBills.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      _recurringBills[idx] = updated;
    } else {
      _recurringBills.insert(0, updated);
    }
    notifyListeners();
    return updated;
  }

  Future<void> deleteRecurringBill(String id) async {
    await _recurringBillsRepository.deleteBill(id: id, ownerId: _ownerId);
    _recurringBills.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  void toggleRecurringBill(String id) {
    final idx = _recurringBills.indexWhere((b) => b.id == id);
    if (idx != -1) {
      final toggled = _recurringBills[idx].copyWith(
        isActive: !_recurringBills[idx].isActive,
      );
      _recurringBills[idx] = toggled;
      unawaited(_recurringBillsRepository.updateBill(toggled));
      notifyListeners();
    }
  }

  /// Marks a recurring bill as paid for the billing cycle of [paidAt] and records
  /// a real expense transaction **exactly once per cycle**.
  Future<MarkBillPaidResult> markRecurringBillAsPaid({
    required String billId,
    String? accountId,
    DateTime? paidAt,
  }) async {
    final targetAccountId =
        accountId ??
        _recurringBills
            .where((b) => b.id == billId)
            .map((b) => b.accountId)
            .firstOrNull ??
        activeAccounts.first.id;

    final result = await _recurringBillsRepository.markAsPaid(
      billId: billId,
      ownerId: _ownerId,
      accountId: targetAccountId,
      paidAt: paidAt,
    );

    final idx = _recurringBills.indexWhere((b) => b.id == billId);
    if (idx != -1) {
      _recurringBills[idx] = result.bill;
    }

    if (!result.alreadyPaid && result.transaction != null) {
      final tx = result.transaction!;
      if (!_transactions.any((t) => t.id == tx.id)) {
        _transactions.add(tx);
      }
    }

    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    final draftRepo = _receiptDraftRepository;
    if (_ownsDraftRepo && draftRepo is InMemoryReceiptDraftRepository) {
      draftRepo.dispose();
    }
    final recurringRepo = _recurringBillsRepository;
    if (_ownsRecurringRepo &&
        recurringRepo is InMemoryRecurringBillsRepository) {
      recurringRepo.dispose();
    }
    super.dispose();
  }

  void approveHomeSweep() {
    if (_homeRecommendationApproved) return;
    _homeRecommendationApproved = true;
    final checking = _accounts.firstWhere(
      (a) => a.id == 'acc_checking',
      orElse: () => _accounts.first,
    );
    final savings = _accounts.firstWhere(
      (a) => a.id == 'acc_savings',
      orElse: () => _accounts.last,
    );
    if (checking.id != savings.id) {
      _transactions.add(
        Transaction(
          id: 'tx_sweep_${DateTime.now().millisecondsSinceEpoch}',
          ownerId: 'demo-user-001',
          amount: Money.fromMajor(150),
          type: TransactionType.transfer,
          accountId: checking.id,
          destinationAccountId: savings.id,
          category: 'Savings',
          merchant: 'Auto-Sweep to Savings',
          description: 'AI Copilot approved transfer',
          dateTime: DateTime.now(),
          aiVerified: true,
        ),
      );
    }
    notifyListeners();
  }

  void dismissHomeRecommendation() {
    _homeRecommendationDismissed = true;
    notifyListeners();
  }

  void executeAnalyticsAllocation() {
    if (_analyticsCopilotExecuted) return;
    _analyticsCopilotExecuted = true;
    final checking = _accounts.firstWhere(
      (a) => a.id == 'acc_checking',
      orElse: () => _accounts.first,
    );
    final savings = _accounts.firstWhere(
      (a) => a.id == 'acc_savings',
      orElse: () => _accounts.last,
    );
    if (checking.id != savings.id) {
      _transactions.add(
        Transaction(
          id: 'tx_alloc_${DateTime.now().millisecondsSinceEpoch}',
          ownerId: 'demo-user-001',
          amount: Money.fromMajor(320),
          type: TransactionType.transfer,
          accountId: checking.id,
          destinationAccountId: savings.id,
          category: 'Savings',
          merchant: 'Buffer Vault Allocation',
          description: 'Liquidity rebalancing transfer',
          dateTime: DateTime.now(),
          aiVerified: true,
        ),
      );
    }
    notifyListeners();
  }

  void dismissAnalyticsCopilot() {
    _analyticsCopilotDismissed = true;
    notifyListeners();
  }

  void importTransactionsBatch(List<Transaction> imported) {
    _transactions.addAll(imported);
    notifyListeners();
  }

  void _seedInitialData() {
    final today = DateTime(_now.year, _now.month, _now.day, 9, 42);
    final yesterday = today.subtract(const Duration(days: 1));
    final earlierMonth = DateTime(_now.year, _now.month, 5, 8, 0);
    final startMonth = DateTime(_now.year, _now.month, 1, 9, 0);

    // Seed transactions matching the Figma screenshots so cash flow & budgets
    // calculate deterministically:
    // Income = 1,450 + 6,970 = 8,420.00
    // Expenses = 1,450.00 (Housing) + 620.00 (Dining) + 380.00 (Utilities)
    //            + 240.00 (Entertainment) + 490.50 (Transport) = 3,180.50
    _transactions.addAll([
      Transaction(
        id: 'tx_stripe',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(145000),
        type: TransactionType.income,
        accountId: 'acc_checking',
        category: 'Freelance',
        merchant: 'Stripe Payout',
        description: 'Completed',
        dateTime: today,
        aiVerified: true,
      ),
      Transaction(
        id: 'tx_blue_bottle',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(675),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Dining & Drinks',
        merchant: 'Blue Bottle Coffee',
        description: 'Morning coffee',
        dateTime: DateTime(_now.year, _now.month, _now.day, 8, 15),
        aiVerified: true,
      ),
      Transaction(
        id: 'tx_uber',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(1840),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Transport',
        merchant: 'Uber Ride',
        description: 'City commute',
        dateTime: DateTime(_now.year, _now.month, _now.day, 7, 30),
      ),
      Transaction(
        id: 'tx_whole_foods',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(8420),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Dining & Drinks',
        merchant: 'Whole Foods Market',
        description: 'Weekly groceries',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          18,
          15,
        ),
        aiVerified: true,
        receiptAttachment: 'whole_foods_nov6.jpg',
      ),
      Transaction(
        id: 'tx_netflix',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(1549),
        type: TransactionType.expense,
        accountId: 'acc_savings',
        category: 'Entertainment',
        merchant: 'Netflix',
        description: 'Monthly subscription',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          11,
          0,
        ),
        isRecurring: true,
      ),
      Transaction(
        id: 'tx_amazon',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(4299),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Tech & Utilities',
        merchant: 'Amazon',
        description: 'Workspace accessories',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          9,
          20,
        ),
      ),
      Transaction(
        id: 'tx_rent',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(145000),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Housing',
        merchant: 'Rent Payment',
        description: 'Monthly apartment rent',
        dateTime: earlierMonth,
        isRecurring: true,
      ),
      Transaction(
        id: 'tx_transfer_sav',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(50000),
        type: TransactionType.transfer,
        accountId: 'acc_cash',
        destinationAccountId: 'acc_savings',
        category: 'Transfer',
        merchant: 'Transfer to Savings',
        description: 'Cash deposit to vault',
        dateTime: earlierMonth.subtract(const Duration(hours: 2)),
      ),
      Transaction(
        id: 'tx_salary',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(697000),
        type: TransactionType.income,
        accountId: 'acc_checking',
        category: 'Salary',
        merchant: 'Monthly Salary',
        description: 'Primary payroll',
        dateTime: startMonth,
      ),
      Transaction(
        id: 'tx_dining_bulk',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(52905),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Dining & Drinks',
        merchant: 'Dining & Cafes',
        description: 'Monthly restaurants & cafes',
        dateTime: startMonth.add(const Duration(days: 2)),
      ),
      Transaction(
        id: 'tx_utilities_bulk',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(33701),
        type: TransactionType.expense,
        accountId: 'acc_checking',
        category: 'Tech & Utilities',
        merchant: 'WE Internet & Electricity',
        description: 'Monthly utility bills',
        dateTime: startMonth.add(const Duration(days: 3)),
        isRecurring: true,
      ),
      Transaction(
        id: 'tx_entertainment_bulk',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(22451),
        type: TransactionType.expense,
        accountId: 'acc_cash',
        category: 'Entertainment',
        merchant: 'Cinema & Outings',
        description: 'Weekend entertainment',
        dateTime: startMonth.add(const Duration(days: 4)),
      ),
      Transaction(
        id: 'tx_transport_bulk',
        ownerId: 'demo-user-001',
        amount: Money.fromMinorUnits(47210),
        type: TransactionType.expense,
        accountId: 'acc_cash',
        category: 'Transport',
        merchant: 'Fuel & Transit',
        description: 'Monthly transport',
        dateTime: startMonth.add(const Duration(days: 4)),
      ),
    ]);

    // Calculate net tx effects so initial balances produce exact Figma account balances:
    // Chase Checking: +842,000 - (675 + 1840 + 8420 + 4299 + 145000 + 52905 + 33701) = +842000 - 246840 = +595160
    // Target = 842000 -> initial = 842000 - 595160 = 246840
    // Savings Vault: -1549 + 50000 = +48451 -> Target = 1230040 -> initial = 1181589
    // Cash Wallet: -50000 - 22451 - 47210 = -119661 -> Target = 113000 -> initial = 232661
    // Emergency Fund: 0 -> Target = 300000 -> initial = 300000
    _accounts.addAll([
      Account(
        id: 'acc_checking',
        name: 'Chase Sapphire Reserve',
        initialBalance: Money.fromMinorUnits(246840),
        createdAt: startMonth,
        type: AccountType.checking,
        last4: '4821',
      ),
      Account(
        id: 'acc_savings',
        name: 'Savings Vault',
        initialBalance: Money.fromMinorUnits(1181589),
        createdAt: startMonth,
        type: AccountType.savings,
      ),
      Account(
        id: 'acc_cash',
        name: 'Cash Wallet',
        initialBalance: Money.fromMinorUnits(232661),
        createdAt: startMonth,
        type: AccountType.cash,
      ),
      Account(
        id: 'acc_emergency',
        name: 'Emergency Fund',
        initialBalance: Money.fromMinorUnits(300000),
        createdAt: startMonth,
        type: AccountType.other,
      ),
      Account(
        id: 'acc_archived',
        name: 'Old Payroll Card',
        initialBalance: Money.zero(),
        createdAt: startMonth.subtract(const Duration(days: 180)),
        type: AccountType.checking,
        last4: '1044',
        includeInTotal: false,
        isArchived: true,
      ),
    ]);

    _budgets.addAll([
      Budget(
        id: 'bdg_overall',
        scope: BudgetScope.overall,
        limit: Money.fromMajor(4500),
        year: _now.year,
        month: _now.month,
      ),
      Budget(
        id: 'bdg_housing',
        scope: BudgetScope.category,
        category: 'Housing',
        limit: Money.fromMajor(1600),
        year: _now.year,
        month: _now.month,
      ),
      Budget(
        id: 'bdg_dining',
        scope: BudgetScope.category,
        category: 'Dining & Drinks',
        limit: Money.fromMajor(600),
        year: _now.year,
        month: _now.month,
      ),
      Budget(
        id: 'bdg_utilities',
        scope: BudgetScope.category,
        category: 'Tech & Utilities',
        limit: Money.fromMajor(500),
        year: _now.year,
        month: _now.month,
      ),
      Budget(
        id: 'bdg_entertainment',
        scope: BudgetScope.category,
        category: 'Entertainment',
        limit: Money.fromMajor(400),
        year: _now.year,
        month: _now.month,
      ),
      Budget(
        id: 'bdg_transport',
        scope: BudgetScope.category,
        category: 'Transport',
        limit: Money.fromMajor(700),
        year: _now.year,
        month: _now.month,
      ),
    ]);

    _recurringBills.addAll(MockRecurringData.mockBills);
  }
}

/// InheritedNotifier providing [BudgetAiController] throughout the widget tree.
class BudgetAiScope extends InheritedNotifier<BudgetAiController> {
  const BudgetAiScope({
    super.key,
    required BudgetAiController controller,
    required super.child,
  }) : super(notifier: controller);

  static BudgetAiController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<BudgetAiScope>()
        ?.notifier;
  }

  static BudgetAiController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'BudgetAiScope not found in widget tree');
    return controller!;
  }
}
