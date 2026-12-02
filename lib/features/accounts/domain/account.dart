import 'package:budget_ai/core/money/money.dart';

/// Supported financial account channels in Egypt and BudgetAI.
enum AccountType { bank, cash, vodafoneCash, instaPay, savings, other }

/// Represents a user financial account (e.g. CIB Bank, Cash, Vodafone Cash, InstaPay).
final class Account {
  final String id;
  final String name;
  final String? nameAr;
  final AccountType type;
  final Money initialBalance;
  final String? subtitle;
  final String? subtitleAr;
  final bool includeInTotal;
  final bool isArchived;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.name,
    this.nameAr,
    this.type = AccountType.bank,
    required this.initialBalance,
    this.subtitle,
    this.subtitleAr,
    this.includeInTotal = true,
    this.isArchived = false,
    required this.createdAt,
  });

  /// Returns the localized display name based on active locale.
  String localizedName(bool isArabic) {
    if (isArabic && nameAr != null && nameAr!.trim().isNotEmpty) {
      return nameAr!;
    }
    return name;
  }

  /// Returns the localized subtitle/identifier (e.g. masked card or handle).
  String? localizedSubtitle(bool isArabic) {
    if (isArabic && subtitleAr != null && subtitleAr!.trim().isNotEmpty) {
      return subtitleAr;
    }
    return subtitle;
  }

  Account copyWith({
    String? id,
    String? name,
    String? nameAr,
    AccountType? type,
    Money? initialBalance,
    String? subtitle,
    String? subtitleAr,
    bool? includeInTotal,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      nameAr: nameAr ?? this.nameAr,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      subtitle: subtitle ?? this.subtitle,
      subtitleAr: subtitleAr ?? this.subtitleAr,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Account && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
