import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../transactions/domain/transaction.dart';
import '../data/mock_accounts_repository.dart';

/// Observable view of the user's accounts.
class AccountsController extends ChangeNotifier {
  AccountsController({required this.repository}) {
    repository.addListener(notifyListeners);
  }

  final MockAccountsRepository repository;

  /// Live balance of active accounts, derived by BalanceCalculator.
  Money totalBalance(Iterable<Transaction> transactions) =>
      repository.totalBalance(transactions);

  @override
  void dispose() {
    repository.removeListener(notifyListeners);
    super.dispose();
  }
}
