import 'dart:typed_data';

import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';

enum ReceiptDraftStatus { draft, confirmed, discarded }

/// Represents an OCR-extracted receipt draft persisted in `receipt_drafts`.
///
/// Invariant: OCR output is strictly stored with [isDraft] == `true` and never
/// alters user balances or reports until the user reviews, modifies, and
/// explicitly confirms it into a live [Transaction].
final class ReceiptDraft {
  final String id;
  final String ownerId;
  final String rawOcrText;
  final Money extractedAmount;
  final String? detectedMerchant;
  final DateTime detectedDate;
  final String? suggestedCategory;
  final ReceiptDraftStatus status;
  final bool isDraft;
  final String? imagePath;
  final String? imageName;
  final Uint8List? imageBytes;
  final String? linkedTransactionId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReceiptDraft({
    required this.id,
    required this.ownerId,
    required this.rawOcrText,
    required this.extractedAmount,
    this.detectedMerchant,
    required this.detectedDate,
    this.suggestedCategory,
    this.status = ReceiptDraftStatus.draft,
    this.isDraft = true,
    this.imagePath,
    this.imageName,
    this.imageBytes,
    this.linkedTransactionId,
    this.createdAt,
    this.updatedAt,
  });

  ReceiptDraft copyWith({
    String? id,
    String? ownerId,
    String? rawOcrText,
    Money? extractedAmount,
    String? detectedMerchant,
    DateTime? detectedDate,
    String? suggestedCategory,
    ReceiptDraftStatus? status,
    bool? isDraft,
    String? imagePath,
    String? imageName,
    Uint8List? imageBytes,
    String? linkedTransactionId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReceiptDraft(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      rawOcrText: rawOcrText ?? this.rawOcrText,
      extractedAmount: extractedAmount ?? this.extractedAmount,
      detectedMerchant: detectedMerchant ?? this.detectedMerchant,
      detectedDate: detectedDate ?? this.detectedDate,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      status: status ?? this.status,
      isDraft: isDraft ?? this.isDraft,
      imagePath: imagePath ?? this.imagePath,
      imageName: imageName ?? this.imageName,
      imageBytes: imageBytes ?? this.imageBytes,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts a confirmed draft into a live financial transaction (`isDraft = false`).
  ///
  /// Throws [StateError] if draft is not confirmed or still flagged as draft.
  Transaction toTransaction({
    required String accountId,
    required String confirmedCategory,
    required Money confirmedAmount,
    String? transactionId,
    String? merchantOverride,
  }) {
    if (status != ReceiptDraftStatus.confirmed) {
      throw StateError(
        'Cannot convert unconfirmed OCR draft to a live transaction.',
      );
    }

    final resolvedMerchant =
        (merchantOverride != null && merchantOverride.trim().isNotEmpty)
        ? merchantOverride.trim()
        : (detectedMerchant ?? 'Scanned receipt');

    return Transaction(
      id: transactionId ?? id,
      ownerId: ownerId,
      amount: confirmedAmount,
      type: TransactionType.expense,
      accountId: accountId,
      category: confirmedCategory,
      merchant: resolvedMerchant,
      description: resolvedMerchant,
      dateTime: detectedDate,
      isDraft: false,
      aiVerified: true,
      receiptAttachment: imageName ?? imagePath,
    );
  }

  /// Converts the draft into an isolated draft transaction (`isDraft = true`).
  /// Guaranteed to be excluded from balances, budgets, and cash flow reports.
  Transaction toDraftTransaction({required String accountId}) {
    return Transaction(
      id: 'draft_$id',
      ownerId: ownerId,
      amount: extractedAmount,
      type: TransactionType.expense,
      accountId: accountId,
      category: suggestedCategory ?? 'Other',
      merchant: detectedMerchant ?? 'Scanned receipt',
      description: detectedMerchant ?? 'Scanned receipt',
      dateTime: detectedDate,
      isDraft: true,
      receiptAttachment: imageName ?? imagePath,
    );
  }

  /// Serializes this draft matching the `receipt_drafts` table schema.
  Map<String, dynamic> toMap() {
    final now = DateTime.now().toUtc();
    return {
      'id': id,
      'owner_id': ownerId,
      'raw_ocr_text': rawOcrText,
      'extracted_amount_minor': extractedAmount.minorUnits,
      'currency_code': extractedAmount.currency.code,
      'detected_merchant': detectedMerchant,
      'detected_date': detectedDate.toUtc().toIso8601String(),
      'suggested_category': suggestedCategory,
      'status': status.name,
      'is_draft': isDraft,
      'image_path': imagePath,
      'image_name': imageName,
      'linked_transaction_id': linkedTransactionId,
      'created_at': (createdAt ?? now).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? now).toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a [ReceiptDraft] from a `receipt_drafts` row map.
  factory ReceiptDraft.fromMap(
    Map<String, dynamic> map, {
    Uint8List? imageBytes,
  }) {
    final statusName = map['status'] as String? ?? 'draft';
    final status = ReceiptDraftStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => ReceiptDraftStatus.draft,
    );
    final currencyCode = map['currency_code'] as String? ?? 'EGP';
    final currency = Currency(
      code: currencyCode,
      symbolEn: currencyCode,
      symbolAr: currencyCode == 'EGP' ? 'ج.م' : currencyCode,
    );
    return ReceiptDraft(
      id: map['id'] as String,
      ownerId: map['owner_id'] as String,
      rawOcrText: map['raw_ocr_text'] as String? ?? '',
      extractedAmount: Money.fromMinorUnits(
        map['extracted_amount_minor'] as int,
        currency,
      ),
      detectedMerchant: map['detected_merchant'] as String?,
      detectedDate: DateTime.parse(map['detected_date'] as String),
      suggestedCategory: map['suggested_category'] as String?,
      status: status,
      isDraft: map['is_draft'] as bool? ?? (status == ReceiptDraftStatus.draft),
      imagePath: map['image_path'] as String?,
      imageName: map['image_name'] as String?,
      imageBytes: imageBytes,
      linkedTransactionId: map['linked_transaction_id'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReceiptDraft &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
