import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/money/money.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import '../presentation/transactions_screen.dart';

class MockAccountOption {
  const MockAccountOption({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;
}

class MockTransactionsRepository implements TransactionRepository {
  MockTransactionsRepository._() {
    _transactions.addAll(_seedTransactions);
  }

  static final MockTransactionsRepository instance =
      MockTransactionsRepository._();

  static const String storageKey = 'budgetai_transactions_v1';

  final List<Transaction> _transactions = [];
  final StreamController<List<Transaction>> _controller =
      StreamController<List<Transaction>>.broadcast();
  SharedPreferences? _prefs;

  /// Attaches [SharedPreferences] for durable local persistence across restarts.
  void attachLocalStorage(SharedPreferences prefs) {
    _prefs = prefs;
    try {
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        _persist();
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final loaded = <Transaction>[];
        for (final item in decoded.whereType<Map>()) {
          loaded.add(
            Transaction(
              id: item['id']?.toString() ?? '',
              ownerId: item['ownerId']?.toString() ?? 'mock-user',
              amount: Money.fromMinorUnits(item['amountMinor'] as int),
              type: TransactionType.values.firstWhere(
                (t) => t.name == item['type'],
                orElse: () => TransactionType.expense,
              ),
              accountId: item['accountId']?.toString() ?? 'acc-cib',
              destinationAccountId: item['destinationAccountId']?.toString(),
              category: item['category']?.toString() ?? 'Other',
              description: item['description']?.toString() ?? '',
              dateTime:
                  DateTime.tryParse(item['dateTime']?.toString() ?? '') ??
                  DateTime.now(),
              isDraft: item['isDraft'] == true,
            ),
          );
        }
        _transactions
          ..clear()
          ..addAll(loaded);
        _emit(persist: false);
      }
    } catch (_) {
      // Keep seed transactions if local cache is unreadable.
    }
  }

  void _persist() {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final payload = jsonEncode(
        _transactions
            .map(
              (t) => <String, Object?>{
                'id': t.id,
                'ownerId': t.ownerId,
                'amountMinor': t.amount.minorUnits,
                'type': t.type.name,
                'accountId': t.accountId,
                'destinationAccountId': t.destinationAccountId,
                'category': t.category,
                'description': t.description,
                'dateTime': t.dateTime.toIso8601String(),
                'isDraft': t.isDraft,
              },
            )
            .toList(),
      );
      prefs.setString(storageKey, payload);
    } catch (_) {}
  }

  static const accounts = <MockAccountOption>[
    MockAccountOption(
      id: 'acc-cib',
      nameEn: 'Chase Sapphire Reserve',
      nameAr: 'حساب البنك التجاري CIB',
    ),
    MockAccountOption(
      id: 'acc-savings',
      nameEn: 'Savings Vault',
      nameAr: 'خزنة الادخار',
    ),
    MockAccountOption(
      id: 'acc-cash',
      nameEn: 'Cash Wallet',
      nameAr: 'محفظة الكاش',
    ),
    MockAccountOption(
      id: 'acc-emergency',
      nameEn: 'Emergency Fund',
      nameAr: 'صندوق الطوارئ',
    ),
  ];

  List<Transaction> get _seedTransactions {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    return [
      Transaction(
        id: 'tx-1',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(145000),
        type: TransactionType.income,
        accountId: 'acc-cib',
        category: 'Freelance',
        description: 'Monthly freelance invoice',
        dateTime: DateTime(today.year, today.month, today.day, 9, 42),
      ),
      Transaction(
        id: 'tx-2',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(675),
        type: TransactionType.expense,
        accountId: 'acc-cib',
        category: 'Dining & Drinks',
        description: 'Morning latte',
        dateTime: DateTime(today.year, today.month, today.day, 8, 15),
      ),
      Transaction(
        id: 'tx-3',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(1840),
        type: TransactionType.expense,
        accountId: 'acc-cib',
        category: 'Transport',
        description: 'Commute to office',
        dateTime: DateTime(today.year, today.month, today.day, 7, 30),
      ),
      Transaction(
        id: 'tx-4',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(8420),
        type: TransactionType.expense,
        accountId: 'acc-cib',
        category: 'Groceries',
        description: 'Weekly groceries',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          18,
          15,
        ),
      ),
      Transaction(
        id: 'tx-5',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(1549),
        type: TransactionType.expense,
        accountId: 'acc-savings',
        category: 'Subscriptions',
        description: 'Monthly plan',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          11,
        ),
      ),
      Transaction(
        id: 'tx-6',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(4299),
        type: TransactionType.expense,
        accountId: 'acc-cib',
        category: 'Shopping',
        description: 'Desk accessories',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          9,
          20,
        ),
      ),
      Transaction(
        id: 'tx-7',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(145000),
        type: TransactionType.expense,
        accountId: 'acc-cib',
        category: 'Housing',
        description: 'Monthly rent',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          8,
        ),
      ),
      Transaction(
        id: 'tx-8',
        ownerId: 'mock-user',
        amount: const Money.fromMinorUnits(50000),
        type: TransactionType.transfer,
        accountId: 'acc-cash',
        destinationAccountId: 'acc-savings',
        category: 'Transfer',
        description: 'Internal savings allocation',
        dateTime: DateTime(
          yesterday.year,
          yesterday.month,
          yesterday.day,
          7,
          45,
        ),
      ),
    ];
  }

  MockAccountOption? accountById(String id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  void _emit({bool persist = true}) {
    if (persist) _persist();
    _controller.add(List<Transaction>.unmodifiable(_transactions));
  }

  List<Transaction> getCurrentTransactions({required String ownerId}) {
    return _transactions
        .where((item) => item.ownerId == ownerId)
        .toList(growable: false);
  }

  @override
  Stream<List<Transaction>> watchTransactions({
    required String ownerId,
  }) async* {
    yield getCurrentTransactions(ownerId: ownerId);
    yield* _controller.stream.map(
      (items) => items.where((item) => item.ownerId == ownerId).toList(),
    );
  }

  @override
  Future<List<Transaction>> getTransactions({required String ownerId}) async {
    return _transactions
        .where((item) => item.ownerId == ownerId)
        .toList(growable: false);
  }

  Future<Transaction?> getById(String id) async {
    for (final transaction in _transactions) {
      if (transaction.id == id) return transaction;
    }
    return null;
  }

  @override
  Future<Transaction?> getTransactionById({
    required String id,
    required String ownerId,
  }) async {
    for (final transaction in _transactions) {
      if (transaction.id == id && transaction.ownerId == ownerId) {
        return transaction;
      }
    }
    return null;
  }

  @override
  Future<List<TransactionAccountOption>> getAccountOptions({
    required String ownerId,
  }) async {
    return accounts
        .map(
          (account) => TransactionAccountOption(
            id: account.id,
            name: account.nameEn,
            nameAr: account.nameAr,
            currencyCode: 'EGP',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Transaction> createTransfer({
    required String ownerId,
    required String sourceAccountId,
    required String destinationAccountId,
    required int amountMinor,
    required String category,
    required String description,
    required DateTime occurredAt,
    required String currencyCode,
  }) async {
    final transaction = Transaction(
      id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
      ownerId: ownerId,
      amount: Money.fromMinorUnits(amountMinor),
      type: TransactionType.transfer,
      accountId: sourceAccountId,
      destinationAccountId: destinationAccountId,
      category: category,
      description: description,
      dateTime: occurredAt,
    );
    await createTransaction(transaction);
    return transaction;
  }

  @override
  Future<void> createTransaction(Transaction transaction) async {
    _transactions.insert(0, transaction);
    _emit();
  }

  @override
  Future<void> updateTransaction(Transaction transaction) async {
    final index = _transactions.indexWhere((item) => item.id == transaction.id);
    if (index == -1) {
      throw ArgumentError('Transaction not found');
    }
    _transactions[index] = transaction;
    _emit();
  }

  @override
  Future<void> deleteTransaction({
    required String id,
    required String ownerId,
  }) async {
    _transactions.removeWhere(
      (item) => item.id == id && item.ownerId == ownerId,
    );
    _emit();
  }

  LedgerTransactionView toLedgerView(Transaction tx) {
    final account = accountById(tx.accountId);
    final destination = tx.destinationAccountId == null
        ? null
        : accountById(tx.destinationAccountId!);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final txDate = DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
    final String groupKey;
    if (txDate == today) {
      groupKey = 'today';
    } else if (txDate == yesterday) {
      groupKey = 'yesterday';
    } else {
      groupKey =
          '${txDate.year}-${txDate.month.toString().padLeft(2, '0')}-${txDate.day.toString().padLeft(2, '0')}';
    }

    final categoryAr = switch (tx.category) {
      'Freelance' => 'عمل حر',
      'Salary' => 'راتب',
      'Dining & Drinks' => 'طعام ومشروبات',
      'Transport' => 'مواصلات',
      'Groceries' => 'بقالة',
      'Subscriptions' => 'اشتراكات',
      'Shopping' => 'تسوق',
      'Housing' => 'سكن',
      'Utilities' => 'مرافق',
      'Transfer' => 'تحويل',
      'Other' => 'أخرى',
      _ => tx.category,
    };

    final merchantAr = switch (tx.id) {
      'tx-1' => 'تحويل عمل حر (Stripe)',
      'tx-2' => 'كافيه بلو بوتل',
      'tx-3' => 'رحلة أوبر',
      'tx-4' => 'سوبرماركت كارفور',
      'tx-5' => 'اشتراك نتفليكس',
      'tx-6' => 'أمازون مصر',
      'tx-7' => 'إيجار الشقة',
      'tx-8' => 'تحويل إلى الادخار',
      _ => tx.description.isEmpty ? tx.category : tx.description,
    };
    final merchantEn = switch (tx.id) {
      'tx-1' => 'Stripe Payout',
      'tx-2' => 'Blue Bottle Coffee',
      'tx-3' => 'Uber Ride',
      'tx-4' => 'Whole Foods Market',
      'tx-5' => 'Netflix',
      'tx-6' => 'Amazon',
      'tx-7' => 'Rent Payment',
      'tx-8' => 'Transfer to Savings',
      _ => tx.description.isEmpty ? tx.category : tx.description,
    };

    final kind = switch (tx.type) {
      TransactionType.income => 'income',
      TransactionType.expense => 'expense',
      TransactionType.transfer => 'transfer',
    };
    final icon = switch (tx.type) {
      TransactionType.income => Icons.account_balance_wallet_outlined,
      TransactionType.expense => switch (tx.category) {
        'Dining & Drinks' => Icons.local_cafe_outlined,
        'Transport' => Icons.directions_car_outlined,
        'Groceries' => Icons.shopping_cart_outlined,
        'Subscriptions' => Icons.tv_rounded,
        'Shopping' => Icons.local_offer_outlined,
        'Housing' => Icons.home_outlined,
        _ => Icons.receipt_long_outlined,
      },
      TransactionType.transfer => Icons.swap_horiz_rounded,
    };

    final accountEn = tx.type == TransactionType.transfer
        ? '${account?.nameEn ?? tx.accountId} → ${destination?.nameEn ?? tx.destinationAccountId}'
        : account?.nameEn ?? tx.accountId;
    final accountAr = tx.type == TransactionType.transfer
        ? '${account?.nameAr ?? tx.accountId} ← ${destination?.nameAr ?? tx.destinationAccountId}'
        : account?.nameAr ?? tx.accountId;

    final timeEn =
        '${tx.dateTime.hour.toString().padLeft(2, '0')}:${tx.dateTime.minute.toString().padLeft(2, '0')}';
    final timeAr = timeEn;

    return LedgerTransactionView(
      id: tx.id,
      groupKey: groupKey,
      merchantEn: merchantEn,
      merchantAr: merchantAr,
      categoryEn: tx.category,
      categoryAr: categoryAr,
      accountEn: accountEn,
      accountAr: accountAr,
      timeEn: timeEn,
      timeAr: timeAr,
      dateFullEn:
          '${_monthEn(tx.dateTime.month)} ${tx.dateTime.day}, ${tx.dateTime.year} · $timeEn',
      dateFullAr:
          '${tx.dateTime.day} ${_monthAr(tx.dateTime.month)} ${tx.dateTime.year} · $timeAr',
      minorUnits: tx.amount.minorUnits,
      kind: kind,
      icon: icon,
      noteEn: tx.description,
      noteAr: tx.description,
      receiptFile: '${tx.id}.jpg',
      aiVerified: kind != 'transfer',
    );
  }

  static String _monthEn(int month) => const [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month];

  static String _monthAr(int month) => const [
    '',
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ][month];
}
