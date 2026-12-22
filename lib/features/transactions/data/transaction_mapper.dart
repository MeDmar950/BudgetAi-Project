import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';

import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

abstract final class TransactionMapper {
  static int minorUnitsFromMap(Object? value) {
    if (value is int) return value;
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw FormatException('Invalid bigint amount_minor: $value');
    }
    return parsed;
  }

  static Currency currencyFromCode(Object? value) {
    final code = value?.toString();
    if (code == 'EGP') return Currency.egp;
    throw UnsupportedError('Unsupported transaction currency: $code');
  }

  static TransactionType typeFromString(Object? value) {
    return switch (value?.toString()) {
      'income' => TransactionType.income,
      'expense' => TransactionType.expense,
      'transfer' => TransactionType.transfer,
      _ => throw FormatException('Invalid transaction type: $value'),
    };
  }

  static Transaction fromMap(Map<String, dynamic> row) {
    final type = typeFromString(row['type']);
    final currency = currencyFromCode(row['currency_code']);
    final occurredAt = DateTime.tryParse(row['occurred_at']?.toString() ?? '');
    if (occurredAt == null) {
      throw const FormatException('Invalid occurred_at timestamp');
    }

    final destination = row['destination_account_id']?.toString();
    return Transaction(
      id: row['id'].toString(),
      ownerId: row['owner_id'].toString(),
      amount: Money.fromMinorUnits(
        minorUnitsFromMap(row['amount_minor']),
        currency,
      ),
      type: type,
      accountId: row['account_id'].toString(),
      destinationAccountId: destination == null || destination.isEmpty
          ? null
          : destination,
      category: row['category']?.toString() ?? '',
      description: row['description']?.toString() ?? '',
      dateTime: occurredAt,
      isDraft: row['is_draft'] == true,
    );
  }

  static Map<String, dynamic> createPayload(Transaction transaction) {
    if (transaction.type == TransactionType.transfer) {
      throw ArgumentError('Use createTransfer for transfer transactions');
    }
    return {
      'account_id': transaction.accountId,
      'type': typeToString(transaction.type),
      'amount_minor': transaction.amount.minorUnits,
      'currency_code': transaction.amount.currency.code,
      'category': transaction.category,
      'description': transaction.description,
      'occurred_at': transaction.dateTime.toUtc().toIso8601String(),
      'is_draft': transaction.isDraft,
    };
  }

  static Map<String, dynamic> updatePayload(Transaction transaction) {
    return {
      'account_id': transaction.accountId,
      'destination_account_id': transaction.destinationAccountId,
      'type': typeToString(transaction.type),
      'amount_minor': transaction.amount.minorUnits,
      'currency_code': transaction.amount.currency.code,
      'category': transaction.category,
      'description': transaction.description,
      'occurred_at': transaction.dateTime.toUtc().toIso8601String(),
      'is_draft': transaction.isDraft,
    };
  }

  static String typeToString(TransactionType type) => switch (type) {
    TransactionType.income => 'income',
    TransactionType.expense => 'expense',
    TransactionType.transfer => 'transfer',
  };

  static TransactionAccountOption accountFromMap(Map<String, dynamic> row) {
    return TransactionAccountOption(
      id: row['id'].toString(),
      name: row['name']?.toString() ?? '',
      nameAr: row['name_ar']?.toString(),
      currencyCode: row['currency_code']?.toString() ?? 'EGP',
      isArchived: row['is_archived'] == true,
    );
  }
}
