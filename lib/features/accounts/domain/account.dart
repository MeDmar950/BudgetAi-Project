import 'package:budget_ai/core/money/money.dart';

/// Account classification matching the Add Account & Accounts screens.
enum AccountType { cash, checking, savings, other }

/// Represents a user financial account (e.g. Checking, Savings Vault, Cash Wallet, Emergency Fund).
final class Account {
  final String id;
  final String name;
  final Money initialBalance;
  final DateTime createdAt;
  final AccountType type;
  final String? last4;
  final bool includeInTotal;
  final bool isArchived;

  const Account({
    required this.id,
    required this.name,
    required this.initialBalance,
    required this.createdAt,
    this.type = AccountType.checking,
    this.last4,
    this.includeInTotal = true,
    this.isArchived = false,
  });

  Account copyWith({
    String? id,
    String? name,
    Money? initialBalance,
    DateTime? createdAt,
    AccountType? type,
    String? last4,
    bool? includeInTotal,
    bool? isArchived,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      initialBalance: initialBalance ?? this.initialBalance,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
      last4: last4 ?? this.last4,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Account && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
