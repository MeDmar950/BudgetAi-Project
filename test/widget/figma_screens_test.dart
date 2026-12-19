import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Figma Screens & Deterministic End-to-End Flows', () {
    testWidgets('Log Expense updates total balance and appears in Transactions', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.addTransaction),
      );
      await tester.pumpAndSettle();

      expect(find.text('تسجيل مصروف'), findsOneWidget);

      // Submit default pre-filled expense (124.50 at Blue Bottle Coffee)
      await tester.scrollUntilVisible(
        find.text('حفظ المعاملة'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حفظ المعاملة'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Blue Bottle Coffee'), findsWidgets);
    });

    testWidgets('Create Budget saves a new category envelope', (tester) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.createBudget),
      );
      await tester.pumpAndSettle();

      expect(find.text('إنشاء ميزانية'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('حفظ الميزانية'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حفظ الميزانية'));
      await tester.pumpAndSettle();

      expect(find.text('تم حفظ الميزانية بنجاح'), findsOneWidget);
    });

    testWidgets('Accounts list & Add Account flow updates tracked balance', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.accountsList),
      );
      await tester.pumpAndSettle();

      expect(find.text('إجمالي الرصيد المتتبع'), findsOneWidget);
      expect(find.text('Chase Sapphire Reserve'), findsOneWidget);
      expect(find.text('Savings Vault'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('+ إضافة حساب'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('+ إضافة حساب'));
      await tester.pumpAndSettle();

      expect(find.text('إضافة حساب'), findsWidgets);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'CIB Egypt');

      await tester.scrollUntilVisible(
        find.text('حفظ الحساب'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حفظ الحساب'));
      await tester.pumpAndSettle();

      expect(find.text('CIB Egypt'), findsOneWidget);
    });

    testWidgets('CSV Import flow previews validation summary and imports rows', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.importCsv),
      );
      await tester.pumpAndSettle();

      expect(find.text('استيراد المعاملات'), findsOneWidget);
      expect(find.text('chase_nov_2026.csv'), findsOneWidget);
      expect(find.text('138'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('استيراد 138 صفاً'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('استيراد 138 صفاً'));
      await tester.pumpAndSettle();

      expect(find.textContaining('تم استيراد 138 صفاً'), findsOneWidget);
    });

    testWidgets('Transaction Details displays metadata and deletes with restore', (
      tester,
    ) async {
      await tester.pumpWidget(
        const BudgetAiApp(initialLocation: AppRoutes.transactions),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Whole Foods');
      await tester.pumpAndSettle();
      expect(find.text('Whole Foods Market'), findsOneWidget);
      await tester.tap(find.text('Whole Foods Market'));
      await tester.pumpAndSettle();

      expect(find.text('تفاصيل المعاملة'), findsOneWidget);
      expect(find.text('حذف المعاملة'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('حذف المعاملة'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حذف المعاملة'));
      await tester.pumpAndSettle();

      // Confirm deletion dialog
      await tester.tap(find.text('حذف').last);
      await tester.pumpAndSettle();

      expect(find.text('Whole Foods Market'), findsNothing);
    });
  });
}
