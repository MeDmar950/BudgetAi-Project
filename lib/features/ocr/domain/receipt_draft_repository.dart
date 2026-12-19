import 'package:budget_ai/core/money/money.dart';

import 'receipt_draft.dart';

/// Persistence contract for OCR receipt drafts (`receipt_drafts` table).
///
/// Implementations must enforce:
/// 1. Owner isolation (`ownerId`).
/// 2. Newly saved OCR drafts always persist with `is_draft = true`.
/// 3. Confirming a draft transitions `is_draft = false` and records `linkedTransactionId`.
abstract interface class ReceiptDraftRepository {
  /// Watches drafts belonging to [ownerId].
  Stream<List<ReceiptDraft>> watchDrafts({required String ownerId});

  /// Fetches all drafts belonging to [ownerId].
  Future<List<ReceiptDraft>> getDrafts({required String ownerId});

  /// Fetches a single draft by [id] scoped to [ownerId].
  Future<ReceiptDraft?> getDraftById({
    required String id,
    required String ownerId,
  });

  /// Inserts or replaces a draft record in `receipt_drafts` with `is_draft = true`.
  Future<ReceiptDraft> saveDraft(ReceiptDraft draft);

  /// Updates mutable draft review fields before confirmation.
  Future<ReceiptDraft> updateDraft(ReceiptDraft draft);

  /// Marks a draft as confirmed (`is_draft = false`) and links the created transaction.
  Future<ReceiptDraft> markConfirmed({
    required String id,
    required String ownerId,
    required String transactionId,
    required Money confirmedAmount,
    required String confirmedCategory,
    String? confirmedMerchant,
  });

  /// Marks a draft as discarded (`is_draft = false`).
  Future<ReceiptDraft> markDiscarded({
    required String id,
    required String ownerId,
  });

  /// Deletes a draft record permanently.
  Future<void> deleteDraft({
    required String id,
    required String ownerId,
  });
}
