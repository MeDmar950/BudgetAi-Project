import 'dart:typed_data';

import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/state/budget_ai_controller.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/ocr/data/mock_ocr_data.dart';
import 'package:budget_ai/features/ocr/data/receipt_image_picker_service.dart';
import 'package:budget_ai/features/ocr/presentation/draft_review_screen.dart';
import 'package:budget_ai/features/ocr/presentation/ocr_scanner_screen.dart';
import 'package:budget_ai/features/recurring/presentation/recurring_bills_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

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

void main() {
  group('OCR Receipt Scanner & Draft Review Flows', () {
    testWidgets(
      'Tapping Scan Receipt without an image opens Camera and does not generate a random receipt when cancelled',
      (tester) async {
        final controller = BudgetAiController(
          referenceNow: DateTime(2026, 12, 24),
        );
        addTearDown(controller.dispose);

        final cancellingPicker = _FakeReceiptImagePicker(null);

        await tester.pumpWidget(
          BudgetAiScope(
            controller: controller,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: OcrScannerScreen(
                imagePicker: cancellingPicker,
                scanDelay: Duration.zero,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ماسح الفواتير'), findsOneWidget);
        expect(find.text('مسح فاتورة'), findsOneWidget);

        await tester.tap(find.text('مسح فاتورة'));
        await tester.pumpAndSettle();

        expect(cancellingPicker.requestedSources, [ImageSource.camera]);
        expect(find.text('مراجعة المسودة'), findsNothing);
        expect(controller.pendingReceiptDrafts, isEmpty);
      },
    );

    testWidgets(
      'Tapping Scan Receipt captures via Camera and opens DraftReviewScreen',
      (tester) async {
        final controller = BudgetAiController(
          referenceNow: DateTime(2026, 12, 24),
        );
        addTearDown(controller.dispose);

        final cameraPicker = _FakeReceiptImagePicker(
          const PickedReceiptImage(
            path: '/tmp/carrefour_375.50.png',
            name: 'carrefour_375.50.png',
            source: ImageSource.camera,
          ),
        );

        await tester.pumpWidget(
          BudgetAiScope(
            controller: controller,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: OcrScannerScreen(
                imagePicker: cameraPicker,
                scanDelay: Duration.zero,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('مسح فاتورة'));
        await tester.pumpAndSettle();

        expect(cameraPicker.requestedSources, [ImageSource.camera]);
        expect(find.text('مراجعة المسودة'), findsOneWidget);
        expect(find.text('تأكيد وحفظ'), findsOneWidget);
        expect(controller.pendingReceiptDrafts, hasLength(1));
      },
    );

    testWidgets(
      'Picking a receipt image saves draft (is_draft = true) and Confirm creates live Transaction',
      (tester) async {
        final controller = BudgetAiController(
          referenceNow: DateTime(2026, 12, 19),
        );
        addTearDown(controller.dispose);

        final txCountBefore = controller.transactions.length;
        final fakePicker = _FakeReceiptImagePicker(
          PickedReceiptImage(
            path: '/tmp/carrefour_375.50.png',
            name: 'carrefour_375.50.png',
            // Minimal valid 1x1 transparent PNG bytes
            bytes: Uint8List.fromList(const [
              137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0,
              0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0,
              10, 73, 68, 65, 84, 120, 156, 99, 0, 1, 0, 0, 5, 0, 1, 13, 10,
              45, 180, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
            ]),
            source: ImageSource.gallery,
          ),
        );

        await tester.pumpWidget(
          BudgetAiScope(
            controller: controller,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: OcrScannerScreen(
                imagePicker: fakePicker,
                scanDelay: Duration.zero,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Pick receipt from Gallery
        await tester.tap(find.text('اختيار من المعرض'));
        await tester.pumpAndSettle();
        expect(find.text('carrefour_375.50.png'), findsOneWidget);

        // Scan picked image -> saves to receipt_drafts with is_draft = true
        await tester.tap(find.text('مسح فاتورة'));
        await tester.pumpAndSettle();

        expect(find.text('مراجعة المسودة'), findsOneWidget);
        expect(controller.pendingReceiptDrafts, hasLength(1));
        expect(controller.pendingReceiptDrafts.first.isDraft, isTrue);
        expect(controller.transactions.length, txCountBefore);

        // Confirm draft -> posts real live Transaction (isDraft = false)
        await tester.scrollUntilVisible(
          find.text('تأكيد وحفظ'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('تأكيد وحفظ'));
        await tester.pumpAndSettle();

        expect(controller.pendingReceiptDrafts, isEmpty);
        expect(controller.receiptDrafts.first.isDraft, isFalse);
        expect(controller.transactions.length, txCountBefore + 1);
      },
    );

    testWidgets(
      'DraftReviewScreen allows editing amount and category then confirms with SnackBar',
      (tester) async {
        final draft = MockOcrData.mockReceipts.first;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DraftReviewScreen(draft: draft),
                        ),
                      );
                    },
                    child: const Text('Open Review'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Review'));
        await tester.pumpAndSettle();

        expect(find.text('مراجعة المسودة'), findsOneWidget);
        expect(find.textContaining('كارفور مصر'), findsWidgets);

        // Edit amount
        final amountField = find.byType(TextFormField);
        await tester.scrollUntilVisible(
          amountField,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(amountField, '425.75');

        // Scroll to and change category via DropdownButton
        final dropdown = find.byType(DropdownButton<String>);
        await tester.scrollUntilVisible(
          dropdown,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('طعام ومشروبات').last);
        await tester.pumpAndSettle();

        // Tap confirm
        await tester.scrollUntilVisible(
          find.text('تأكيد وحفظ'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('تأكيد وحفظ'));
        await tester.pumpAndSettle();

        // SnackBar should be shown with confirmed amount and category
        expect(
          find.textContaining('تم تأكيد الفاتورة وحفظها'),
          findsOneWidget,
        );
        expect(find.textContaining('425.75'), findsOneWidget);
        expect(find.textContaining('طعام ومشروبات'), findsOneWidget);
      },
    );
  });

  group('Recurring Bills & Subscriptions Flows', () {
    testWidgets(
      'RecurringBillsScreen renders ListView.builder and adds new bill via Dialog',
      (tester) async {
        await tester.pumpWidget(
          const BudgetAiApp(initialLocation: AppRoutes.recurringBills),
        );
        await tester.pumpAndSettle();

        expect(find.text('الفواتير المتكررة'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
        expect(find.text('إيجار الشقة'), findsOneWidget);
        expect(find.text('إنترنت WE'), findsOneWidget);
        expect(find.text('قسط السيارة'), findsOneWidget);

        // Open Add Recurring Bill Dialog
        await tester.tap(find.text('إضافة فاتورة'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);

        // Fill in bill name and amount
        final dialogFields = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(dialogFields.at(0), 'اشتراك Spotify');
        await tester.enterText(dialogFields.at(1), '120');

        // Submit dialog
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.widgetWithText(FilledButton, 'إضافة'),
          ),
        );
        await tester.pumpAndSettle();

        // New bill appears in list and SnackBar is displayed
        expect(find.text('اشتراك Spotify'), findsOneWidget);
        expect(
          find.text('تمت إضافة الفاتورة: اشتراك Spotify'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'RecurringBillsScreen supports Mark as Paid once per cycle, Edit, and Delete',
      (tester) async {
        final controller = BudgetAiController(
          referenceNow: DateTime(2026, 12, 19),
        );
        addTearDown(controller.dispose);

        final txCountBefore = controller.transactions.length;

        await tester.pumpWidget(
          BudgetAiScope(
            controller: controller,
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const RecurringBillsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap "تحديد كمدفوع" on the first bill (إيجار الشقة)
        await tester.tap(find.text('تحديد كمدفوع').first);
        await tester.pumpAndSettle();

        expect(controller.transactions.length, txCountBefore + 1);
        expect(find.textContaining('مدفوعة ('), findsOneWidget);

        // Edit first bill
        await tester.tap(find.byTooltip('تعديل').first);
        await tester.pumpAndSettle();

        final dialogFields = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(dialogFields.at(0), 'إيجار الشقة المحدث');
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.widgetWithText(FilledButton, 'حفظ'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('إيجار الشقة المحدث'), findsOneWidget);

        // Delete first bill with confirmation dialog
        await tester.tap(find.byTooltip('حذف').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('حذف').last);
        await tester.pumpAndSettle();
        expect(find.text('إيجار الشقة المحدث'), findsNothing);
      },
    );
  });
}
