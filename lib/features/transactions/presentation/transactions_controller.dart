import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

/// Rolling time windows (ending today) used by analytics.
enum AnalyticsPeriod {
  week(7),
  month(30),
  quarter(90);

  const AnalyticsPeriod(this.days);
  final int days;
}

/// Live, observable view of a user's transactions.
class TransactionsController extends ChangeNotifier {
  TransactionsController({required this.repository, required this.ownerId}) {
    load();
  }

  final TransactionRepository repository;
  final String ownerId;
  StreamSubscription<List<Transaction>>? _subscription;

  List<Transaction> transactions = const [];
  bool isLoading = true;
  Object? error;

  /// Subscribes (or re-subscribes, on retry) to the repository.
  void load() {
    _subscription?.cancel();
    isLoading = true;
    error = null;
    notifyListeners();
    _subscription = repository
        .watchTransactions(ownerId: ownerId)
        .listen(
          (items) {
            transactions = items;
            isLoading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object e) {
            error = e;
            isLoading = false;
            notifyListeners();
          },
        );
  }

  /// Confirmed transactions dated within [period], counting today.
  List<Transaction> inPeriod(AnalyticsPeriod period, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(
      today.year,
      today.month,
      today.day - period.days + 1,
    );
    final end = DateTime(today.year, today.month, today.day + 1);
    return transactions
        .where(
          (tx) =>
              !tx.isDraft &&
              !tx.dateTime.isBefore(start) &&
              tx.dateTime.isBefore(end),
        )
        .toList();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
