import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/di/app_dependencies.dart';
import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/state/app_settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/data/mock_accounts_repository.dart';
import 'features/accounts/presentation/accounts_controller.dart';
import 'features/ai_assistant/data/ai_client.dart';
import 'features/auth/data/mock_auth_repository.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/budgets/data/mock_budgets_repository.dart';
import 'features/budgets/presentation/budgets_controller.dart';
import 'features/settings/domain/profile_repository.dart';
import 'features/transactions/domain/transaction_repository.dart';
import 'features/transactions/presentation/transactions_controller.dart';
import 'features/transactions/presentation/transactions_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.bootstrap();
  runApp(
    BudgetAiApp(
      dependencies: dependencies,
      redirectAuthenticatedFromAuth: true,
    ),
  );
}

class BudgetAiApp extends StatefulWidget {
  const BudgetAiApp({
    super.key,
    this.initialLocation = AppRoutes.splash,
    this.initialLocale,
    this.dependencies,
    this.redirectAuthenticatedFromAuth = false,
  });

  final String initialLocation;
  final Locale? initialLocale;
  final AppDependencies? dependencies;
  final bool redirectAuthenticatedFromAuth;

  @override
  State<BudgetAiApp> createState() => _BudgetAiAppState();
}

class _BudgetAiAppState extends State<BudgetAiApp> {
  late final AppDependencies _dependencies;
  late final bool _ownsDependencies;
  late final GoRouter _router;
  late TransactionsController _transactionsController;
  final List<TransactionsController> _pendingDisposals = [];
  bool _hasTransactionsController = false;
  String? _lastSyncedOwnerId;

  @override
  void initState() {
    super.initState();
    _ownsDependencies = widget.dependencies == null;
    _dependencies =
        widget.dependencies ??
        AppDependencies.defaults(initialLocale: widget.initialLocale);
    _dependencies.authController.addListener(_syncAuthBoundControllers);
    _syncAuthBoundControllers();
    _router = createAppRouter(
      dependencies: _dependencies,
      initialLocation: widget.initialLocation,
      redirectAuthenticatedFromAuth: widget.redirectAuthenticatedFromAuth,
    );
  }

  void _syncAuthBoundControllers() {
    final session = _dependencies.authController.session;
    final isLocalMock =
        _dependencies.authRepository is MockAuthRepository &&
        !SupabaseConfig.isInitialized;
    final desiredOwnerId = isLocalMock ? 'mock-user' : (session?.userId ?? '');

    if (_lastSyncedOwnerId != desiredOwnerId) {
      _lastSyncedOwnerId = desiredOwnerId;
      _dependencies.budgetsController.updateOwner(desiredOwnerId);
      if (SupabaseConfig.isInitialized) {
        if (desiredOwnerId.isNotEmpty) {
          _dependencies.accountsController.reload();
        } else {
          _dependencies.accountsController.clear();
        }
      }
    }

    if (!_hasTransactionsController ||
        _transactionsController.ownerId != desiredOwnerId) {
      TransactionsController? previousController;
      if (_hasTransactionsController) {
        previousController = _transactionsController;
        previousController.removeListener(_syncBudgetsWithTransactions);
      }
      _transactionsController = TransactionsController(
        repository: _dependencies.transactionsRepository,
        ownerId: desiredOwnerId,
      );
      _transactionsController.addListener(_syncBudgetsWithTransactions);
      _syncBudgetsWithTransactions();
      _hasTransactionsController = true;
      if (mounted) setState(() {});
      if (previousController != null) {
        _pendingDisposals.add(previousController);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pendingDisposals.remove(previousController)) {
            previousController!.dispose();
          }
        });
      }
    }
  }

  void _syncBudgetsWithTransactions() {
    _dependencies.budgetsController.syncTransactions(
      _transactionsController.transactions,
    );
  }

  @override
  void dispose() {
    _dependencies.authController.removeListener(_syncAuthBoundControllers);
    for (final stale in _pendingDisposals) {
      stale.dispose();
    }
    _pendingDisposals.clear();
    if (_hasTransactionsController) {
      _transactionsController.removeListener(_syncBudgetsWithTransactions);
      _transactionsController.dispose();
    }
    _router.dispose();
    if (_ownsDependencies) {
      _dependencies.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: _dependencies),
        ChangeNotifierProvider<AppSettingsController>.value(
          value: _dependencies.settingsController,
        ),
        ChangeNotifierProvider<AuthController>.value(
          value: _dependencies.authController,
        ),
        ChangeNotifierProvider<MockAccountsRepository>.value(
          value: _dependencies.accountsRepository,
        ),
        ChangeNotifierProvider<AccountsController>.value(
          value: _dependencies.accountsController,
        ),
        ChangeNotifierProvider<TransactionsController>.value(
          value: _transactionsController,
        ),
        ChangeNotifierProvider<BudgetsController>.value(
          value: _dependencies.budgetsController,
        ),
        Provider<AuthRepository>.value(value: _dependencies.authRepository),
        Provider<ProfileRepository>.value(
          value: _dependencies.profileRepository,
        ),
        Provider<TransactionRepository>.value(
          value: _dependencies.transactionsRepository,
        ),
        Provider<MockBudgetsRepository>.value(
          value: _dependencies.budgetsRepository,
        ),
        Provider<AiClient>.value(value: _dependencies.aiClient),
      ],
      child: TransactionsProvider(
        controller: _transactionsController,
        child: Consumer<AppSettingsController>(
          builder: (context, settings, _) {
            return MaterialApp.router(
              title: 'BudgetAI',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: settings.themeMode,
              locale: settings.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              routerConfig: _router,
            );
          },
        ),
      ),
    );
  }
}
