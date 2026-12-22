import 'dart:async';

import 'package:budget_ai/core/money/currency.dart';
import 'package:budget_ai/core/money/money.dart';
import 'package:budget_ai/core/routing/app_router.dart';
import 'package:budget_ai/core/routing/app_routes.dart';
import 'package:budget_ai/features/ai_assistant/data/supabase_ai_repository.dart';
import 'package:budget_ai/features/ai_assistant/domain/ai_repository.dart';
import 'package:budget_ai/features/auth/data/unconfigured_auth_repository.dart';
import 'package:budget_ai/features/auth/domain/auth_failure.dart';
import 'package:budget_ai/features/auth/domain/auth_repository.dart';
import 'package:budget_ai/features/auth/presentation/auth_controller.dart';
import 'package:budget_ai/features/budgets/data/supabase_budgets_repository.dart';
import 'package:budget_ai/features/budgets/domain/budget_model.dart';
import 'package:budget_ai/features/budgets/domain/budgets_repository.dart';
import 'package:budget_ai/features/ocr/data/supabase_receipt_drafts_repository.dart';
import 'package:budget_ai/features/ocr/domain/receipt_draft.dart';
import 'package:budget_ai/features/recurring/data/supabase_recurring_bills_repository.dart';
import 'package:budget_ai/features/recurring/domain/recurring_bill.dart';
import 'package:budget_ai/features/settings/data/supabase_profile_repository.dart';
import 'package:budget_ai/features/transactions/data/supabase_categories_repository.dart';
import 'package:budget_ai/features/transactions/domain/categories_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _OAuthFakeRepo implements AuthRepository {
  final _stream = StreamController<UserSession?>.broadcast();
  UserSession? _session;
  bool launchResult = true;
  Object? launchError;

  @override
  UserSession? get currentSession => _session;

  @override
  Stream<UserSession?> watchAuthState() => _stream.stream;

  void completeOAuth(UserSession session) {
    _session = session;
    _stream.add(session);
  }

  @override
  Future<bool> signInWithGoogle() async {
    if (launchError != null) throw launchError!;
    return launchResult;
  }

  @override
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) => throw UnimplementedError();

  @override
  Future<UserSession> verifyEmailOtp({
    required String email,
    required String token,
  }) => throw UnimplementedError();

  @override
  Future<void> resendSignUpConfirmation({required String email}) async {}

  @override
  Future<void> resetPasswordForEmail({required String email}) async {}

  @override
  Future<UserSession> updateDisplayName(String displayName) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {
    _session = null;
    _stream.add(null);
  }

  Future<void> dispose() => _stream.close();
}

void main() {
  group('Google OAuth flow', () {
    late _OAuthFakeRepo repo;
    late AuthController controller;

    setUp(() {
      repo = _OAuthFakeRepo();
      controller = AuthController(repository: repo);
    });

    tearDown(() async {
      controller.dispose();
      await repo.dispose();
    });

    test(
      'waits for onAuthStateChange, resets loading, and redirects router',
      () async {
        final launched = await controller.signInWithGoogle();
        expect(launched, isTrue);
        expect(controller.isLoading, isTrue);
        expect(controller.isAwaitingOAuth, isTrue);
        expect(controller.failure, isNull);
        expect(
          resolveAuthRedirect(
            isAuthenticated: controller.isAuthenticated,
            location: AppRoutes.login,
          ),
          isNull,
        );

        repo.completeOAuth(
          const UserSession(
            userId: 'google-123',
            email: 'user@gmail.com',
            displayName: 'Google User',
            emailConfirmed: true,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(controller.isAuthenticated, isTrue);
        expect(controller.isLoading, isFalse);
        expect(controller.isAwaitingOAuth, isFalse);
        expect(
          resolveAuthRedirect(
            isAuthenticated: controller.isAuthenticated,
            location: AppRoutes.login,
          ),
          AppRoutes.accounts,
        );
      },
    );

    test('returning without signing in resets loading with no error', () async {
      final launched = await controller.signInWithGoogle();
      expect(launched, isTrue);
      expect(controller.isLoading, isTrue);

      controller.cancelPendingOAuth();
      expect(controller.isLoading, isFalse);
      expect(controller.isAwaitingOAuth, isFalse);
      expect(controller.failure, isNull);
    });

    test('launch returning false cancels cleanly with no error', () async {
      repo.launchResult = false;
      final launched = await controller.signInWithGoogle();
      expect(launched, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.failure, isNull);
    });

    test('oauthCancelled error produces no error banner', () async {
      repo.launchError = const AuthFailure(
        code: AuthFailureCode.oauthCancelled,
        message: 'cancelled',
      );
      final launched = await controller.signInWithGoogle();
      expect(launched, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.failure, isNull);
    });

    test('provider failure sets safe typed error and resets loading', () async {
      repo.launchError = const AuthFailure(
        code: AuthFailureCode.providerError,
        message: 'Could not sign in with Google. Please try again.',
      );
      final launched = await controller.signInWithGoogle();
      expect(launched, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.failureCode, AuthFailureCode.providerError);
    });

    test('UnconfiguredAuthRepository fails closed on Google sign-in', () async {
      const unconfigured = UnconfiguredAuthRepository();
      await expectLater(
        unconfigured.signInWithGoogle(),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.code,
            'code',
            AuthFailureCode.notConfigured,
          ),
        ),
      );
    });
  });

  group('New repository mappers', () {
    test('ProfileMapper round-trips preferences', () {
      final profile = ProfileMapper.fromRow({
        'id': 'u-1',
        'display_name': 'Omar',
        'avatar_url': null,
        'locale': 'en',
        'theme_mode': 'light',
        'default_currency': 'EGP',
        'notifications_enabled': false,
      });
      expect(profile.displayName, 'Omar');
      expect(profile.locale, const Locale('en'));
      expect(profile.themeMode, ThemeMode.light);
      expect(profile.notificationsEnabled, isFalse);
      expect(ProfileMapper.themeModeToString(ThemeMode.system), 'system');
    });

    test('CategoryMapper maps system and custom categories', () {
      final sys = CategoryMapper.fromRow({
        'id': 'c-1',
        'owner_id': null,
        'name_key': 'groceries',
        'name_en': 'Groceries',
        'name_ar': 'بقالة',
        'transaction_type': 'expense',
        'icon_key': 'shopping_cart',
        'color_token': 'emerald',
        'is_archived': false,
      });
      expect(sys.isSystem, isTrue);
      expect(sys.localizedName(true), 'بقالة');
      expect(sys.transactionType, CategoryTransactionType.expense);
    });

    test('BudgetMapper maps budget_progress rows', () {
      final progress = BudgetMapper.progressFromRow({
        'budget_id': 'b-1',
        'category': 'Transport',
        'period': 'monthly',
        'currency_code': 'EGP',
        'limit_minor': 100000,
        'spent_minor': 80000,
        'remaining_minor': 20000,
        'alert_threshold_percent': 80,
        'progress_status': 'warning',
      });
      expect(progress.state, BudgetState.warning);
      expect(progress.period, BudgetPeriod.monthly);
      expect(progress.remaining, Money.fromMinorUnits(20000, Currency.egp));
    });

    test('RecurringBillMapper maps recurring bills', () {
      final bill = RecurringBillMapper.fromRow({
        'id': 'rb-1',
        'name': 'Internet',
        'amount_minor': 40000,
        'category': 'Utilities',
        'frequency': 'quarterly',
        'day_of_month': 15,
        'is_active': true,
        'next_due_date': '2027-01-15',
      });
      expect(bill.frequency, BillFrequency.quarterly);
      expect(bill.dayOfMonth, 15);
      expect(bill.nextDueDate, DateTime(2027, 1, 15));
    });

    test('ReceiptDraftMapper maps OCR drafts', () {
      final draft = ReceiptDraftMapper.fromRow({
        'id': 'd-1',
        'owner_id': 'u-1',
        'raw_ocr_text': 'TOTAL 250.00',
        'extracted_amount_minor': 25000,
        'detected_merchant': 'Seoudi',
        'detected_date': '2026-12-10T10:00:00Z',
        'suggested_category': 'Groceries',
        'status': 'confirmed',
      });
      expect(draft.status, ReceiptDraftStatus.confirmed);
      expect(draft.extractedAmount, Money.fromMinorUnits(25000, Currency.egp));
    });

    test('AiMapper maps insights and chat messages', () {
      final insight = AiMapper.insightFromRow({
        'id': 'i-1',
        'title': 'Alert',
        'message': 'Spending up',
        'actionable_category': 'Transport',
        'created_at': '2026-12-10T10:00:00Z',
      });
      expect(insight.actionableCategory, 'Transport');

      final message = AiMapper.messageFromRow({
        'id': 'm-1',
        'owner_id': 'u-1',
        'role': 'assistant',
        'text': 'Hello',
        'insight_id': 'i-1',
        'created_at': '2026-12-10T10:05:00Z',
      });
      expect(message.role, AiChatRole.assistant);
      expect(message.insightId, 'i-1');
    });
  });
}
