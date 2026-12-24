import 'dart:typed_data';

import 'package:budget_ai/core/di/app_dependencies.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/ocr/data/mock_ocr_data.dart';
import 'package:budget_ai/features/ocr/data/receipt_draft_repository_impl.dart';
import 'package:budget_ai/features/ocr/data/receipt_image_picker_service.dart';
import 'package:budget_ai/features/ocr/data/receipt_ocr_extractor.dart';
import 'package:budget_ai/features/ocr/domain/receipt_draft.dart';
import 'package:budget_ai/features/ocr/presentation/draft_review_screen.dart';
import 'package:budget_ai/features/ocr/presentation/ocr_scanner_screen.dart';
import 'package:budget_ai/features/ocr/presentation/receipt_scanner_screen.dart';
import 'package:budget_ai/features/recurring/presentation/recurring_bills_screen.dart';
import 'package:budget_ai/features/transactions/presentation/transactions_controller.dart';
import 'package:budget_ai/features/transactions/presentation/transactions_provider.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReceiptImagePicker implements ReceiptImagePicker {
  _FakeReceiptImagePicker(this.image);

  final PickedReceiptImage? image;
  final List<ImageSource> requestedSources = [];

  @override
  Future<PickedReceiptImage?> pickImage(ImageSource source) async {
    requestedSources.add(source);
    return image;
  }
}

Widget _wrapWithApp(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Dev 8: Real Camera OCR Receipt Scanner & Draft Review', () {
    testWidgets(
      'Tapping Scan Receipt without an image opens Camera and does not create a fake receipt if cancelled',
      (tester) async {
        final cancellingPicker = _FakeReceiptImagePicker(null);
        final draftRepo = ReceiptDraftRepository();

        await tester.pumpWidget(
          _wrapWithApp(
            OcrScannerScreen(
              imagePicker: cancellingPicker,
              draftRepository: draftRepo,
              scanDelay: Duration.zero,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('مسح فاتورة'), findsOneWidget);
        await tester.tap(find.text('مسح فاتورة'));
        await tester.pumpAndSettle();

        expect(cancellingPicker.requestedSources, [ImageSource.camera]);
        expect(find.byType(DraftReviewScreen), findsNothing);
        expect(await draftRepo.getDrafts(ownerId: 'mock-user'), isEmpty);
      },
    );

    testWidgets(
      'ReceiptScannerScreen captures via Camera, runs OCR, saves receipt_draft, and Confirm posts real Transaction',
      (tester) async {
        final deps = AppDependencies.defaults(
          initialLocale: const Locale('ar'),
        );
        final txController = TransactionsController(
          repository: deps.transactionsRepository,
          ownerId: 'mock-user',
        );
        addTearDown(() {
          txController.dispose();
          deps.dispose();
        });
        await txController.load();
        final countBefore = txController.transactions.length;

        final cameraPicker = _FakeReceiptImagePicker(
          PickedReceiptImage(
            path: '/storage/emulated/0/DCIM/CAP_1001.jpg',
            name: 'CAP_1001.jpg',
            bytes: Uint8List.fromList(const [
              137,
              80,
              78,
              71,
              13,
              10,
              26,
              10,
              0,
              0,
              0,
              13,
              73,
              72,
              68,
              82,
              0,
              0,
              0,
              1,
              0,
              0,
              0,
              1,
              8,
              6,
              0,
              0,
              0,
              31,
              21,
              196,
              137,
              0,
              0,
              0,
              10,
              73,
              68,
              65,
              84,
              120,
              156,
              99,
              0,
              1,
              0,
              0,
              5,
              0,
              1,
              13,
              10,
              45,
              180,
              0,
              0,
              0,
              0,
              73,
              69,
              78,
              68,
              174,
              66,
              96,
              130,
            ]),
            source: ImageSource.camera,
          ),
        );
        final extractor = ReceiptOcrExtractorService(
          textRecognizer: (_) async => 'CARREFOUR EGYPT\nDate: 24/12/2026\nMilk 45.00\nGrand Total: 512.75 EGP',
        );
        final draftRepo = ReceiptDraftRepository();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: deps.accountsController),
              ChangeNotifierProvider.value(value: txController),
            ],
            child: TransactionsProvider(
              controller: txController,
              child: _wrapWithApp(
                ReceiptScannerScreen(
                  imagePicker: cameraPicker,
                  ocrExtractor: extractor,
                  draftRepository: draftRepo,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap primary Camera scan CTA
        await tester.scrollUntilVisible(
          find.text('تصوير الفاتورة بالكاميرا'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('تصوير الفاتورة بالكاميرا'));
        await tester.pumpAndSettle();

        expect(cameraPicker.requestedSources, [ImageSource.camera]);
        expect(find.text('CARREFOUR EGYPT'), findsOneWidget);
        expect(txController.transactions.length, countBefore);

        final drafts = await draftRepo.getDrafts(ownerId: 'mock-user');
        expect(drafts, hasLength(1));
        expect(drafts.first.status, ReceiptDraftStatus.draft);
        expect(drafts.first.extractedAmount, Money.parse('512.75'));

        // Open DraftReviewScreen and Confirm -> posts real Transaction
        await tester.scrollUntilVisible(
          find.text('مراجعة وتأكيد المعاملة'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('مراجعة وتأكيد المعاملة'));
        await tester.pumpAndSettle();

        expect(find.byType(DraftReviewScreen), findsOneWidget);
        final confirmButton = find.text('تأكيد وحفظ المعاملة');
        await tester.ensureVisible(confirmButton);
        await tester.tap(confirmButton);
        await tester.pumpAndSettle();

        expect(txController.transactions.length, countBefore + 1);
        expect(await draftRepo.getDrafts(ownerId: 'mock-user'), isEmpty);
      },
    );

    testWidgets(
      'DraftReviewScreen allows editing amount and confirms with SnackBar',
      (tester) async {
        final draft = MockOcrData.mockReceipts.first;

        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => DraftReviewScreen(draft: draft),
                        ),
                      );
                    },
                    child: const Text('Open Draft'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Draft'));
        await tester.pumpAndSettle();

        final amountField = find.byType(TextFormField).first;
        await tester.enterText(amountField, '425.00');
        await tester.pump();

        final confirmButton = find.text('تأكيد وحفظ المعاملة');
        await tester.ensureVisible(confirmButton);
        await tester.tap(confirmButton);
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('تم تأكيد المسودة'), findsOneWidget);
      },
    );
  });

  group('Dev 8: Recurring Bills & Subscriptions', () {
    testWidgets(
      'RecurringBillsScreen lists mock bills and adds a new bill via dialog',
      (tester) async {
        await tester.pumpWidget(_wrapWithApp(const RecurringBillsScreen()));
        await tester.pumpAndSettle();

        expect(find.text('إيجار الشقة'), findsOneWidget);
        expect(find.text('إنترنت WE'), findsOneWidget);
        expect(find.text('قسط السيارة'), findsOneWidget);

        await tester.tap(find.text('إضافة فاتورة'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'اشتراك Spotify');
        await tester.enterText(fields.at(1), '120');
        await tester.pump();

        await tester.tap(find.text('إضافة'));
        await tester.pumpAndSettle();

        expect(find.text('اشتراك Spotify'), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );
  });
}
