/// Named route path constants for BudgetAI.
abstract final class AppRoutes {
  // Shell Tab Routes
  static const String accounts = '/';
  static const String transactions = '/transactions';
  static const String budgets = '/budgets';
  static const String analytics = '/analytics';
  static const String settings = '/settings';

  // Auth & Launch Top-Level Routes
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // Feature Sub-Screens & Deep Flow Routes
  static const String accountsList = '/accounts/list';
  static const String createAccount = '/accounts/create';
  static const String transactionDetails = '/transactions/details';
  static const String addTransaction = '/transactions/add';
  static const String createBudget = '/budgets/create';
  static const String simpleBudgets = '/budgets/manage';
  static const String billsTracker = '/budgets/bills';
  static const String recurringBills = '/recurring/bills';
  static const String ocrScan = '/ocr/scan';
  static const String ocrDraftScanner = '/ocr/draft-scan';
  static const String importCsv = '/settings/import-csv';
  static const String aiChat = '/ai/chat';
}
