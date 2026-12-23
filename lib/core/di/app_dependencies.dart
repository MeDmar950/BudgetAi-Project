import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/accounts/data/accounts_repository.dart';
import '../../features/accounts/data/accounts_storage.dart';
import '../../features/accounts/data/mock_accounts_repository.dart';
import '../../features/accounts/data/supabase_accounts_repository.dart';
import '../../features/accounts/presentation/accounts_controller.dart';
import '../../features/ai_assistant/data/ai_client.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/auth/data/supabase_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/budgets/data/mock_budgets_repository.dart';
import '../../features/budgets/data/supabase_budgets_repository.dart';
import '../../features/budgets/domain/budgets_repository.dart';
import '../../features/budgets/presentation/budgets_controller.dart';
import '../../features/settings/data/supabase_profile_repository.dart';
import '../../features/settings/domain/profile_repository.dart';
import '../../features/transactions/data/mock_transactions_repository.dart';
import '../../features/transactions/data/supabase_transactions_repository.dart';
import '../../features/transactions/domain/transaction_repository.dart';
import '../config/supabase_config.dart';
import '../state/app_settings_controller.dart';

/// Centralized dependency injection container for BudgetAI's hybrid data
/// sources, repositories, and state controllers.
class AppDependencies {
  AppDependencies._({
    required this.dataSourceMode,
    required this.settingsController,
    required this.authRepository,
    required this.authController,
    required this.profileRepository,
    required this.accountsRepository,
    required this.accountsController,
    required this.transactionsRepository,
    required this.budgetsRepository,
    required this.budgetsController,
    required this.aiClient,
    required this._ownsAuthRepository,
  });

  final DataSourceMode dataSourceMode;
  final AppSettingsController settingsController;
  final AuthRepository authRepository;
  final AuthController authController;
  final ProfileRepository profileRepository;
  final MockAccountsRepository accountsRepository;
  final AccountsController accountsController;
  final TransactionRepository transactionsRepository;
  final MockBudgetsRepository budgetsRepository;
  final BudgetsController budgetsController;
  final AiClient aiClient;
  final bool _ownsAuthRepository;

  /// Initializes hybrid configuration (Supabase if configured + local
  /// SharedPreferences) and constructs application dependencies.
  static Future<AppDependencies> bootstrap() async {
    final cloudReady = await SupabaseConfig.initializeIfConfigured();
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null;
    }

    final mode = cloudReady
        ? DataSourceMode.hybridCloud
        : DataSourceMode.localOnly;

    final settingsController = AppSettingsController(
      prefs: prefs,
      dataSourceMode: mode,
    )..loadFromStorage();

    final supabaseAuth = SupabaseAuthRepository.tryFromSupabase();
    if (supabaseAuth != null) {
      await supabaseAuth.restoreSession();
    }
    final authRepository = supabaseAuth ?? MockAuthRepository();
    final ownsAuthRepository = supabaseAuth == null;
    final authController = AuthController(repository: authRepository);

    final profileRepository = cloudReady
        ? SupabaseProfileRepository(Supabase.instance.client)
        : MockProfileRepository();

    if (!cloudReady && prefs != null) {
      MockTransactionsRepository.instance.attachLocalStorage(prefs);
    }

    final TransactionRepository transactionsRepository = cloudReady
        ? SupabaseTransactionsRepository(Supabase.instance.client)
        : MockTransactionsRepository.instance;

    final localBudgetsRepo = MockBudgetsRepository();
    final BudgetsRepository? remoteBudgetsRepo = cloudReady
        ? SupabaseBudgetsRepository(Supabase.instance.client)
        : null;
    final budgetsController = BudgetsController(
      remoteRepository: remoteBudgetsRepo,
      localRepository: localBudgetsRepo,
      prefs: prefs,
      ownerId: cloudReady
          ? (authController.session?.userId ?? '')
          : 'mock-user',
    );
    if (cloudReady && authController.isAuthenticated) {
      await budgetsController.refresh();
    }

    final accountsRepo = AccountsRepository(
      storage: SharedPreferencesAccountsStorage(),
      remoteRepository: cloudReady
          ? SupabaseAccountsRepository(Supabase.instance.client)
          : null,
    );
    final accountsController = AccountsController(accountsRepo);
    if (!cloudReady || authController.isAuthenticated) {
      await accountsController.load();
    }

    return AppDependencies._(
      dataSourceMode: mode,
      settingsController: settingsController,
      authRepository: authRepository,
      authController: authController,
      profileRepository: profileRepository,
      accountsRepository: MockAccountsRepository.instance,
      accountsController: accountsController,
      transactionsRepository: transactionsRepository,
      budgetsRepository: localBudgetsRepo,
      budgetsController: budgetsController,
      aiClient: AiClient(),
      ownsAuthRepository: ownsAuthRepository,
    );
  }

  /// Synchronous zero-I/O defaults for widget construction without async
  /// bootstrap (preserves `const BudgetAiApp()` compatibility).
  factory AppDependencies.defaults({Locale? initialLocale}) {
    final authRepository = MockAuthRepository.demo();
    final localBudgetsRepo = MockBudgetsRepository();
    final accountsController = AccountsController(
      AccountsRepository(storage: InMemoryAccountsStorage()),
    )..load();
    return AppDependencies._(
      dataSourceMode: DataSourceMode.localOnly,
      settingsController: AppSettingsController(
        initialLocale: initialLocale ?? const Locale('ar'),
      ),
      authRepository: authRepository,
      authController: AuthController(repository: authRepository),
      profileRepository: MockProfileRepository(),
      accountsRepository: MockAccountsRepository.instance,
      accountsController: accountsController,
      transactionsRepository: MockTransactionsRepository.instance,
      budgetsRepository: localBudgetsRepo,
      budgetsController: BudgetsController(localRepository: localBudgetsRepo),
      aiClient: AiClient(),
      ownsAuthRepository: true,
    );
  }

  /// Test-friendly factory allowing injection of fakes/mocks.
  factory AppDependencies.forTesting({
    DataSourceMode dataSourceMode = DataSourceMode.localOnly,
    AppSettingsController? settingsController,
    AuthRepository? authRepository,
    AuthController? authController,
    ProfileRepository? profileRepository,
    MockAccountsRepository? accountsRepository,
    AccountsController? accountsController,
    TransactionRepository? transactionsRepository,
    MockBudgetsRepository? budgetsRepository,
    BudgetsController? budgetsController,
    AiClient? aiClient,
  }) {
    final effectiveAuthRepo = authRepository ?? MockAuthRepository.demo();
    final effectiveBudgetsRepo = budgetsRepository ?? MockBudgetsRepository();
    final effectiveAccountsController =
        accountsController ??
        (AccountsController(
          AccountsRepository(storage: InMemoryAccountsStorage()),
        )..load());
    return AppDependencies._(
      dataSourceMode: dataSourceMode,
      settingsController: settingsController ?? AppSettingsController(),
      authRepository: effectiveAuthRepo,
      authController:
          authController ?? AuthController(repository: effectiveAuthRepo),
      profileRepository: profileRepository ?? MockProfileRepository(),
      accountsRepository: accountsRepository ?? MockAccountsRepository.instance,
      accountsController: effectiveAccountsController,
      transactionsRepository:
          transactionsRepository ?? MockTransactionsRepository.instance,
      budgetsRepository: effectiveBudgetsRepo,
      budgetsController:
          budgetsController ??
          BudgetsController(localRepository: effectiveBudgetsRepo),
      aiClient: aiClient ?? AiClient(),
      ownsAuthRepository: authRepository == null,
    );
  }

  /// Releases owned controllers and repositories.
  ///
  /// Shared singleton repositories ([MockAccountsRepository.instance] and
  /// [MockTransactionsRepository.instance]) are intentionally not disposed here
  /// so subsequent tests or app restarts remain intact.
  void dispose() {
    authController.dispose();
    settingsController.dispose();
    accountsController.dispose();
    budgetsController.dispose();
    if (_ownsAuthRepository && authRepository is MockAuthRepository) {
      (authRepository as MockAuthRepository).dispose();
    }
  }
}
