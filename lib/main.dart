import 'package:budget_ai/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/data/accounts_repository.dart';
import 'features/accounts/data/accounts_storage.dart';
import 'features/accounts/presentation/accounts_controller.dart';
import 'features/auth/data/mock_auth_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BudgetAiApp());
}

class BudgetAiApp extends StatefulWidget {
  const BudgetAiApp({
    super.key,
    this.initialLocation = AppRoutes.splash,
    this.accountsController,
  });

  final String initialLocation;

  /// Optional injection seam for tests and previews.
  final AccountsController? accountsController;

  @override
  State<BudgetAiApp> createState() => _BudgetAiAppState();
}

class _BudgetAiAppState extends State<BudgetAiApp> {
  Locale _locale = const Locale('ar'); // Default to Egypt-first Arabic (RTL)
  ThemeMode _themeMode = ThemeMode.dark;
  late final MockAuthRepository _authRepository;
  late final AccountsController _accountsController;
  late final bool _ownsAccountsController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authRepository = MockAuthRepository();
    _ownsAccountsController = widget.accountsController == null;
    _accountsController =
        widget.accountsController ??
        AccountsController(
          AccountsRepository(storage: SharedPreferencesAccountsStorage()),
        );
    _accountsController.load();
    _router = createAppRouter(
      onToggleLanguage: _toggleLocale,
      getLocale: () => _locale,
      onToggleTheme: _toggleTheme,
      getThemeMode: () => _themeMode,
      authRepository: _authRepository,
      initialLocation: widget.initialLocation,
    );
  }

  @override
  void dispose() {
    _authRepository.dispose();
    if (_ownsAccountsController) {
      _accountsController.dispose();
    }
    _router.dispose();
    super.dispose();
  }

  void _toggleLocale() {
    setState(() {
      _locale = _locale.languageCode == 'ar'
          ? const Locale('en')
          : const Locale('ar');
    });
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AccountsController>.value(
      value: _accountsController,
      child: MaterialApp.router(
        title: 'BudgetAI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeMode,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: _router,
      ),
    );
  }
}
