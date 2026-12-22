import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../domain/receipt_draft.dart';
import '../domain/receipt_drafts_repository.dart';

/// Maps between Supabase `public.receipt_drafts` rows and [ReceiptDraft].
abstract final class ReceiptDraftMapper {
  static ReceiptDraft fromRow(Map<String, dynamic> row) {
    final rawMinor = row['extracted_amount_minor'];
    final minorUnits = rawMinor == null
        ? 0
        : (rawMinor is int ? rawMinor : int.parse(rawMinor.toString()));

    return ReceiptDraft(
      id: row['id'].toString(),
      ownerId: row['owner_id'].toString(),
      rawOcrText: row['raw_ocr_text']?.toString() ?? '',
      extractedAmount: Money.fromMinorUnits(minorUnits, Currency.egp),
      detectedMerchant: row['detected_merchant']?.toString(),
      detectedDate:
          DateTime.tryParse(row['detected_date']?.toString() ?? '') ??
          DateTime.now(),
      suggestedCategory: row['suggested_category']?.toString(),
      status: statusFromString(row['status']?.toString()),
    );
  }

  static ReceiptDraftStatus statusFromString(String? value) => switch (value) {
    'confirmed' => ReceiptDraftStatus.confirmed,
    'discarded' => ReceiptDraftStatus.discarded,
    _ => ReceiptDraftStatus.draft,
  };

  static String statusToString(ReceiptDraftStatus status) => switch (status) {
    ReceiptDraftStatus.draft => 'draft',
    ReceiptDraftStatus.confirmed => 'confirmed',
    ReceiptDraftStatus.discarded => 'discarded',
  };
}

/// Supabase-backed implementation of [ReceiptDraftsRepository].
final class SupabaseReceiptDraftsRepository implements ReceiptDraftsRepository {
  SupabaseReceiptDraftsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ReceiptDraft>> getDrafts({
    required String ownerId,
    ReceiptDraftStatus? status,
  }) async {
    var query = _client.from('receipt_drafts').select().eq('owner_id', ownerId);
    if (status != null) {
      query = query.eq('status', ReceiptDraftMapper.statusToString(status));
    }
    final rows = await query.order('created_at', ascending: false);
    return (rows as List)
        .whereType<Map>()
        .map((r) => ReceiptDraftMapper.fromRow(Map<String, dynamic>.from(r)))
        .toList(growable: false);
  }

  @override
  Future<ReceiptDraft> createDraft({
    required String ownerId,
    required String rawOcrText,
    Money? extractedAmount,
    String? detectedMerchant,
    required DateTime detectedDate,
    String? suggestedCategory,
    String? receiptImagePath,
  }) async {
    final row = await _client
        .from('receipt_drafts')
        .insert({
          'owner_id': ownerId,
          'raw_ocr_text': rawOcrText,
          if (extractedAmount != null && extractedAmount.minorUnits > 0)
            'extracted_amount_minor': extractedAmount.minorUnits,
          'currency_code': extractedAmount?.currency.code ?? 'EGP',
          'detected_merchant': ?detectedMerchant,
          'detected_date': detectedDate.toUtc().toIso8601String(),
          'suggested_category': ?suggestedCategory,
          'receipt_image_path': ?receiptImagePath,
          'status': 'draft',
        })
        .select()
        .single();
    return ReceiptDraftMapper.fromRow(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> discardDraft({
    required String id,
    required String ownerId,
  }) async {
    await _client
        .from('receipt_drafts')
        .update({'status': 'discarded'})
        .eq('id', id)
        .eq('owner_id', ownerId);
  }

  @override
  Future<String> confirmDraft({
    required String draftId,
    required String accountId,
    required String category,
    required Money amount,
    String? description,
    DateTime? occurredAt,
  }) async {
    final result = await _client.rpc(
      'confirm_receipt_draft',
      params: {
        'p_draft_id': draftId,
        'p_account_id': accountId,
        'p_category': category.trim(),
        'p_amount_minor': amount.minorUnits,
        'p_description': ?description,
        if (occurredAt != null)
          'p_occurred_at': occurredAt.toUtc().toIso8601String(),
      },
    );
    final map = Map<String, dynamic>.from(result as Map);
    return map['id'].toString();
  }
}
