import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'transaction_mapper.dart';

final class SupabaseTransactionsRepository implements TransactionRepository {
  SupabaseTransactionsRepository(this._client);

  final SupabaseClient _client;
  final Map<String, String> _transferRequestIds = {};

  void _ensureAuthenticated() {
    if (_client.auth.currentUser == null) {
      throw StateError('Authentication required');
    }
  }

  @override
  Future<List<Transaction>> getTransactions({required String ownerId}) async {
    _ensureAuthenticated();
    final rows = await _client
        .from('transactions')
        .select()
        .eq('owner_id', ownerId)
        .order('occurred_at', ascending: false);
    return (rows as List)
        .whereType<Map>()
        .map((row) => TransactionMapper.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  @override
  Stream<List<Transaction>> watchTransactions({required String ownerId}) async* {
    yield await getTransactions(ownerId: ownerId);
    yield* Stream.periodic(const Duration(seconds: 15)).asyncMap(
      (_) => getTransactions(ownerId: ownerId),
    );
  }

  @override
  Future<Transaction?> getTransactionById({
    required String id,
    required String ownerId,
  }) async {
    _ensureAuthenticated();
    final row = await _client
        .from('transactions')
        .select()
        .eq('id', id)
        .eq('owner_id', ownerId)
        .maybeSingle();
    return row == null
        ? null
        : TransactionMapper.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<List<TransactionAccountOption>> getAccountOptions({
    required String ownerId,
  }) async {
    _ensureAuthenticated();
    final rows = await _client
        .from('accounts')
        .select('id, name, name_ar, currency_code, is_archived')
        .eq('owner_id', ownerId)
        .eq('is_archived', false)
        .order('created_at');
    return (rows as List)
        .whereType<Map>()
        .map(
          (row) => TransactionMapper.accountFromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> createTransaction(Transaction transaction) async {
    _ensureAuthenticated();
    if (transaction.type == TransactionType.transfer) {
      throw ArgumentError('Use createTransfer for transfer transactions');
    }
    final row = await _client
        .from('transactions')
        .insert(TransactionMapper.createPayload(transaction))
        .select()
        .maybeSingle();
    if (row == null) {
      throw StateError('Transaction insert returned no row');
    }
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
    _ensureAuthenticated();
    if (_client.auth.currentUser?.id != ownerId) {
      throw StateError('Owner must match the authenticated Supabase user');
    }
    final requestKey =
        '$ownerId|$sourceAccountId|$destinationAccountId|$amountMinor|'
        '$category|$description|${occurredAt.toUtc().toIso8601String()}|$currencyCode';
    final requestId =
        _transferRequestIds.putIfAbsent(requestKey, _uuidV4);
    final row = await _client.rpc(
      'create_transfer',
      params: {
        'p_source_account_id': sourceAccountId,
        'p_destination_account_id': destinationAccountId,
        'p_amount_minor': amountMinor,
        'p_category': category,
        'p_description': description,
        'p_occurred_at': occurredAt.toUtc().toIso8601String(),
        'p_currency_code': currencyCode,
        'p_client_request_id': requestId,
      },
    );
    if (row is Map) {
      return TransactionMapper.fromMap(Map<String, dynamic>.from(row));
    }
    if (row is List && row.isNotEmpty && row.first is Map) {
      return TransactionMapper.fromMap(
        Map<String, dynamic>.from(row.first as Map),
      );
    }
    throw StateError('create_transfer returned no transaction row');
  }

  @override
  Future<void> updateTransaction(Transaction transaction) async {
    _ensureAuthenticated();
    final row = await _client
        .from('transactions')
        .update(TransactionMapper.updatePayload(transaction))
        .eq('id', transaction.id)
        .eq('owner_id', transaction.ownerId)
        .select('id')
        .maybeSingle();
    if (row == null) {
      throw StateError('Transaction not found or unauthorized');
    }
  }

  @override
  Future<void> deleteTransaction({
    required String id,
    required String ownerId,
  }) async {
    _ensureAuthenticated();
    final row = await _client
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('owner_id', ownerId)
        .select('id')
        .maybeSingle();
    if (row == null) {
      throw StateError('Transaction not found or unauthorized');
    }
  }

  String _uuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final chars = bytes.map(hex).join();
    return '${chars.substring(0, 8)}-${chars.substring(8, 12)}-'
        '${chars.substring(12, 16)}-${chars.substring(16, 20)}-${chars.substring(20)}';
  }
}
