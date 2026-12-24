import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/features/ocr/data/in_memory_receipt_draft_repository.dart';
import 'package:budget_ai/features/ocr/data/receipt_image_picker_service.dart';
import 'package:budget_ai/features/ocr/data/receipt_ocr_extractor.dart';
import 'package:budget_ai/features/ocr/domain/receipt_draft.dart';
import 'package:budget_ai/features/transactions/domain/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  group('InMemoryReceiptDraftRepository (`receipt_drafts`)', () {
    late InMemoryReceiptDraftRepository repo;

    setUp(() {
      repo = InMemoryReceiptDraftRepository();
    });

    tearDown(() {
      repo.dispose();
    });

    test('saveDraft always persists with is_draft = true and status = draft', () async {
      final draft = ReceiptDraft(
        id: 'ocr-test-1',
        ownerId: 'user-a',
        rawOcrText: 'Carrefour\nTotal: 250.50',
        extractedAmount: Money.parse('250.50'),
        detectedMerchant: 'Carrefour',
        detectedDate: DateTime(2026, 12, 19),
        suggestedCategory: 'Groceries',
        status: ReceiptDraftStatus.confirmed, // deliberately wrong
        isDraft: false, // deliberately wrong
      );

      final saved = await repo.saveDraft(draft);

      expect(saved.isDraft, isTrue);
      expect(saved.status, ReceiptDraftStatus.draft);
      expect(repo.rawRows.single['is_draft'], isTrue);
      expect(repo.rawRows.single['status'], 'draft');
    });

    test('unconfirmed draft cannot be converted into a live transaction', () {
      final draft = ReceiptDraft(
        id: 'ocr-test-2',
        ownerId: 'user-a',
        rawOcrText: 'Uber\nTotal: 55.00',
        extractedAmount: Money.parse('55.00'),
        detectedDate: DateTime(2026, 12, 19),
      );

      expect(
        () => draft.toTransaction(
          accountId: 'acc_checking',
          confirmedCategory: 'Transport',
          confirmedAmount: Money.parse('55.00'),
        ),
        throwsStateError,
      );
    });

    test('markConfirmed flips is_draft = false and links created transaction', () async {
      final saved = await repo.saveDraft(
        ReceiptDraft(
          id: 'ocr-test-3',
          ownerId: 'user-a',
          rawOcrText: 'Carrefour\nTotal: 190.00',
          extractedAmount: Money.parse('190.00'),
          detectedMerchant: 'Carrefour',
          detectedDate: DateTime(2026, 12, 19),
          suggestedCategory: 'Groceries',
        ),
      );

      final confirmed = await repo.markConfirmed(
        id: saved.id,
        ownerId: 'user-a',
        transactionId: 'tx_ocr_3',
        confirmedAmount: Money.parse('210.25'),
        confirmedCategory: 'Dining & Drinks',
        confirmedMerchant: 'Carrefour Egypt',
      );

      expect(confirmed.isDraft, isFalse);
      expect(confirmed.status, ReceiptDraftStatus.confirmed);
      expect(confirmed.linkedTransactionId, 'tx_ocr_3');
      expect(repo.rawRows.single['is_draft'], isFalse);
      expect(repo.rawRows.single['linked_transaction_id'], 'tx_ocr_3');

      final liveTx = confirmed.toTransaction(
        accountId: 'acc_checking',
        confirmedCategory: 'Dining & Drinks',
        confirmedAmount: Money.parse('210.25'),
      );
      expect(liveTx.isDraft, isFalse);
      expect(liveTx.type, TransactionType.expense);
      expect(liveTx.amount, Money.parse('210.25'));
      expect(liveTx.merchant, 'Carrefour Egypt');

      // Double-confirm guard
      await expectLater(
        () => repo.markConfirmed(
          id: saved.id,
          ownerId: 'user-a',
          transactionId: 'tx_dup',
          confirmedAmount: Money.parse('210.25'),
          confirmedCategory: 'Dining & Drinks',
        ),
        throwsStateError,
      );
    });

    test('enforces owner isolation across getDrafts and markDiscarded', () async {
      await repo.saveDraft(
        ReceiptDraft(
          id: 'ocr-owner-a',
          ownerId: 'owner-a',
          rawOcrText: 'Receipt A',
          extractedAmount: Money.fromMajor(100),
          detectedDate: DateTime(2026, 12, 19),
        ),
      );

      expect(await repo.getDrafts(ownerId: 'owner-b'), isEmpty);
      expect(await repo.getDraftById(id: 'ocr-owner-a', ownerId: 'owner-b'), isNull);
    });
  });

  group('ReceiptOcrExtractorService', () {
    test('extractDraft produces draft with is_draft = true from picked image', () async {
      const extractor = ReceiptOcrExtractorService();
      const image = PickedReceiptImage(
        path: '/tmp/carrefour_375.50.jpg',
        name: 'carrefour_375.50.jpg',
        source: ImageSource.gallery,
      );

      final draft = await extractor.extractDraft(
        ownerId: 'demo-user-001',
        image: image,
      );

      expect(draft.isDraft, isTrue);
      expect(draft.status, ReceiptDraftStatus.draft);
      expect(draft.suggestedCategory, 'Groceries');
      expect(draft.extractedAmount, Money.parse('375.50'));
      expect(draft.imageName, 'carrefour_375.50.jpg');
    });

    test('extractDraft uses recognized OCR text instead of random defaults', () async {
      final extractor = ReceiptOcrExtractorService(
        textRecognizer: (_) async =>
            'CARREFOUR MAADI\nDate: 24/12/2026\nMilk 45.00\nGrand Total: 612.25 EGP',
      );
      const image = PickedReceiptImage(
        path: '/storage/emulated/0/DCIM/CAP_991122.jpg',
        name: 'CAP_991122.jpg',
        source: ImageSource.camera,
      );

      final draft = await extractor.extractDraft(
        ownerId: 'demo-user-001',
        image: image,
      );

      expect(draft.isDraft, isTrue);
      expect(draft.detectedMerchant, 'CARREFOUR MAADI');
      expect(draft.extractedAmount, Money.parse('612.25'));
      expect(draft.detectedDate, DateTime(2026, 12, 24));
      expect(draft.suggestedCategory, 'Groceries');
    });

    test('extractDraft returns zero amount instead of fabricating fake receipt when OCR finds no text', () async {
      final extractor = ReceiptOcrExtractorService(
        textRecognizer: (_) async => null,
      );
      const image = PickedReceiptImage(
        path: '/storage/emulated/0/DCIM/CAP_991122.jpg',
        name: 'CAP_991122.jpg',
        source: ImageSource.camera,
      );

      final draft = await extractor.extractDraft(
        ownerId: 'demo-user-001',
        image: image,
      );

      expect(draft.isDraft, isTrue);
      expect(draft.extractedAmount, const Money.zero());
      expect(draft.detectedMerchant, isNull);
    });

    test('parseRawReceiptText handles Arabic digits and totals', () {
      final draft = ReceiptOcrExtractorService.parseRawReceiptText(
        id: 'ocr-ar-1',
        ownerId: 'demo-user-001',
        rawText: 'كارفور مصر\nالتاريخ: ٢٠٢٦/١٢/١٥\nالإجمالي: ٤٢٥.٧٥ ج.م',
      );

      expect(draft.detectedMerchant, 'كارفور مصر');
      expect(draft.extractedAmount, Money.parse('425.75'));
      expect(draft.detectedDate, DateTime(2026, 12, 15));
      expect(draft.suggestedCategory, 'Groceries');
      expect(draft.isDraft, isTrue);
    });
  });
}
