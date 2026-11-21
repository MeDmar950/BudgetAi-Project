import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:budget_ai/core/widgets/app_card.dart';
import 'package:budget_ai/core/theme/app_colors.dart';
import 'package:budget_ai/core/theme/app_spacing.dart';

void main() {
  group('AppCard', () {
    testWidgets('displays its child', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Card Content'))),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
    });

    testWidgets('uses default background color', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Card'))),
        ),
      );

      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(Material),
        ),
      );

      expect(material.color, AppColors.surfaceCard);
    });

    testWidgets('uses default padding', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Card'))),
        ),
      );

      final ink = tester.widget<Ink>(
        find.descendant(of: find.byType(AppCard), matching: find.byType(Ink)),
      );

      expect(ink.padding, AppSpacing.cardPadding);
    });

    testWidgets('uses custom background color', (tester) async {
      const customColor = Colors.blue;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(backgroundColor: customColor, child: Text('Card')),
          ),
        ),
      );

      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(Material),
        ),
      );

      expect(material.color, customColor);
    });

    testWidgets('uses custom padding', (tester) async {
      const customPadding = EdgeInsets.all(24);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(padding: customPadding, child: Text('Card')),
          ),
        ),
      );

      final ink = tester.widget<Ink>(
        find.descendant(of: find.byType(AppCard), matching: find.byType(Ink)),
      );

      expect(ink.padding, customPadding);
    });

    testWidgets('uses custom border radius', (tester) async {
      const customRadius = 20.0;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(borderRadius: customRadius, child: Text('Card')),
          ),
        ),
      );

      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(AppCard),
          matching: find.byType(Material),
        ),
      );

      expect(material.borderRadius, BorderRadius.circular(customRadius));
    });

    testWidgets('displays custom border color', (tester) async {
      const customBorderColor = Colors.red;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(borderColor: customBorderColor, child: Text('Card')),
          ),
        ),
      );

      final ink = tester.widget<Ink>(
        find.descendant(of: find.byType(AppCard), matching: find.byType(Ink)),
      );

      final decoration = ink.decoration! as BoxDecoration;

      expect((decoration.border! as Border).top.color, customBorderColor);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              onTap: () {
                tapped = true;
              },
              child: const Text('Tap Me'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tap Me'));

      expect(tapped, isTrue);
    });

    testWidgets('does not call onTap when it is null', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppCard(child: const Text('Not Tappable'))),
        ),
      );

      await tester.tap(find.text('Not Tappable'));

      expect(tapped, isFalse);
    });
  });
}
