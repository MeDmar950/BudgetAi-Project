import 'dart:typed_data';

import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';

enum ReceiptDraftStatus { draft, confirmed, discarded }

/// Parsed receipt line item extracted from OCR text.
final class ReceiptLineItem {
  final String label;
  final Money amount;

  const ReceiptLineItem({required this.label, required this.amount});
}

/// Represents an OCR-extracted receipt draft persisted in `public.receipt_drafts`.
///
/// Invariant: OCR output is strictly a draft and never alters user balances or
/// reports until the user reviews, modifies, and explicitly confirms it.
final class ReceiptDraft {
  final String id;
  final String ownerId;
  final String rawOcrText;
  final Money extractedAmount;
  final String? detectedMerchant;
  final DateTime detectedDate;
  final String? suggestedCategory;
  final ReceiptDraftStatus status;
  final String? imagePath;
  final String? imageName;
  final Uint8List? imageBytes;
  final String? linkedTransactionId;
  final List<ReceiptLineItem> lineItems;

  const ReceiptDraft({
    required this.id,
    required this.ownerId,
    required this.rawOcrText,
    required this.extractedAmount,
    this.detectedMerchant,
    required this.detectedDate,
    this.suggestedCategory,
    this.status = ReceiptDraftStatus.draft,
    this.imagePath,
    this.imageName,
    this.imageBytes,
    this.linkedTransactionId,
    this.lineItems = const [],
  });

  bool get isDraft => status == ReceiptDraftStatus.draft;

  ReceiptDraft copyWith({
    String? id,
    String? ownerId,
    String? rawOcrText,
    Money? extractedAmount,
    String? detectedMerchant,
    DateTime? detectedDate,
    String? suggestedCategory,
    ReceiptDraftStatus? status,
    String? imagePath,
    String? imageName,
    Uint8List? imageBytes,
    String? linkedTransactionId,
    List<ReceiptLineItem>? lineItems,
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
      imagePath: imagePath ?? this.imagePath,
      imageName: imageName ?? this.imageName,
      imageBytes: imageBytes ?? this.imageBytes,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
      lineItems: lineItems ?? this.lineItems,
    );
  }

  /// Converts a confirmed draft into a live financial transaction.
  /// Throws [StateError] if draft is not in confirmed state.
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
      description: resolvedMerchant,
      dateTime: detectedDate,
      isDraft: false,
    );
  }

  /// Serializes into a row compatible with `public.receipt_drafts` / SharedPreferences.
  Map<String, dynamic> toRow() {
    // DB constraint: extracted_amount_minor IS NULL OR extracted_amount_minor > 0
    final amountMinor = extractedAmount.isPositive
        ? extractedAmount.minorUnits
        : null;
    // DB constraint: receipt_image_path cannot start with http(s):// or be blank.
    final safePath =
        (imagePath != null &&
            imagePath!.trim().isNotEmpty &&
            !RegExp(r'^https?://', caseSensitive: false).hasMatch(imagePath!))
        ? imagePath!.trim()
        : null;

    return <String, dynamic>{
      'id': id,
      'owner_id': ownerId,
      'raw_ocr_text': rawOcrText,
      'extracted_amount_minor': amountMinor,
      'currency_code': extractedAmount.currency.code,
      'detected_merchant': detectedMerchant,
      'detected_date': detectedDate.toUtc().toIso8601String(),
      'suggested_category': suggestedCategory,
      'receipt_image_path': safePath,
      'image_name': imageName,
      'status': status.name,
      'linked_transaction_id': linkedTransactionId,
    };
  }

  factory ReceiptDraft.fromRow(
    Map<String, dynamic> row, {
    Uint8List? imageBytes,
  }) {
    final code = row['currency_code']?.toString() ?? 'EGP';
    final currency = code == 'EGP'
        ? Currency.egp
        : Currency(code: code, symbolEn: code, symbolAr: code);
    final rawMinor = row['extracted_amount_minor'];
    final minor = rawMinor is int
        ? rawMinor
        : int.tryParse(rawMinor?.toString() ?? '');
    final statusName = row['status']?.toString() ?? 'draft';
    final status = ReceiptDraftStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => ReceiptDraftStatus.draft,
    );

    return ReceiptDraft(
      id: row['id']?.toString() ?? '',
      ownerId: row['owner_id']?.toString() ?? '',
      rawOcrText: row['raw_ocr_text']?.toString() ?? '',
      extractedAmount: minor != null && minor > 0
          ? Money.fromMinorUnits(minor, currency)
          : Money.zero(currency),
      detectedMerchant: row['detected_merchant']?.toString(),
      detectedDate:
          DateTime.tryParse(row['detected_date']?.toString() ?? '') ??
          DateTime.now(),
      suggestedCategory: row['suggested_category']?.toString(),
      status: status,
      imagePath: row['receipt_image_path']?.toString(),
      imageName: row['image_name']?.toString(),
      imageBytes: imageBytes,
      linkedTransactionId: row['linked_transaction_id']?.toString(),
    );
  }
}
