import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../domain/receipt_draft.dart';

/// Hybrid repository for persisting OCR receipt drafts (`public.receipt_drafts`
/// on Supabase + `SharedPreferences` local storage fallback).
class ReceiptDraftRepository {
  ReceiptDraftRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _localStorageKey = 'budgetai_receipt_drafts_v1';

  final SharedPreferences? _prefs;
  final Map<String, Uint8List> _imageByteCache = {};

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Generates a valid UUID v4 so drafts work directly with Postgres `uuid` PKs.
  static String generateUuid() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
  }

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_prefs != null) return _prefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  bool _canUseSupabase(String ownerId) {
    if (!SupabaseConfig.isInitialized) return false;
    final authUid = Supabase.instance.client.auth.currentUser?.id;
    return authUid != null &&
        authUid == ownerId &&
        _uuidPattern.hasMatch(ownerId);
  }

  /// Fetches drafts for [ownerId] (defaults to pending `draft` items only).
  Future<List<ReceiptDraft>> getDrafts({
    required String ownerId,
    bool onlyPending = true,
  }) async {
    if (_canUseSupabase(ownerId)) {
      try {
        var query = Supabase.instance.client
            .from('receipt_drafts')
            .select()
            .eq('owner_id', ownerId);
        if (onlyPending) {
          query = query.eq('status', 'draft');
        }
        final rows = await query.order('created_at', ascending: false);
        return (rows as List)
            .whereType<Map>()
            .map((r) {
              final map = Map<String, dynamic>.from(r);
              return ReceiptDraft.fromRow(
                map,
                imageBytes: _imageByteCache[map['id']?.toString() ?? ''],
              );
            })
            .toList(growable: false);
      } catch (_) {
        // Fall through to local SharedPreferences cache.
      }
    }

    final local = await _readLocalRows();
    return local
        .where((r) => r['owner_id'] == ownerId)
        .where((r) => !onlyPending || r['status'] == 'draft')
        .map(
          (r) => ReceiptDraft.fromRow(
            r,
            imageBytes: _imageByteCache[r['id']?.toString() ?? ''],
          ),
        )
        .toList(growable: false);
  }

  /// Persists a newly scanned receipt strictly as a draft (`status = 'draft'`).
  Future<ReceiptDraft> saveDraft(ReceiptDraft draft) async {
    final safeId = _uuidPattern.hasMatch(draft.id) ? draft.id : generateUuid();
    final enforced = draft.copyWith(
      id: safeId,
      status: ReceiptDraftStatus.draft,
    );
    if (enforced.imageBytes != null) {
      _imageByteCache[enforced.id] = enforced.imageBytes!;
    }

    if (_canUseSupabase(enforced.ownerId)) {
      try {
        final row = enforced.toRow()..remove('image_name');
        await Supabase.instance.client
            .from('receipt_drafts')
            .upsert(row);
      } catch (_) {
        // Continue and mirror in local cache so offline scans are never lost.
      }
    }

    await _upsertLocalRow(enforced.toRow());
    return enforced;
  }

  /// Updates an existing draft status to `confirmed` and links its live [transactionId].
  Future<void> markConfirmed({
    required ReceiptDraft draft,
    required String transactionId,
    String? merchant,
    String? category,
  }) async {
    final updated = draft.copyWith(
      status: ReceiptDraftStatus.confirmed,
      detectedMerchant: merchant ?? draft.detectedMerchant,
      suggestedCategory: category ?? draft.suggestedCategory,
      linkedTransactionId: transactionId,
    );

    if (_canUseSupabase(draft.ownerId) && _uuidPattern.hasMatch(draft.id)) {
      try {
        final updatePayload = <String, dynamic>{
          'status': 'confirmed',
          'detected_merchant': ?merchant,
          'suggested_category': ?category,
          if (_uuidPattern.hasMatch(transactionId))
            'linked_transaction_id': transactionId,
        };
        try {
          await Supabase.instance.client
              .from('receipt_drafts')
              .update(updatePayload)
              .eq('id', draft.id)
              .eq('owner_id', draft.ownerId);
        } catch (_) {
          // Retry without linked_transaction_id in case FK differs.
          updatePayload.remove('linked_transaction_id');
          await Supabase.instance.client
              .from('receipt_drafts')
              .update(updatePayload)
              .eq('id', draft.id)
              .eq('owner_id', draft.ownerId);
        }
      } catch (_) {
        // Keep local state updated even if offline.
      }
    }

    await _upsertLocalRow(updated.toRow());
  }

  /// Marks a draft as `discarded` without affecting any transactions or balances.
  Future<void> markDiscarded({required ReceiptDraft draft}) async {
    final updated = draft.copyWith(status: ReceiptDraftStatus.discarded);
    if (_canUseSupabase(draft.ownerId) && _uuidPattern.hasMatch(draft.id)) {
      try {
        await Supabase.instance.client
            .from('receipt_drafts')
            .update({'status': 'discarded'})
            .eq('id', draft.id)
            .eq('owner_id', draft.ownerId);
      } catch (_) {}
    }
    await _upsertLocalRow(updated.toRow());
  }

  Future<List<Map<String, dynamic>>> _readLocalRows() async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return [];
    final raw = prefs.getString(_localStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _upsertLocalRow(Map<String, dynamic> row) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    final rows = await _readLocalRows();
    final idx = rows.indexWhere((r) => r['id'] == row['id']);
    if (idx >= 0) {
      rows[idx] = row;
    } else {
      rows.insert(0, row);
    }
    await prefs.setString(_localStorageKey, jsonEncode(rows));
  }
}
