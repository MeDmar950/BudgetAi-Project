import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/core/theme/app_theme.dart';
import 'package:budget_ai/core/widgets/widgets.dart';
import 'package:budget_ai/features/ocr/data/mock_ocr_data.dart';
import 'package:budget_ai/features/ocr/presentation/draft_review_screen.dart';
import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:budget_ai/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Requirement 2.4 / 2.5 regression suite:
///
/// * the unified Loading / Empty / Error states (Error always offers Retry
///   when the failure is recoverable), localized in Arabic and English;
/// * every one of the 22 routed screens rendering without overflow on a
///   small phone (320x568) at an enlarged text scale, in both locales.
///
/// Overflow is reported as a test exception, so `takeException()` being null
/// after each pump is the assertion that no RenderFlex overflowed.
void main() {
  setUpAll(() async {
    // Load the real Cairo font. Without this, widget tests measure text
    // with the square-glyph test font, which is far wider than any real
    // device font and reports overflows that cannot happen on a phone.
    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Cairo-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
    await loader.load();
  });

  void useSmallScreen(WidgetTester tester, {double textScale = 1.3}) {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  Widget wrap(Widget child, {Locale locale = const Locale('ar')}) {
    return MaterialApp(
      locale: locale,
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
  }

  group('Unified state widgets', () {
    testWidgets('ErrorStateWidget shows localized Retry and fires onRetry '
        '(Arabic)', (tester) async {
      useSmallScreen(tester, textScale: 2);
      var retries = 0;

      await tester.pumpWidget(
        wrap(
          ErrorStateWidget(
            message: 'تعذّر تحميل بياناتك. تحقق من الاتصال وحاول مرة أخرى.',
            onRetry: () => retries++,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('حدث خطأ ما'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pump();
      expect(retries, 1);
    });

    testWidgets('ErrorStateWidget shows localized Retry (English)', (
      tester,
    ) async {
      useSmallScreen(tester, textScale: 2);

      await tester.pumpWidget(
        wrap(
          ErrorStateWidget(
            message:
                "We couldn't load your data. Check your connection and "
                'try again.',
            onRetry: () {},
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pump();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LoadingStateWidget defaults to localized message', (
      tester,
    ) async {
      useSmallScreen(tester);

      await tester.pumpWidget(wrap(const LoadingStateWidget()));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('جارٍ تحميل بياناتك...'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EmptyStateWidget action works on a small screen', (
      tester,
    ) async {
      useSmallScreen(tester, textScale: 2);
      var tapped = false;

      await tester.pumpWidget(
        wrap(
          EmptyStateWidget(
            icon: Icons.pie_chart_outline_rounded,
            title: 'لا توجد ميزانيات محددة بعد',
            subtitle: 'أضف أول ميزانية لبدء متابعة حدود الإنفاق الشهرية.',
            actionLabel: 'إضافة ميزانية',
            onActionPressed: () => tapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('إضافة ميزانية'));
      await tester.tap(find.text('إضافة ميزانية'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('State widgets are safe inline inside a ListView '
        '(unbounded height)', (tester) async {
      useSmallScreen(tester);

      await tester.pumpWidget(
        wrap(
          ListView(
            children: [
              const EmptyStateWidget(
                icon: Icons.receipt_long_outlined,
                title: 'لا توجد معاملات بعد',
                subtitle: 'جرّب تغيير الفلتر أو أضف معاملة جديدة',
              ),
              ErrorStateWidget(message: 'تعذّر تحميل بياناتك.', onRetry: () {}),
              const LoadingStateWidget(compact: true),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('All 22 routed screens: no overflow at 320x568, textScale 1.3', () {
    const routes = <String>[
      AppRoutes.splash,
      AppRoutes.onboarding,
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.forgotPassword,
      AppRoutes.accountsList,
      AppRoutes.createAccount,
      AppRoutes.transactionDetails,
      AppRoutes.addTransaction,
      AppRoutes.createBudget,
      AppRoutes.simpleBudgets,
      AppRoutes.billsTracker,
      AppRoutes.recurringBills,
      AppRoutes.ocrScan,
      AppRoutes.ocrDraftScanner,
      AppRoutes.aiChat,
      AppRoutes.importCsv,
      AppRoutes.accounts,
      AppRoutes.transactions,
      AppRoutes.budgets,
      AppRoutes.analytics,
      AppRoutes.settings,
    ];

    test('route list really covers 22 screens', () {
      expect(routes.length, 22);
      expect(routes.toSet().length, 22);
    });

    // One test per screen per locale, so a failure names the exact screen
    // and every other screen still runs.
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final route in routes) {
        testWidgets('$route renders cleanly in ${locale.languageCode}', (
          tester,
        ) async {
          useSmallScreen(tester);

          await tester.pumpWidget(
            BudgetAiApp(
              key: ValueKey('${locale.languageCode}-$route'),
              initialLocation: route,
              initialLocale: locale,
            ),
          );
          // Splash auto-navigates on a timer and shows a spinner, so it
          // cannot pumpAndSettle; a couple of frames still exercise layout.
          if (route == AppRoutes.splash) {
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 700));
          } else {
            await tester.pumpAndSettle();
          }

          // Also lay out content below the fold: lazy lists only build
          // items near the viewport, so jump every vertical scrollable to
          // its end and check again.
          for (final element in find.byType(Scrollable).evaluate()) {
            final state = (element as StatefulElement).state;
            if (state is ScrollableState &&
                state.axisDirection == AxisDirection.down &&
                state.position.hasContentDimensions) {
              state.position.jumpTo(state.position.maxScrollExtent);
            }
          }
          await tester.pump();
        });
      }
    }

    testWidgets('DraftReviewScreen (pushed from OCR) renders cleanly', (
      tester,
    ) async {
      useSmallScreen(tester);

      for (final locale in const [Locale('ar'), Locale('en')]) {
        await tester.pumpWidget(
          wrap(
            DraftReviewScreen(draft: MockOcrData.simulateScan()),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'DraftReviewScreen overflowed (${locale.languageCode})',
        );
      }
    });
  });
}
