import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/money/money.dart';
import '../../transactions/domain/transaction.dart';
import '../data/mock_budgets_repository.dart';
import '../domain/bill_item.dart';
import '../domain/budget_model.dart';
import '../domain/budgets_repository.dart';

/// Central ChangeNotifier controller for budgets, automatic transaction
/// spending calculation (excluding transfers & drafts), 80%/100% threshold
/// alerts, and the Bills Tracker.
final class BudgetsController extends ChangeNotifier {
  static const String budgetsStorageKey = 'budgetai_budgets_v1';
  static const String billsStorageKey = 'budgetai_bills_v1';

  BudgetsController({
    this._remoteRepository,
    MockBudgetsRepository? localRepository,
    this._prefs,
    this._ownerId = 'mock-user',
    DateTime? initialMonth,
    List<Transaction> initialTransactions = const [],
  }) : _localRepository = localRepository ?? MockBudgetsRepository(),
       _month = DateTime(
         (initialMonth ?? DateTime.now()).year,
         (initialMonth ?? DateTime.now()).month,
       ),
       _transactions = List<Transaction>.unmodifiable(initialTransactions) {
    if (_remoteRepository == null) {
      _loadLocalCache();
      _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
    } else {
      _budgets = const [];
    }
  }

  final BudgetsRepository? _remoteRepository;
  final MockBudgetsRepository _localRepository;
  final SharedPreferences? _prefs;
  String _ownerId;
  DateTime _month;
  List<Transaction> _transactions;
  List<BudgetModel> _budgets = const [];
  final List<BillItem> _bills = [];
  final Set<String> _dismissedAlertKeys = {};
  int _nextBillId = 1;
  bool _isLoading = false;
  String? _error;

  DateTime get month => _month;
  String get ownerId => _ownerId;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<BudgetModel> get budgets => List<BudgetModel>.unmodifiable(_budgets);
  List<BillItem> get bills => List<BillItem>.unmodifiable(_bills);

  /// Updates the active owner and reloads budgets when authenticated changes.
  void updateOwner(String ownerId) {
    if (_ownerId == ownerId) return;
    _ownerId = ownerId;
    if (_remoteRepository != null) {
      if (ownerId.isNotEmpty) {
        refresh();
      } else {
        _budgets = const [];
        notifyListeners();
      }
    } else {
      _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
      notifyListeners();
    }
  }

  /// Updates the active month and recalculates live spending from transactions.
  void setMonth(DateTime value) {
    final normalized = DateTime(value.year, value.month);
    if (_month == normalized) return;
    _month = normalized;
    if (_remoteRepository != null && _ownerId.isNotEmpty) {
      refresh();
    } else {
      _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
      notifyListeners();
    }
  }

  /// Syncs confirmed transactions so category spending updates live.
  ///
  /// Strictly enforces financial invariants:
  /// - Only [TransactionType.expense] transactions count toward budget spent.
  /// - Internal transfers and unconfirmed OCR drafts (`isDraft == true`) are
  ///   always excluded.
  void syncTransactions(Iterable<Transaction> transactions) {
    _transactions = List<Transaction>.unmodifiable(transactions);
    if (_remoteRepository == null) {
      _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
    }
    notifyListeners();
  }

  /// Calculates actual spent amount for [category] in [targetMonth] from
  /// confirmed non-draft expense transactions.
  Money calculateSpent({String? category, DateTime? targetMonth}) {
    final m = targetMonth ?? _month;
    var totalMinor = 0;
    final normalizedCategory = category?.trim().toLowerCase();

    for (final tx in _transactions) {
      if (tx.isDraft) continue;
      if (tx.type != TransactionType.expense) continue;
      if (tx.dateTime.year != m.year || tx.dateTime.month != m.month) continue;
      if (normalizedCategory != null &&
          normalizedCategory.isNotEmpty &&
          tx.category.trim().toLowerCase() != normalizedCategory) {
        continue;
      }
      totalMinor += tx.amount.minorUnits;
    }

    return Money.fromMinorUnits(totalMinor);
  }

  /// Reloads budgets from Supabase (when configured) or local storage.
  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final remote = _remoteRepository;
      if (remote != null && _ownerId.isNotEmpty) {
        final periodStart = DateTime(_month.year, _month.month, 1);
        final periodEnd = DateTime(_month.year, _month.month + 1, 0);
        final progressList = await remote.getBudgetProgress(
          periodStart: periodStart,
          periodEnd: periodEnd,
        );
        _budgets = progressList
            .map((p) => p.toBudgetModel())
            .toList(growable: false);
      } else {
        _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Creates a new category budget. Returns an error message if invalid, or
  /// `null` on success.
  Future<String?> createBudget({
    required String category,
    required Money limit,
    BudgetPeriod period = BudgetPeriod.monthly,
  }) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) return 'Category name is required';
    if (limit.minorUnits <= 0) return 'Budget limit must be greater than zero';

    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final remote = _remoteRepository;
      if (remote != null && _ownerId.isNotEmpty) {
        await remote.createBudget(
          ownerId: _ownerId,
          category: trimmed,
          limit: limit,
          period: period,
        );
        await refresh();
      } else {
        _localRepository.add(
          category: trimmed,
          limit: limit,
          spent: calculateSpent(category: trimmed),
        );
        _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
        _persistLocalBudgets();
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return _error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Updates an existing budget.
  Future<String?> updateBudget(
    BudgetModel updated, {
    BudgetPeriod period = BudgetPeriod.monthly,
  }) async {
    if (updated.category.trim().isEmpty) return 'Category name is required';
    if (updated.limit.minorUnits <= 0) {
      return 'Budget limit must be greater than zero';
    }

    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final remote = _remoteRepository;
      if (remote != null && _ownerId.isNotEmpty) {
        await remote.updateBudget(
          id: updated.id,
          ownerId: _ownerId,
          category: updated.category.trim(),
          limit: updated.limit,
          period: period,
        );
        await refresh();
      } else {
        _localRepository.update(updated);
        _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
        _persistLocalBudgets();
      }
      return null;
    } catch (e) {
      _error = e.toString();
      return _error;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes a budget by [id].
  Future<void> deleteBudget(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final remote = _remoteRepository;
      if (remote != null && _ownerId.isNotEmpty) {
        await remote.deleteBudget(id: id, ownerId: _ownerId);
        await refresh();
      } else {
        _localRepository.delete(id);
        _budgets = _computeBudgetsWithSpent(_localRepository.getAll());
        _persistLocalBudgets();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------- Threshold Alerts (80% / 100%) ----------

  List<BudgetAlert> get activeAlerts {
    final alerts = <BudgetAlert>[];
    for (final b in _budgets) {
      if (!b.hasAlert) continue;
      final alert = BudgetAlert(
        budgetId: b.id,
        category: b.category,
        level: b.alertLevel,
        spent: b.spent,
        limit: b.limit,
        percent: b.percent,
        remaining: b.remaining,
      );
      if (!_dismissedAlertKeys.contains(alert.keyForMonth(_month))) {
        alerts.add(alert);
      }
    }
    return List<BudgetAlert>.unmodifiable(alerts);
  }

  void dismissAlert(BudgetAlert alert) {
    _dismissedAlertKeys.add(alert.keyForMonth(_month));
    notifyListeners();
  }

  // ---------- Bills Tracker ----------

  String newBillId() => 'bill-${_nextBillId++}';

  void saveBill(BillItem bill) {
    final index = _bills.indexWhere((b) => b.id == bill.id);
    if (index >= 0) {
      _bills[index] = bill;
    } else {
      _bills.add(bill);
    }
    _persistLocalBills();
    notifyListeners();
  }

  void deleteBill(String id) {
    _bills.removeWhere((b) => b.id == id);
    _persistLocalBills();
    notifyListeners();
  }

  void markBillPaid(String billId, {DateTime? targetMonth}) {
    final m = targetMonth ?? _month;
    final key = BillItem.monthKey(m);
    final index = _bills.indexWhere((b) => b.id == billId);
    if (index < 0) return;
    final current = _bills[index];
    if (current.paidMonthKeys.contains(key)) return;
    _bills[index] = current.copyWith(
      paidMonthKeys: {...current.paidMonthKeys, key},
    );
    _persistLocalBills();
    notifyListeners();
  }

  void unmarkBillPaid(String billId, {DateTime? targetMonth}) {
    final m = targetMonth ?? _month;
    final key = BillItem.monthKey(m);
    final index = _bills.indexWhere((b) => b.id == billId);
    if (index < 0) return;
    final current = _bills[index];
    if (!current.paidMonthKeys.contains(key)) return;
    final nextKeys = Set<String>.from(current.paidMonthKeys)..remove(key);
    _bills[index] = current.copyWith(paidMonthKeys: nextKeys);
    _persistLocalBills();
    notifyListeners();
  }

  BillStatus billStatusFor(BillItem bill, {DateTime? now}) {
    if (bill.isPaidForMonth(_month)) return BillStatus.paid;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final due = bill.dueDateIn(_month);
    final diff = due.difference(todayDate).inDays;
    if (diff < 0) return BillStatus.overdue;
    if (diff <= 3) return BillStatus.dueSoon;
    return BillStatus.upcoming;
  }

  BillSummary get billSummary {
    var paidCount = 0;
    var totalMinor = 0;
    var paidMinor = 0;
    for (final bill in _bills) {
      totalMinor += bill.amount.minorUnits;
      if (bill.isPaidForMonth(_month)) {
        paidCount++;
        paidMinor += bill.amount.minorUnits;
      }
    }
    return BillSummary(
      totalCount: _bills.length,
      paidCount: paidCount,
      unpaidCount: _bills.length - paidCount,
      totalAmount: Money.fromMinorUnits(totalMinor),
      paidAmount: Money.fromMinorUnits(paidMinor),
      remainingAmount: Money.fromMinorUnits(totalMinor - paidMinor),
    );
  }

  List<BudgetModel> _computeBudgetsWithSpent(List<BudgetModel> raw) {
    if (_transactions.isEmpty) {
      return List<BudgetModel>.unmodifiable(raw);
    }
    return raw
        .map((b) => b.copyWith(spent: calculateSpent(category: b.category)))
        .toList(growable: false);
  }

  void _loadLocalCache() {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final rawBudgets = prefs.getString(budgetsStorageKey);
      if (rawBudgets != null && rawBudgets.isNotEmpty) {
        final decoded = jsonDecode(rawBudgets);
        if (decoded is List) {
          final parsed = <BudgetModel>[];
          for (final item in decoded.whereType<Map>()) {
            parsed.add(
              BudgetModel(
                id: item['id']?.toString() ?? '',
                category: item['category']?.toString() ?? '',
                limit: Money.fromMinorUnits(item['limitMinor'] as int),
                spent: Money.fromMinorUnits(item['spentMinor'] as int? ?? 0),
              ),
            );
          }
          _localRepository.replaceAll(parsed);
        }
      }

      final rawBills = prefs.getString(billsStorageKey);
      if (rawBills != null && rawBills.isNotEmpty) {
        final decoded = jsonDecode(rawBills);
        if (decoded is List) {
          _bills.clear();
          for (final item in decoded.whereType<Map>()) {
            final paid = (item['paidMonthKeys'] as List? ?? const [])
                .map((e) => e.toString())
                .toSet();
            _bills.add(
              BillItem(
                id: item['id']?.toString() ?? newBillId(),
                title: item['title']?.toString() ?? '',
                amount: Money.fromMinorUnits(item['amountMinor'] as int),
                dueDay: item['dueDay'] as int? ?? 1,
                category: item['category']?.toString() ?? 'Bills & Utilities',
                isRecurring: item['isRecurring'] != false,
                paidMonthKeys: paid,
              ),
            );
          }
        }
      }
    } catch (_) {
      // Ignore corrupt cache and keep defaults.
    }
  }

  void _persistLocalBudgets() {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final payload = jsonEncode(
        _localRepository
            .getAll()
            .map(
              (b) => <String, Object?>{
                'id': b.id,
                'category': b.category,
                'limitMinor': b.limit.minorUnits,
                'spentMinor': b.spent.minorUnits,
              },
            )
            .toList(),
      );
      prefs.setString(budgetsStorageKey, payload);
    } catch (_) {}
  }

  void _persistLocalBills() {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final payload = jsonEncode(
        _bills
            .map(
              (b) => <String, Object?>{
                'id': b.id,
                'title': b.title,
                'amountMinor': b.amount.minorUnits,
                'dueDay': b.dueDay,
                'category': b.category,
                'isRecurring': b.isRecurring,
                'paidMonthKeys': b.paidMonthKeys.toList(),
              },
            )
            .toList(),
      );
      prefs.setString(billsStorageKey, payload);
    } catch (_) {}
  }
}
