import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:budget_ai/core/widgets/app_text_field.dart';
import 'package:budget_ai/core/theme/app_colors.dart';

void main() {
  group('AppTextField', () {
    testWidgets('displays label and hint text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppTextField(
              labelText: 'Email',
              hintText: 'Enter your email',
            ),
          ),
        ),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Enter your email'), findsOneWidget);
    });

    testWidgets('displays helper text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppTextField(helperText: 'Enter a valid email')),
        ),
      );

      expect(find.text('Enter a valid email'), findsOneWidget);
    });

    testWidgets('displays error text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppTextField(errorText: 'Invalid email')),
        ),
      );

      expect(find.text('Invalid email'), findsOneWidget);
    });

    testWidgets('uses custom controller', (tester) async {
      final controller = TextEditingController(text: 'Hello');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppTextField(controller: controller)),
        ),
      );

      expect(find.text('Hello'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('calls onChanged when text changes', (tester) async {
      String? changedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppTextField(
              onChanged: (value) {
                changedValue = value;
              },
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(EditableText), 'Budget');

      expect(changedValue, 'Budget');
    });

    testWidgets('uses custom keyboard type', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppTextField(keyboardType: TextInputType.emailAddress),
          ),
        ),
      );

      final editableText = tester.widget<EditableText>(
        find.byType(EditableText),
      );

      expect(editableText.keyboardType, TextInputType.emailAddress);
    });

    testWidgets('supports obscure text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppTextField(obscureText: true)),
        ),
      );

      final editableText = tester.widget<EditableText>(
        find.byType(EditableText),
      );

      expect(editableText.obscureText, isTrue);
    });

    testWidgets('can be disabled', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppTextField(enabled: false))),
      );

      final editableText = tester.widget<EditableText>(
        find.byType(EditableText),
      );

      expect(editableText.readOnly, isTrue);
    });

    testWidgets('can be read only', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppTextField(readOnly: true))),
      );

      final editableText = tester.widget<EditableText>(
        find.byType(EditableText),
      );

      expect(editableText.readOnly, isTrue);
    });

    testWidgets('displays prefix and suffix icons', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppTextField(
              prefixIcon: Icon(Icons.email),
              suffixIcon: Icon(Icons.visibility),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.email), findsOneWidget);
      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });

    testWidgets('uses design system fill color', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppTextField())),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));

      expect(textField.decoration!.fillColor, AppColors.surface);
      expect(textField.decoration!.filled, isTrue);
    });

    testWidgets('has an enabled border', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppTextField())),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));

      expect(textField.decoration!.enabledBorder, isA<OutlineInputBorder>());
    });
  });
}
