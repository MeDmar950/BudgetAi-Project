import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/ocr/data/mock_ocr_data.dart';
import 'package:budget_ai/features/ocr/presentation/draft_review_screen.dart';
import 'package:budget_ai/features/ocr/presentation/ocr_scanner_screen.dart';
import 'package:budget_ai/features/recurring/presentation/recurring_bills_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  group('Dev 8: OCR Receipt Scanner & Draft Review', () {
    testWidgets(
      'OcrScannerScreen scans mock receipt and opens DraftReviewScreen',
      (tester) async {
        await tester.pumpWidget(_wrapWithApp(const OcrScannerScreen()));
        await tester.pumpAndSettle();

        expect(find.text('مسح فاتورة'), findsOneWidget);

        await tester.tap(find.text('مسح فاتورة'));
        await tester.pump();
        expect(find.text('جاري مسح الفاتورة...'), findsWidgets);

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(find.byType(DraftReviewScreen), findsOneWidget);
        expect(find.text('مراجعة وتأكيد المسودة'), findsOneWidget);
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

        // Edit amount field
        final amountField = find.byType(TextFormField).first;
        await tester.enterText(amountField, '425.00');
        await tester.pump();

        // Scroll to confirm button and tap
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

        // Open Add Bill dialog
        await tester.tap(find.text('إضافة فاتورة'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);

        // Enter bill name and amount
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
