import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/widgets/money_display.dart';
import 'package:budget_ai/core/theme/app_colors.dart';

void main() {
  group('MoneyDisplay', () {
    testWidgets('displays positive money in English', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MoneyDisplay(money: Money.fromMinorUnits(1050))),
        ),
      );

      expect(find.text('EGP 10.50'), findsOneWidget);
    });

    testWidgets('displays negative money with minus sign', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(money: Money.fromMinorUnits(-2500)),
          ),
        ),
      );

      expect(find.text('-EGP 25.00'), findsOneWidget);
    });

    testWidgets('displays zero money', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MoneyDisplay(money: Money.zero())),
        ),
      );

      expect(find.text('EGP 0.00'), findsOneWidget);
    });

    testWidgets('supports Arabic locale', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(money: Money.fromMinorUnits(1050), locale: 'ar'),
          ),
        ),
      );

      expect(find.text('10.50 ج.م'), findsOneWidget);
    });

    testWidgets('shows plus sign for positive money when enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(
              money: Money.fromMinorUnits(1050),
              showSign: true,
            ),
          ),
        ),
      );

      expect(find.text('+EGP 10.50'), findsOneWidget);
    });

    testWidgets('shows minus sign when showSign is enabled', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(
              money: Money.fromMinorUnits(-1050),
              showSign: true,
            ),
          ),
        ),
      );

      expect(find.text('-EGP 10.50'), findsOneWidget);
    });

    testWidgets('uses income color for positive money', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: MoneyDisplay(money: Money.fromMinorUnits(1050))),
        ),
      );

      final text = tester.widget<Text>(find.byType(Text));

      expect(text.style!.color, AppColors.income);
    });

    testWidgets('uses expense color for negative money', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(money: Money.fromMinorUnits(-1050)),
          ),
        ),
      );

      final text = tester.widget<Text>(find.byType(Text));

      expect(text.style!.color, AppColors.expense);
    });

    testWidgets('supports custom color and text style', (tester) async {
      const customStyle = TextStyle(fontSize: 20);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MoneyDisplay(
              money: Money.fromMinorUnits(1050),
              color: Colors.blue,
              style: customStyle,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.byType(Text));

      expect(text.style!.color, Colors.blue);
      expect(text.style!.fontSize, 20);
      expect(text.textAlign, TextAlign.center);
    });
  });
}
