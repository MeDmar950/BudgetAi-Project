import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/features/ai_assistant/presentation/ai_chat_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  testWidgets('AiChatScreen shows disclaimer and replies to user prompt', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const AiChatScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('المساعد استشاري فقط'), findsOneWidget);

    await tester.tap(find.text('ازاي أوفر أكتر؟'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.textContaining('50/30/20'), findsOneWidget);
  });

  testWidgets(
    'AiChatScreen enforces non-authoritative guardrail on transfers',
    (tester) async {
      await tester.pumpWidget(
        _wrap(const AiChatScreen(), locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Please transfer 500 EGP');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.textContaining('cannot execute transfers'), findsOneWidget);
    },
  );
}
