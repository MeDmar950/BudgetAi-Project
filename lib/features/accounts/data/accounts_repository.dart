import 'dart:async';
import 'dart:convert';

import '../../../core/money/money.dart';
import '../../transactions/domain/balance_calculator.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/account.dart';
import 'accounts_storage.dart';
import 'supabase_accounts_repository.dart';

/// Hybrid persistent accounts repository.
///
/// Uses [SupabaseAccountsRepository] when cloud sync is active and mirrors all
/// changes to [AccountsStorage] (`SharedPreferences`) for offline resilience
/// and instant local persistence across restarts.
class AccountsRepository {
  AccountsRepository({
    required this._storage,
    this._remoteRepository,
    List<Account>? seedAccounts,
    this._idGenerator,
    DateTime Function()? clock,
  }) : _seedAccounts = seedAccounts ?? defaultSeedAccounts(),
       _clock = clock ?? DateTime.now;

  final AccountsStorage _storage;
  final SupabaseAccountsRepository? _remoteRepository;
  final List<Account> _seedAccounts;
  final String Function()? _idGenerator;
  final DateTime Function() _clock;

  final StreamController<List<Account>> _controller =
      StreamController<List<Account>>.broadcast();

  List<Account> _accounts = const <Account>[];
  Future<void>? _loadFuture;
  bool _isLoaded = false;
  bool _isDisposed = false;
  int _idSequence = 0;

  bool get isLoaded => _isLoaded;

  /// Default accounts written on the very first launch only.
  static List<Account> defaultSeedAccounts() {
    final baseDate = DateTime(2026, 10, 1);
    return <Account>[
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

  /// Loads saved accounts once. Concurrent calls share the same operation.
  ///
  /// Corrupt saved data is reported and left untouched instead of being
  /// silently replaced with seed accounts.
  Future<void> load() {
    _throwIfDisposed();
    if (_isLoaded) return Future<void>.value();

    final existingLoad = _loadFuture;
    if (existingLoad != null) return existingLoad;

    final loadFuture = _load();
    _loadFuture = loadFuture;
    return loadFuture.whenComplete(() {
      if (identical(_loadFuture, loadFuture)) {
        _loadFuture = null;
      }
    });
  }

  /// Forces a fresh reload from remote Supabase (when configured) or local
  /// storage, bypassing the cached `_isLoaded` guard.
  Future<void> reload() {
    _throwIfDisposed();
    _isLoaded = false;
    _loadFuture = null;
    return load();
  }

  /// Clears in-memory accounts when signing out in cloud mode so the next
  /// authenticated user starts cleanly from Supabase.
  Future<void> clearForUnauthenticated() async {
    _throwIfDisposed();
    _accounts = const <Account>[];
    _isLoaded = false;
    _loadFuture = null;
    _emit();
  }

  Future<void> _load() async {
    final remote = _remoteRepository;
    if (remote != null) {
      try {
        final remoteAccounts = await remote.getAccounts(includeArchived: true);
        final snapshot = List<Account>.unmodifiable(remoteAccounts);
        await _persist(snapshot);
        _accounts = snapshot;
        _isLoaded = true;
        _emit();
        return;
      } catch (_) {
        // In cloud mode, never inject mock seed accounts. Keep empty until
        // authenticated or reloaded from Supabase.
        _accounts = const <Account>[];
        _isLoaded = false;
        _emit();
        return;
      }
    }

    final payload = await _storage.readAccounts();
    if (payload == null) {
      final seeds = List<Account>.unmodifiable(_seedAccounts);
      await _persist(seeds);
      _accounts = seeds;
    } else {
      _accounts = List<Account>.unmodifiable(_decode(payload));
    }
    _isLoaded = true;
    _emit();
  }

  /// Returns active accounts, or every account when [includeArchived] is true.
  List<Account> getAccounts({bool includeArchived = false}) {
    final filtered = includeArchived
        ? _accounts
        : _accounts.where((account) => !account.isArchived);
    return List<Account>.unmodifiable(filtered);
  }

  /// Returns archived accounts only.
  List<Account> getArchivedAccounts() {
    return List<Account>.unmodifiable(
      _accounts.where((account) => account.isArchived),
    );
  }

  /// Emits the current snapshot and then every persisted mutation.
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) async* {
    yield getAccounts(includeArchived: includeArchived);
    yield* _controller.stream.map(
      (items) => List<Account>.unmodifiable(
        includeArchived ? items : items.where((account) => !account.isArchived),
      ),
    );
  }

  Account? getById(String id) {
    for (final account in _accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  Future<Account> addAccount({
    required String name,
    String? nameAr,
    required AccountType type,
    required Money initialBalance,
    String? subtitle,
    String? subtitleAr,
    bool includeInTotal = true,
  }) async {
    await load();
    _validate(name: name, initialBalance: initialBalance);

    final trimmedName = name.trim();
    final trimmedSubtitle = _trimOrNull(subtitle);

    final remote = _remoteRepository;
    Account account;
    if (remote != null) {
      account = await remote.createAccount(
        name: trimmedName,
        nameAr: _trimOrNull(nameAr) ?? trimmedName,
        type: type,
        openingBalance: initialBalance,
        subtitle: trimmedSubtitle,
        subtitleAr: _trimOrNull(subtitleAr) ?? trimmedSubtitle,
        includeInTotal: includeInTotal,
      );
    } else {
      account = Account(
        id: _nextId(),
        name: trimmedName,
        nameAr: _trimOrNull(nameAr) ?? trimmedName,
        type: type,
        initialBalance: initialBalance,
        subtitle: trimmedSubtitle,
        subtitleAr: _trimOrNull(subtitleAr) ?? trimmedSubtitle,
        includeInTotal: includeInTotal,
        createdAt: _clock(),
      );
    }

    await _commit(<Account>[..._accounts, account]);
    return account;
  }

  Future<Account> updateAccount(Account updated) async {
    await load();
    _validate(name: updated.name, initialBalance: updated.initialBalance);

    final index = _accounts.indexWhere((account) => account.id == updated.id);
    if (index == -1) {
      throw ArgumentError('Account not found: ${updated.id}');
    }

    var normalized = updated.copyWith(
      name: updated.name.trim(),
      nameAr: _trimOrNull(updated.nameAr) ?? updated.name.trim(),
      subtitle: _trimOrNull(updated.subtitle),
      subtitleAr:
          _trimOrNull(updated.subtitleAr) ?? _trimOrNull(updated.subtitle),
    );
    final remote = _remoteRepository;
    if (remote != null) {
      normalized = await remote.updateAccount(normalized);
    }
    final next = <Account>[..._accounts];
    next[index] = normalized;
    await _commit(next);
    return normalized;
  }

  Future<Account> archiveAccount(String id) => _setArchived(id, true);

  Future<Account> unarchiveAccount(String id) => _setArchived(id, false);

  Future<Account> toggleArchive(String id) async {
    await load();
    final account = getById(id);
    if (account == null) {
      throw ArgumentError('Account not found: $id');
    }
    return _setArchived(id, !account.isArchived);
  }

  Future<Account> _setArchived(String id, bool isArchived) async {
    await load();
    final index = _accounts.indexWhere((account) => account.id == id);
    if (index == -1) {
      throw ArgumentError('Account not found: $id');
    }

    var updated = _accounts[index].copyWith(isArchived: isArchived);
    if (_accounts[index].isArchived == isArchived) return updated;

    final remote = _remoteRepository;
    if (remote != null) {
      updated = await remote.updateAccount(updated);
    }

    final next = <Account>[..._accounts];
    next[index] = updated;
    await _commit(next);
    return updated;
  }

  Future<void> deleteAccount(String id) async {
    await load();
    if (getById(id) == null) {
      throw ArgumentError('Account not found: $id');
    }
    final remote = _remoteRepository;
    if (remote != null) {
      await remote.deleteAccount(id);
    }
    await _commit(
      _accounts.where((account) => account.id != id).toList(growable: false),
    );
  }

  /// Live balance derived from the opening balance and current transactions.
  Money balanceForAccount(Account account, Iterable<Transaction> transactions) {
    return BalanceCalculator.calculateAccountBalance(
      account: account,
      transactions: transactions,
    );
  }

  /// Live total for active accounts marked [Account.includeInTotal].
  Money totalBalance(Iterable<Transaction> transactions) {
    final included = getAccounts().where((account) => account.includeInTotal);
    return BalanceCalculator.calculateTotalNetWorth(
      accounts: included,
      transactions: transactions,
    );
  }

  Future<void> _commit(List<Account> nextAccounts) async {
    _throwIfDisposed();
    final snapshot = List<Account>.unmodifiable(nextAccounts);
    if (_remoteRepository != null) {
      // Remote Supabase is the source of truth; mirror to local cache without
      // failing the save if browser/device local storage is unavailable.
      try {
        await _persist(snapshot);
      } catch (_) {}
    } else {
      // Local-only mode: persist first so failed storage leaves UI unchanged.
      await _persist(snapshot);
    }
    _accounts = snapshot;
    _emit();
  }

  Future<void> _persist(List<Account> accounts) {
    final payload = jsonEncode(<String, Object?>{
      'version': 1,
      'accounts': accounts.map((account) => account.toJson()).toList(),
    });
    return _storage.writeAccounts(payload);
  }

  List<Account> _decode(String payload) {
    final decoded = jsonDecode(payload);
    final Object? rawAccounts;
    if (decoded is Map<String, dynamic>) {
      rawAccounts = decoded['accounts'];
    } else {
      // Accept a plain list as a tolerant migration path.
      rawAccounts = decoded;
    }
    if (rawAccounts is! List) {
      throw const FormatException('Stored accounts payload is invalid.');
    }

    final accounts = <Account>[];
    final ids = <String>{};
    for (final rawAccount in rawAccounts) {
      if (rawAccount is! Map) {
        throw const FormatException('Stored account entry is invalid.');
      }
      final account = Account.fromJson(
        rawAccount.map((key, value) => MapEntry('$key', value)),
      );
      _validate(name: account.name, initialBalance: account.initialBalance);
      if (!ids.add(account.id)) {
        throw FormatException('Duplicate stored account id: ${account.id}');
      }
      accounts.add(account);
    }
    return accounts;
  }

  String _nextId() {
    final generated = _idGenerator?.call().trim();
    if (generated != null &&
        generated.isNotEmpty &&
        getById(generated) == null) {
      return generated;
    }

    String id;
    do {
      _idSequence++;
      id =
          'acc-${_clock().microsecondsSinceEpoch.toRadixString(36)}-$_idSequence';
    } while (getById(id) != null);
    return id;
  }

  void _validate({required String name, required Money initialBalance}) {
    if (name.trim().isEmpty) {
      throw ArgumentError('Account name cannot be empty');
    }
    if (initialBalance.isNegative) {
      throw ArgumentError('Initial balance cannot be negative');
    }
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List<Account>.unmodifiable(_accounts));
    }
  }

  void _throwIfDisposed() {
    if (_isDisposed) {
      throw StateError('AccountsRepository has been disposed.');
    }
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _controller.close();
  }
}
