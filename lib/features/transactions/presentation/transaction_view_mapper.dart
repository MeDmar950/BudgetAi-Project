import 'package:flutter/material.dart';

import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'transactions_screen.dart';

LedgerTransactionView transactionToLedgerView(
  Transaction tx,
  List<TransactionAccountOption> accounts,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final txDate = DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
  final groupKey = txDate == today
      ? 'today'
      : txDate == yesterday
      ? 'yesterday'
      : '${txDate.year}-${txDate.month.toString().padLeft(2, '0')}-${txDate.day.toString().padLeft(2, '0')}';

  TransactionAccountOption? accountById(String id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  final source = accountById(tx.accountId);
  final destination = tx.destinationAccountId == null
      ? null
      : accountById(tx.destinationAccountId!);
  final accountEn = tx.type == TransactionType.transfer
      ? '${source?.name ?? tx.accountId} → ${destination?.name ?? tx.destinationAccountId}'
      : source?.name ?? tx.accountId;
  final accountAr = tx.type == TransactionType.transfer
      ? '${source?.localizedName(true) ?? tx.accountId} ← ${destination?.localizedName(true) ?? tx.destinationAccountId}'
      : source?.localizedName(true) ?? tx.accountId;

  final time =
      '${tx.dateTime.hour.toString().padLeft(2, '0')}:${tx.dateTime.minute.toString().padLeft(2, '0')}';
  final kind = switch (tx.type) {
    TransactionType.income => 'income',
    TransactionType.expense => 'expense',
    TransactionType.transfer => 'transfer',
  };
  final icon = switch (tx.type) {
    TransactionType.income => Icons.account_balance_wallet_outlined,
    TransactionType.expense => Icons.receipt_long_outlined,
    TransactionType.transfer => Icons.swap_horiz_rounded,
  };
  final merchant = tx.description.isEmpty ? tx.category : tx.description;
  const monthEn = [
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
  ];
  const monthAr = [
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
  ];

  return LedgerTransactionView(
    id: tx.id,
    groupKey: groupKey,
    merchantEn: merchant,
    merchantAr: merchant,
    categoryEn: tx.category,
    categoryAr: tx.category,
    accountEn: accountEn,
    accountAr: accountAr,
    timeEn: time,
    timeAr: time,
    dateFullEn:
        '${monthEn[tx.dateTime.month]} ${tx.dateTime.day}, ${tx.dateTime.year} · $time',
    dateFullAr:
        '${tx.dateTime.day} ${monthAr[tx.dateTime.month]} ${tx.dateTime.year} · $time',
    minorUnits: tx.amount.minorUnits,
    kind: kind,
    icon: icon,
    noteEn: tx.description,
    noteAr: tx.description,
    aiVerified: kind != 'transfer',
  );
}
