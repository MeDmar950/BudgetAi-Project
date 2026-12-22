import '../../../core/money/money.dart';
import 'receipt_draft.dart';

/// Contract for isolated OCR receipt drafts and atomic confirmation.
abstract interface class ReceiptDraftsRepository {
  Future<List<ReceiptDraft>> getDrafts({
    required String ownerId,
    ReceiptDraftStatus? status,
  });

  Future<ReceiptDraft> createDraft({
    required String ownerId,
    required String rawOcrText,
    Money? extractedAmount,
    String? detectedMerchant,
    required DateTime detectedDate,
    String? suggestedCategory,
    String? receiptImagePath,
  });

  Future<void> discardDraft({required String id, required String ownerId});

  /// Confirms a draft atomically via `public.confirm_receipt_draft`.
  /// Returns the created (or idempotently matched) transaction ID.
  Future<String> confirmDraft({
    required String draftId,
    required String accountId,
    required String category,
    required Money amount,
    String? description,
    DateTime? occurredAt,
  });
}
