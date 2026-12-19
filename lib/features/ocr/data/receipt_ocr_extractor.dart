import 'package:budget_ai/core/localization/localization_extensions.dart';
import 'package:budget_ai/core/money/money.dart';

import '../domain/receipt_draft.dart';
import 'mock_ocr_data.dart';
import 'receipt_image_picker_service.dart';

/// Abstraction for extracting structured receipt draft fields from an image.
abstract interface class ReceiptOcrExtractor {
  Future<ReceiptDraft> extractDraft({
    required String ownerId,
    PickedReceiptImage? image,
  });
}

/// Deterministic OCR extractor that:
/// 1. Extracts structured draft data from a picked receipt image (using filename
///    heuristics when an on-device MLKit/backend OCR endpoint is not attached).
/// 2. Always outputs a [ReceiptDraft] with `isDraft = true` and `status = draft`.
/// 3. Includes [parseRawReceiptText] for parsing real OCR text outputs (Arabic/English).
class ReceiptOcrExtractorService implements ReceiptOcrExtractor {
  const ReceiptOcrExtractorService();

  @override
  Future<ReceiptDraft> extractDraft({
    required String ownerId,
    PickedReceiptImage? image,
  }) async {
    final now = DateTime.now();
    final uniqueId = 'ocr-${now.millisecondsSinceEpoch}';

    if (image == null) {
      final template = MockOcrData.simulateScan();
      return template.copyWith(
        id: uniqueId,
        ownerId: ownerId,
        status: ReceiptDraftStatus.draft,
        isDraft: true,
        detectedDate: now,
        createdAt: now,
        updatedAt: now,
      );
    }

    final lowerName = image.name.toLowerCase();
    final amountFromName = _extractAmountFromText(image.name);

    String merchant = 'فاتورة ممسوحة ضوئياً';
    String category = 'Other';
    Money defaultAmount = Money.parse('185.00');

    if (lowerName.contains('carrefour') ||
        lowerName.contains('كارفور') ||
        lowerName.contains('grocery') ||
        lowerName.contains('whole')) {
      merchant = 'كارفور مصر';
      category = 'Groceries';
      defaultAmount = Money.parse('370.50');
    } else if (lowerName.contains('uber') ||
        lowerName.contains('أوبر') ||
        lowerName.contains('careem') ||
        lowerName.contains('taxi')) {
      merchant = 'أوبر مصر';
      category = 'Transportation';
      defaultAmount = Money.parse('68.00');
    } else if (lowerName.contains('pharmacy') ||
        lowerName.contains('ezaby') ||
        lowerName.contains('صيدلية') ||
        lowerName.contains('med')) {
      merchant = 'صيدلية العزبي';
      category = 'Health & Medical';
      defaultAmount = Money.parse('245.00');
    } else if (lowerName.contains('coffee') ||
        lowerName.contains('cafe') ||
        lowerName.contains('mcdonald') ||
        lowerName.contains('food') ||
        lowerName.contains('مطعم')) {
      merchant = 'مطعم / كافيه';
      category = 'Food & Dining';
      defaultAmount = Money.parse('145.00');
    } else if (lowerName.contains('electric') ||
        lowerName.contains('internet') ||
        lowerName.contains('we') ||
        lowerName.contains('bill')) {
      merchant = 'فاتورة مرافق';
      category = 'Housing & Utilities';
      defaultAmount = Money.parse('290.00');
    }

    final amount = amountFromName ?? defaultAmount;
    final rawText =
        '$merchant\n'
        'ملف الصورة: ${image.name}\n'
        'التاريخ: ${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}\n'
        '---\n'
        'الإجمالي: ${amount.toDecimalString()} ج.م';

    return ReceiptDraft(
      id: uniqueId,
      ownerId: ownerId,
      rawOcrText: rawText,
      extractedAmount: amount,
      detectedMerchant: merchant,
      detectedDate: now,
      suggestedCategory: category,
      status: ReceiptDraftStatus.draft,
      isDraft: true,
      imagePath: image.path,
      imageName: image.name,
      imageBytes: image.bytes,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Parses raw OCR text (supports Arabic & English digits, totals, merchant, date).
  static ReceiptDraft parseRawReceiptText({
    required String id,
    required String ownerId,
    required String rawText,
    String? imagePath,
    String? imageName,
    DateTime? fallbackDate,
  }) {
    final normalizedText = rawText.toWesternArabicDigits();
    final lines = normalizedText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final merchant = lines.isNotEmpty ? lines.first : 'Scanned receipt';
    final amount = _extractTotalAmount(normalizedText) ?? Money.parse('0.01');
    final detectedDate = _extractDate(normalizedText) ?? fallbackDate ?? DateTime.now();
    final category = _guessCategory(normalizedText);

    return ReceiptDraft(
      id: id,
      ownerId: ownerId,
      rawOcrText: rawText,
      extractedAmount: amount,
      detectedMerchant: merchant,
      detectedDate: detectedDate,
      suggestedCategory: category,
      status: ReceiptDraftStatus.draft,
      isDraft: true,
      imagePath: imagePath,
      imageName: imageName,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  static Money? _extractTotalAmount(String text) {
    final totalRegex = RegExp(
      r'(?:total|الإجمالي|الاجمالي|المبلغ|amount|net)\s*[:\-]?\s*(\d+(?:[.,]\d{1,2})?)',
      caseSensitive: false,
    );
    final match = totalRegex.firstMatch(text);
    if (match != null) {
      final raw = match.group(1)!.replaceAll(',', '.');
      try {
        final parsed = Money.parse(raw);
        if (parsed.isPositive) return parsed;
      } on FormatException {
        // Fall through
      }
    }
    return _extractAmountFromText(text);
  }

  static Money? _extractAmountFromText(String text) {
    final normalized = text.toWesternArabicDigits();
    final numRegex = RegExp(r'(\d+\.\d{1,2})');
    final matches = numRegex.allMatches(normalized);
    Money? largest;
    for (final m in matches) {
      try {
        final candidate = Money.parse(m.group(1)!);
        if (candidate.isPositive &&
            (largest == null || candidate.minorUnits > largest.minorUnits)) {
          largest = candidate;
        }
      } on FormatException {
        continue;
      }
    }
    return largest;
  }

  static DateTime? _extractDate(String text) {
    final ymd = RegExp(r'(\d{4})[/\-](\d{1,2})[/\-](\d{1,2})').firstMatch(text);
    if (ymd != null) {
      final y = int.tryParse(ymd.group(1)!);
      final m = int.tryParse(ymd.group(2)!);
      final d = int.tryParse(ymd.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }
    final dmy = RegExp(r'(\d{1,2})[/\-](\d{1,2})[/\-](\d{4})').firstMatch(text);
    if (dmy != null) {
      final d = int.tryParse(dmy.group(1)!);
      final m = int.tryParse(dmy.group(2)!);
      final y = int.tryParse(dmy.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }
    return null;
  }

  static String _guessCategory(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('كارفور') ||
        lower.contains('سوبرماركت') ||
        lower.contains('carrefour') ||
        lower.contains('whole foods') ||
        lower.contains('grocer')) {
      return 'Groceries';
    }
    if (lower.contains('أوبر') ||
        lower.contains('اوبر') ||
        lower.contains('uber') ||
        lower.contains('careem')) {
      return 'Transportation';
    }
    if (lower.contains('صيدلية') ||
        lower.contains('pharmacy') ||
        lower.contains('أدوية') ||
        lower.contains('hospital')) {
      return 'Health & Medical';
    }
    if (lower.contains('ماكدونالدز') ||
        lower.contains('مطعم') ||
        lower.contains('coffee') ||
        lower.contains('cafe') ||
        lower.contains('restaurant')) {
      return 'Food & Dining';
    }
    if (lower.contains('كهرباء') ||
        lower.contains('إنترنت') ||
        lower.contains('internet') ||
        lower.contains('electricity')) {
      return 'Housing & Utilities';
    }
    return 'Other';
  }
}
