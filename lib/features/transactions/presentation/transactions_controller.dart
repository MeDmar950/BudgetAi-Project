import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

enum TransactionTypeFilter { all, income, expense, transfer }

/// Time window used by [AnalyticsScreen] for live cash-flow aggregations.
enum AnalyticsPeriod { week, month, threeMonths }

final class TransactionsController extends ChangeNotifier {
  TransactionsController({required this.repository, required this.ownerId}) {
    if (ownerId.isNotEmpty) {
      load();
    } else {
      _error = 'Signed out';
    }
  }

  final TransactionRepository repository;
  final String ownerId;
  StreamSubscription<List<Transaction>>? _subscription;
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  TransactionTypeFilter _typeFilter = TransactionTypeFilter.all;
  bool _isSubmitting = false;
  bool _disposed = false;

  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Returns transactions falling within [period] relative to [now].
  List<Transaction> inPeriod(AnalyticsPeriod period, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final days = switch (period) {
      AnalyticsPeriod.week => 7,
      AnalyticsPeriod.month => 30,
      AnalyticsPeriod.threeMonths => 90,
    };
    final cutoff = reference.subtract(Duration(days: days));
    return _transactions
        .where((tx) => !tx.dateTime.isBefore(cutoff))
        .toList(growable: false);
  }

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  TransactionTypeFilter get typeFilter => _typeFilter;
  bool get isSubmitting => _isSubmitting;

  List<Transaction> get filteredTransactions {
    final query = _searchQuery.trim().toLowerCase();
    return _transactions
        .where((transaction) {
          if (_typeFilter != TransactionTypeFilter.all) {
            final matches = switch (_typeFilter) {
              TransactionTypeFilter.income =>
                transaction.type == TransactionType.income,
              TransactionTypeFilter.expense =>
                transaction.type == TransactionType.expense,
              TransactionTypeFilter.transfer =>
                transaction.type == TransactionType.transfer,
              TransactionTypeFilter.all => true,
            };
            if (!matches) return false;
          }
          if (query.isEmpty) return true;
          return transaction.description.toLowerCase().contains(query) ||
              transaction.category.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setTypeFilter(TransactionTypeFilter value) {
    _typeFilter = value;
    notifyListeners();
  }

  Future<void> load() async {
    if (_disposed) return;
    if (ownerId.isEmpty) {
      _error = 'Signed out';
      if (!_disposed) notifyListeners();
      return;
    }
    _isLoading = true;
    _error = null;
    if (!_disposed) notifyListeners();
    try {
      _transactions = await repository.getTransactions(ownerId: ownerId);
      _startWatch();
    } catch (error) {
      _error = _safeError(error);
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> refresh() => load();

  void _startWatch() {
    _subscription?.cancel();
    _subscription = repository
        .watchTransactions(ownerId: ownerId)
        .listen(
          (transactions) {
            if (_disposed) return;
            _transactions = transactions;
            _error = null;
            notifyListeners();
          },
          onError: (Object error) {
            if (_disposed) return;
            _error = _safeError(error);
            notifyListeners();
          },
        );
  }

  Future<Transaction?> getById(String id) async {
    if (ownerId.isEmpty) return null;
    try {
      final transaction = await repository.getTransactionById(
        id: id,
        ownerId: ownerId,
      );
      if (transaction != null) {
        final index = _transactions.indexWhere((item) => item.id == id);
        if (index >= 0) {
          _transactions[index] = transaction;
        } else {
          _transactions = [transaction, ..._transactions];
        }
        notifyListeners();
      }
      return transaction;
    } catch (_) {
      rethrow;
    }
  }

  Future<bool> create(Transaction transaction) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    try {
      await repository.createTransaction(transaction);
      await refresh();
      return true;
    } catch (error) {
      _error = _safeError(error);
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> createTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required int amountMinor,
    required String category,
    required String description,
    required DateTime occurredAt,
    required String currencyCode,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    try {
      final transaction = await repository.createTransfer(
        ownerId: ownerId,
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: amountMinor,
        category: category,
        description: description,
        occurredAt: occurredAt,
        currencyCode: currencyCode,
      );
      _transactions = [transaction, ..._transactions];
      await refresh();
      return true;
    } catch (error) {
      _error = _safeError(error);
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> update(Transaction transaction) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    try {
      await repository.updateTransaction(transaction);
      await refresh();
      return true;
    } catch (error) {
      _error = _safeError(error);
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> delete(String id) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    try {
      await repository.deleteTransaction(id: id, ownerId: ownerId);
      _transactions = _transactions.where((item) => item.id != id).toList();
      notifyListeners();
      return true;
    } catch (error) {
      _error = _safeError(error);
      notifyListeners();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<TransactionAccountOption>> getAccountOptions() =>
      repository.getAccountOptions(ownerId: ownerId);

  String _safeError(Object error) {
    final message = error.toString();
    if (message.length > 180) return message.substring(0, 180);
    return message;
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
