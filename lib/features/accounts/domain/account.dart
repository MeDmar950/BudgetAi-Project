import 'package:budget_ai/core/money/currency.dart';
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
    Object? nameAr = _sentinel,
    AccountType? type,
    Money? initialBalance,
    Object? subtitle = _sentinel,
    Object? subtitleAr = _sentinel,
    bool? includeInTotal,
    bool? isArchived,
    DateTime? createdAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      nameAr: identical(nameAr, _sentinel) ? this.nameAr : nameAr as String?,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      subtitle: identical(subtitle, _sentinel)
          ? this.subtitle
          : subtitle as String?,
      subtitleAr: identical(subtitleAr, _sentinel)
          ? this.subtitleAr
          : subtitleAr as String?,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static const Object _sentinel = Object();

  /// Serializes this account using integer minor units for the balance.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'nameAr': nameAr,
      'type': type.name,
      'initialBalanceMinor': initialBalance.minorUnits,
      'currencyCode': initialBalance.currency.code,
      'subtitle': subtitle,
      'subtitleAr': subtitleAr,
      'includeInTotal': includeInTotal,
      'isArchived': isArchived,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Restores an account previously written by [toJson].
  factory Account.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final initialBalanceMinor = json['initialBalanceMinor'];
    final createdAt = DateTime.tryParse('${json['createdAt']}');

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Stored account is missing a valid id.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Stored account is missing a valid name.');
    }
    if (initialBalanceMinor is! int) {
      throw const FormatException(
        'Stored account balance must use integer minor units.',
      );
    }
    if (createdAt == null) {
      throw const FormatException('Stored account has an invalid createdAt.');
    }

    final currencyCode = json['currencyCode'];
    final currency = currencyCode == Currency.egp.code
        ? Currency.egp
        : Currency(
            code: currencyCode is String && currencyCode.trim().isNotEmpty
                ? currencyCode.trim()
                : Currency.egp.code,
            symbolEn: currencyCode is String && currencyCode.trim().isNotEmpty
                ? currencyCode.trim()
                : Currency.egp.symbolEn,
            symbolAr: Currency.egp.symbolAr,
          );

    return Account(
      id: id,
      name: name,
      nameAr: _optionalString(json['nameAr']),
      type: AccountType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => AccountType.other,
      ),
      initialBalance: Money.fromMinorUnits(initialBalanceMinor, currency),
      subtitle: _optionalString(json['subtitle']),
      subtitleAr: _optionalString(json['subtitleAr']),
      includeInTotal: json['includeInTotal'] != false,
      isArchived: json['isArchived'] == true,
      createdAt: createdAt,
    );
  }

  static String? _optionalString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Account && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
