import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/ocr/domain/receipt_draft.dart';

/// Mock OCR scan results simulating a real receipt scanner.
///
/// These are used to demonstrate the OCR -> Draft -> Confirm flow
/// without requiring a real camera or ML model.
abstract final class MockOcrData {
  static final List<ReceiptDraft> mockReceipts = [
    ReceiptDraft(
      id: 'ocr-001',
      ownerId: 'demo-user',
      rawOcrText:
          'كارفور مصر\n'
          'تاريخ: 2026/11/25\n'
          'خضار وفاكهة ... 85.50\n'
          'لحوم ودواجن ... 220.00\n'
          'منظفات ... 65.00\n'
          '---\n'
          'الإجمالي: 370.50 ج.م',
      extractedAmount: Money.parse('370.50'),
      detectedMerchant: 'كارفور مصر',
      detectedDate: DateTime(2026, 11, 25),
      suggestedCategory: 'Groceries',
    ),
    ReceiptDraft(
      id: 'ocr-002',
      ownerId: 'demo-user',
      rawOcrText:
          'أوبر مصر\n'
          'رحلة: المعادي -> وسط البلد\n'
          'التاريخ: 2026/11/27\n'
          'المبلغ: 48.00 ج.م',
      extractedAmount: Money.parse('48.00'),
      detectedMerchant: 'أوبر مصر',
      detectedDate: DateTime(2026, 11, 27),
      suggestedCategory: 'Transportation',
    ),
    ReceiptDraft(
      id: 'ocr-003',
      ownerId: 'demo-user',
      rawOcrText:
          'صيدلية العزبي\n'
          'أدوية وعلاج ... 155.00\n'
          'فيتامينات ... 90.00\n'
          '---\n'
          'الإجمالي: 245.00 ج.م',
      extractedAmount: Money.parse('245.00'),
      detectedMerchant: 'صيدلية العزبي',
      detectedDate: DateTime(2026, 11, 28),
      suggestedCategory: 'Health & Medical',
    ),
    ReceiptDraft(
      id: 'ocr-004',
      ownerId: 'demo-user',
      rawOcrText:
          'ماكدونالدز مصر\n'
          'بيج ماك ميل ... 120.00\n'
          'ناجتس 9 قطع ... 85.00\n'
          'مشروبات ... 35.00\n'
          '---\n'
          'الإجمالي: 240.00 ج.م',
      extractedAmount: Money.parse('240.00'),
      detectedMerchant: 'ماكدونالدز',
      detectedDate: DateTime(2026, 11, 29),
      suggestedCategory: 'Food & Dining',
    ),
  ];

  /// Simulates an OCR scan by returning a random mock receipt draft.
  static ReceiptDraft simulateScan() {
    final shuffled = List<ReceiptDraft>.from(mockReceipts)..shuffle();
    return shuffled.first;
  }
}
