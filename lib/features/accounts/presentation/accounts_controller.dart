import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../transactions/domain/transaction.dart';
import '../data/accounts_repository.dart';
import '../domain/account.dart';

/// Presentation state for saved accounts.
///
/// The controller owns loading/saving/error state and forwards every mutation
/// to [AccountsRepository]. Screens read this through Provider and therefore
/// rebuild together whenever an account is added, edited, archived, or
/// deleted.
class AccountsController extends ChangeNotifier {
  AccountsController(this._repository, {this._disposeRepository = true}) {
    _subscription = _repository
        .watchAccounts(includeArchived: true)
        .listen((_) => _notify());
  }

  final AccountsRepository _repository;
  final bool _disposeRepository;
  late final StreamSubscription<List<Account>> _subscription;

  bool _isLoading = false;
  bool _isSaving = false;
  Object? _error;
  bool _isDisposed = false;

  AccountsRepository get repository => _repository;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isLoaded => _repository.isLoaded;
  Object? get error => _error;
  bool get hasError => _error != null;

  List<Account> get accounts => _repository.getAccounts();
  List<Account> get archivedAccounts => _repository.getArchivedAccounts();
  List<Account> get allAccounts =>
      _repository.getAccounts(includeArchived: true);

  Account? accountById(String id) => _repository.getById(id);

  Money balanceForAccount(Account account, Iterable<Transaction> transactions) {
    return _repository.balanceForAccount(account, transactions);
  }

  Money totalBalance(Iterable<Transaction> transactions) {
    return _repository.totalBalance(transactions);
  }

  Future<bool> load() async {
    if (_isLoading) return _repository.isLoaded;
    _isLoading = true;
    _error = null;
    _notify();

    try {
      await _repository.load();
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Forces a fresh reload from remote Supabase (when configured) or storage.
  Future<bool> reload() async {
    _isLoading = true;
    _error = null;
    _notify();

    try {
      await _repository.reload();
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Clears in-memory accounts on sign-out in cloud mode.
  Future<void> clear() async {
    _error = null;
    await _repository.clearForUnauthenticated();
    _notify();
  }

  Future<Account?> addAccount({
    required String name,
    String? nameAr,
    required AccountType type,
    required Money initialBalance,
    String? subtitle,
    String? subtitleAr,
    bool includeInTotal = true,
  }) {
    return _runSave(
      () => _repository.addAccount(
        name: name,
        nameAr: nameAr,
        type: type,
        initialBalance: initialBalance,
        subtitle: subtitle,
        subtitleAr: subtitleAr,
        includeInTotal: includeInTotal,
      ),
    );
  }

  Future<Account?> updateAccount(Account account) {
    return _runSave(() => _repository.updateAccount(account));
  }

  Future<Account?> archiveAccount(String id) {
    return _runSave(() => _repository.archiveAccount(id));
  }

  Future<Account?> unarchiveAccount(String id) {
    return _runSave(() => _repository.unarchiveAccount(id));
  }

  Future<Account?> toggleArchive(String id) {
    return _runSave(() => _repository.toggleArchive(id));
  }

  Future<bool> deleteAccount(String id) async {
    final deleted = await _runSave(() async {
      await _repository.deleteAccount(id);
      return true;
    });
    return deleted ?? false;
  }

  Future<T?> _runSave<T>(Future<T> Function() action) async {
    if (_isSaving) return null;
    _isSaving = true;
    _error = null;
    _notify();

    try {
      return await action();
    } catch (error, stackTrace) {
      _error = error;
      if (kDebugMode) {
        debugPrint('AccountsController save error: $error\n$stackTrace');
      }
      return null;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription.cancel();
    if (_disposeRepository) {
      _repository.dispose();
    }
    super.dispose();
  }
}
