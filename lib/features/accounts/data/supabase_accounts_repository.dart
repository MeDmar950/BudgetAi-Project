import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../domain/account.dart';

final class SupabaseAccountsRepository {
  SupabaseAccountsRepository(this._client);

  final SupabaseClient _client;

  String get _ownerId {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Authentication required');
    return user.id;
  }

  Future<List<Account>> getAccounts({bool includeArchived = false}) async {
    final ownerId = _ownerId;
    var query = _client
        .from('accounts')
        .select()
        .eq('owner_id', ownerId);
    if (!includeArchived) query = query.eq('is_archived', false);
    final rows = await query.order('created_at');
    return (rows as List)
        .whereType<Map>()
        .map(
          (row) => _fromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList(growable: false);
  }

  Future<Account> createAccount({
    required String name,
    String? nameAr,
    required AccountType type,
    required Money openingBalance,
    String? subtitle,
    String? subtitleAr,
    required bool includeInTotal,
  }) async {
    final ownerId = _ownerId;
    if (openingBalance.currency != Currency.egp) {
      throw ArgumentError('Only EGP accounts are supported');
    }
    final trimmedName = name.trim();
    final trimmedNameAr = nameAr?.trim();
    final trimmedSubtitle = subtitle?.trim();
    final trimmedSubtitleAr = subtitleAr?.trim();
    final row = await _client
        .from('accounts')
        .insert({
          'owner_id': ownerId,
          'name': trimmedName,
          'name_ar': (trimmedNameAr != null && trimmedNameAr.isNotEmpty)
              ? trimmedNameAr
              : trimmedName,
          'type': _accountTypeToString(type),
          'opening_balance_minor': openingBalance.minorUnits,
          if (trimmedSubtitle != null && trimmedSubtitle.isNotEmpty)
            'subtitle': trimmedSubtitle,
          if (trimmedSubtitleAr != null && trimmedSubtitleAr.isNotEmpty)
            'subtitle_ar': trimmedSubtitleAr,
          'include_in_total': includeInTotal,
          'is_archived': false,
          'currency_code': 'EGP',
        })
        .select()
        .single();
    return _fromMap(Map<String, dynamic>.from(row));
  }

  Future<Account> updateAccount(Account account) async {
    final ownerId = _ownerId;
    final row = await _client
        .from('accounts')
        .update({
          'name': account.name,
          'name_ar': account.nameAr,
          'type': _accountTypeToString(account.type),
          'opening_balance_minor': account.initialBalance.minorUnits,
          'subtitle': account.subtitle,
          'subtitle_ar': account.subtitleAr,
          'include_in_total': account.includeInTotal,
          'is_archived': account.isArchived,
          'currency_code': 'EGP',
        })
        .eq('id', account.id)
        .eq('owner_id', ownerId)
        .select()
        .maybeSingle();
    if (row == null) throw StateError('Account not found or unauthorized');
    return _fromMap(Map<String, dynamic>.from(row));
  }

  Future<void> deleteAccount(String id) async {
    final ownerId = _ownerId;
    final row = await _client
        .from('accounts')
        .delete()
        .eq('id', id)
        .eq('owner_id', ownerId)
        .select('id')
        .maybeSingle();
    if (row == null) throw StateError('Account not found or unauthorized');
  }

  Account _fromMap(Map<String, dynamic> row) {
    final createdAt =
        DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.now();
    final minorUnits = row['opening_balance_minor'] is int
        ? row['opening_balance_minor'] as int
        : int.parse(row['opening_balance_minor'].toString());
    return Account(
      id: row['id'].toString(),
      name: row['name']?.toString() ?? '',
      nameAr: row['name_ar']?.toString(),
      type: _accountTypeFromString(row['type']?.toString()),
      initialBalance: Money.fromMinorUnits(minorUnits, Currency.egp),
      subtitle: row['subtitle']?.toString(),
      subtitleAr: row['subtitle_ar']?.toString(),
      includeInTotal: row['include_in_total'] != false,
      isArchived: row['is_archived'] == true,
      createdAt: createdAt,
    );
  }

  static String _accountTypeToString(AccountType type) => switch (type) {
    AccountType.bank => 'bank',
    AccountType.cash => 'cash',
    AccountType.vodafoneCash => 'vodafone_cash',
    AccountType.instaPay => 'instapay',
    AccountType.savings => 'savings',
    AccountType.other => 'other',
  };

  static AccountType _accountTypeFromString(String? type) => switch (type) {
    'cash' => AccountType.cash,
    'vodafone_cash' => AccountType.vodafoneCash,
    'instapay' => AccountType.instaPay,
    'savings' => AccountType.savings,
    'other' => AccountType.other,
    _ => AccountType.bank,
  };
}
