import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:budget_ai/core/widgets/app_button.dart';
import 'package:budget_ai/core/theme/app_colors.dart';
import 'package:budget_ai/core/theme/app_spacing.dart';

void main() {
  group('AppButton', () {
    testWidgets('displays the label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('calls onPressed when tapped', (tester) async {
      var wasPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              onPressed: () {
                wasPressed = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Save'));

      expect(wasPressed, isTrue);
    });

    testWidgets('does not call onPressed when disabled', (tester) async {
      var wasPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              isDisabled: true,
              onPressed: () {
                wasPressed = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Save'));

      expect(wasPressed, isFalse);
    });

    testWidgets('shows loading indicator', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(label: 'Save', isLoading: true, onPressed: () {}),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save'), findsNothing);
    });
    testWidgets('does not respond to tap while loading', (tester) async {
      var wasPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              isLoading: true,
              onPressed: () {
                wasPressed = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byType(FilledButton));

      expect(wasPressed, isFalse);
    });
    testWidgets('displays icon with label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              icon: const Icon(Icons.save),
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.save), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('uses primary color for primary variant', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              variant: AppButtonVariant.primary,
              onPressed: () {},
            ),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      expect(button.style!.backgroundColor!.resolve({}), AppColors.primary);
    });
    testWidgets('has minimum height of 48', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      final size = tester.getSize(find.byType(FilledButton));

      expect(size.height, greaterThanOrEqualTo(48));
    });
    testWidgets('uses correct border radius', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      final shape = button.style!.shape!.resolve({}) as RoundedRectangleBorder;

      expect(shape.borderRadius, BorderRadius.circular(AppSpacing.radiusMd));
    });
    testWidgets('uses correct internal padding', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      expect(
        button.style!.padding!.resolve({}),
        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      );
    });
    testWidgets('uses elevated surface for secondary variant', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      expect(
        button.style!.backgroundColor!.resolve({}),
        AppColors.surfaceElevated,
      );
    });

    testWidgets('uses outline style for outline variant', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              variant: AppButtonVariant.outline,
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.byType(OutlinedButton), findsOneWidget);
    });
    testWidgets('uses primary color and width for outline border', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              label: 'Save',
              variant: AppButtonVariant.outline,
              onPressed: () {},
            ),
          ),
        ),
      );

      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));

      final border = button.style!.side!.resolve({})!;

      expect(border.color, AppColors.primary);
      expect(border.width, 1);
    });
    testWidgets('is disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppButton(label: 'Save', onPressed: null)),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));

      expect(button.onPressed, isNull);
    });
  });
}
