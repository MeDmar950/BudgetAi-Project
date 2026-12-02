import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/account.dart';

/// In-memory mock repository managing user accounts (CIB Bank, Cash,
/// Vodafone Cash, InstaPay) with reactive state updates and deterministic
/// integer minor-unit calculations.
class MockAccountsRepository extends ChangeNotifier {
  MockAccountsRepository._seeded() {
    _accounts.addAll(_buildSeedAccounts());
  }

  /// Creates an isolated seeded repository instance (useful for testing).
  MockAccountsRepository.seeded() : this._seeded();

  /// Shared singleton instance used across Dashboard and Accounts screens.
  static final MockAccountsRepository instance =
      MockAccountsRepository._seeded();

  final List<Account> _accounts = [];
  final StreamController<List<Account>> _controller =
      StreamController<List<Account>>.broadcast();
  int _nextId = 100;

  static List<Account> _buildSeedAccounts() {
    final baseDate = DateTime(2026, 10, 1);
    return [
      Account(
        id: 'acc-cib',
        name: 'CIB Bank',
        nameAr: 'بنك CIB',
        type: AccountType.bank,
        initialBalance: const Money.fromMinorUnits(1425000),
        subtitle: '••4821',
        subtitleAr: '••4821',
        createdAt: baseDate,
      ),
      Account(
        id: 'acc-cash',
        name: 'Cash',
        nameAr: 'كاش',
        type: AccountType.cash,
        initialBalance: const Money.fromMinorUnits(215000),
        subtitle: 'Cash Wallet',
        subtitleAr: 'محفظة الكاش',
        createdAt: baseDate.add(const Duration(hours: 1)),
      ),
      Account(
        id: 'acc-vodafone',
        name: 'Vodafone Cash',
        nameAr: 'فودافون كاش',
        type: AccountType.vodafoneCash,
        initialBalance: const Money.fromMinorUnits(345040),
        subtitle: '010••••4821',
        subtitleAr: '010••••4821',
        createdAt: baseDate.add(const Duration(hours: 2)),
      ),
      Account(
        id: 'acc-instapay',
        name: 'InstaPay',
        nameAr: 'إنستاباي',
        type: AccountType.instaPay,
        initialBalance: const Money.fromMinorUnits(500000),
        subtitle: 'menna@instapay',
        subtitleAr: 'menna@instapay',
        createdAt: baseDate.add(const Duration(hours: 3)),
      ),
      Account(
        id: 'acc-old-wallet',
        name: 'Old Vodafone Cash Wallet',
        nameAr: 'محفظة فودافون كاش قديمة',
        type: AccountType.vodafoneCash,
        initialBalance: const Money.zero(),
        isArchived: true,
        includeInTotal: false,
        createdAt: baseDate.subtract(const Duration(days: 60)),
      ),
    ];
  }

  /// Returns unmodifiable active accounts (or all when [includeArchived] is true).
  List<Account> getAccounts({bool includeArchived = false}) {
    final filtered = includeArchived
        ? _accounts
        : _accounts.where((account) => !account.isArchived);
    return List<Account>.unmodifiable(filtered);
  }

  /// Returns unmodifiable archived accounts.
  List<Account> getArchivedAccounts() {
    return List<Account>.unmodifiable(
      _accounts.where((account) => account.isArchived),
    );
  }

  /// Reactive stream emitting account snapshots on every mutation.
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) async* {
    yield getAccounts(includeArchived: includeArchived);
    yield* _controller.stream.map(
      (items) => List<Account>.unmodifiable(
        includeArchived ? items : items.where((a) => !a.isArchived),
      ),
    );
  }

  /// Finds an account by [id], or returns null.
  Account? getById(String id) {
    for (final account in _accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  /// Adds a new account and notifies listeners.
  Account addAccount({
    required String name,
    String? nameAr,
    required AccountType type,
    required Money initialBalance,
    String? subtitle,
    String? subtitleAr,
    bool includeInTotal = true,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Account name cannot be empty');
    }
    if (initialBalance.isNegative) {
      throw ArgumentError('Initial balance cannot be negative');
    }

    final account = Account(
      id: 'acc-${_nextId++}',
      name: trimmedName,
      nameAr: nameAr?.trim().isNotEmpty == true ? nameAr!.trim() : trimmedName,
      type: type,
      initialBalance: initialBalance,
      subtitle: subtitle?.trim().isNotEmpty == true ? subtitle!.trim() : null,
      subtitleAr: subtitleAr?.trim().isNotEmpty == true
          ? subtitleAr!.trim()
          : (subtitle?.trim().isNotEmpty == true ? subtitle!.trim() : null),
      includeInTotal: includeInTotal,
      createdAt: DateTime.now(),
    );

    _accounts.add(account);
    _emit();
    return account;
  }

  /// Updates an existing account and notifies listeners.
  Account updateAccount(Account updated) {
    final index = _accounts.indexWhere((account) => account.id == updated.id);
    if (index == -1) {
      throw ArgumentError('Account not found: ${updated.id}');
    }
    if (updated.name.trim().isEmpty) {
      throw ArgumentError('Account name cannot be empty');
    }
    if (updated.initialBalance.isNegative) {
      throw ArgumentError('Initial balance cannot be negative');
    }

    _accounts[index] = updated;
    _emit();
    return updated;
  }

  /// Archives or unarchives an account by [id].
  void toggleArchive(String id) {
    final index = _accounts.indexWhere((account) => account.id == id);
    if (index == -1) {
      throw ArgumentError('Account not found: $id');
    }
    final current = _accounts[index];
    _accounts[index] = current.copyWith(isArchived: !current.isArchived);
    _emit();
  }

  /// Deletes an account by [id] and notifies listeners.
  void deleteAccount(String id) {
    final before = _accounts.length;
    _accounts.removeWhere((account) => account.id == id);
    if (_accounts.length != before) {
      _emit();
    }
  }

  /// Computes the live balance for [account] using [BalanceCalculator].
  Money balanceForAccount(Account account, Iterable<Transaction> transactions) {
    return BalanceCalculator.calculateAccountBalance(
      account: account,
      transactions: transactions,
    );
  }

  /// Computes total net balance across all active accounts included in total.
  Money totalBalance(Iterable<Transaction> transactions) {
    final included = getAccounts().where((account) => account.includeInTotal);
    return BalanceCalculator.calculateTotalNetWorth(
      accounts: included,
      transactions: transactions,
    );
  }

  /// Restores seed accounts and resets ID sequence (primarily for testing).
  void reset() {
    _accounts
      ..clear()
      ..addAll(_buildSeedAccounts());
    _nextId = 100;
    _emit();
  }

  void _emit() {
    _controller.add(List<Account>.unmodifiable(_accounts));
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}
