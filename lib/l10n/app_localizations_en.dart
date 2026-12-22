// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BudgetAI';

  @override
  String get tagline => 'Smart Financial Management for Egypt';

  @override
  String get currencyEGP => 'EGP';

  @override
  String get currencySymbol => 'EGP';

  @override
  String get piastre => 'Piastre';

  @override
  String get piastres => 'Piastres';

  @override
  String get totalBalance => 'Total Balance';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get transfer => 'Transfer';

  @override
  String get transactions => 'Transactions';

  @override
  String get recentTransactions => 'Recent Transactions';

  @override
  String get noTransactionsYet => 'No transactions yet';

  @override
  String get accounts => 'Accounts';

  @override
  String get budgets => 'Budgets';

  @override
  String get analytics => 'Analytics';

  @override
  String get aiAssistant => 'AI Assistant';

  @override
  String get settings => 'Settings';

  @override
  String get switchLanguage => 'العربية';

  @override
  String get currentLanguage => 'English';

  @override
  String get ocrDraftNotice =>
      'Scanned receipts are saved as drafts until confirmed by you.';

  @override
  String get aiDisclaimer =>
      'AI insights are assistive and never modify balances or records automatically.';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get submit => 'Submit';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Retry';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get apply => 'Apply';

  @override
  String get reset => 'Reset';

  @override
  String get continueButton => 'Continue';

  @override
  String get login => 'Log In';

  @override
  String get register => 'Register';

  @override
  String get createAccount => 'Create Account';

  @override
  String get welcomeBack => 'Welcome Back';

  @override
  String get welcomeToApp => 'Welcome to BudgetAI';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'Enter your email';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get confirmPasswordHint => 'Re-enter your password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get dontHaveAccount => 'Don\'t have an account? Register';

  @override
  String get alreadyHaveAccount => 'Already have an account? Sign In';

  @override
  String get guestContinue => 'Continue to App (Guest / Demo)';

  @override
  String get logout => 'Log Out';

  @override
  String get logoutConfirmation => 'Are you sure you want to log out?';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get invalidEmail => 'Please enter a valid email address';

  @override
  String get invalidPassword => 'Password must be at least 6 characters';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get invalidAmount => 'Please enter a valid amount';

  @override
  String get amountMustBePositive => 'Amount must be greater than zero';

  @override
  String get addAccount => 'Add Account';

  @override
  String get editAccount => 'Edit Account';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get accountName => 'Account Name';

  @override
  String get accountType => 'Account Type';

  @override
  String get initialBalance => 'Initial Balance';

  @override
  String get currentBalance => 'Current Balance';

  @override
  String get bankAccount => 'Bank Account';

  @override
  String get cashWallet => 'Cash Wallet';

  @override
  String get mobileWallet => 'Mobile Wallet (Vodafone Cash, etc.)';

  @override
  String get creditCard => 'Credit Card';

  @override
  String get savingsAccount => 'Savings Account';

  @override
  String get noAccountsYet => 'No accounts added yet';

  @override
  String get selectAccount => 'Select Account';

  @override
  String get fromAccount => 'From Account';

  @override
  String get toAccount => 'To Account';

  @override
  String get addTransaction => 'Add Transaction';

  @override
  String get editTransaction => 'Edit Transaction';

  @override
  String get deleteTransaction => 'Delete Transaction';

  @override
  String get transactionDetails => 'Transaction Details';

  @override
  String get amount => 'Amount';

  @override
  String get amountHint => '0.00';

  @override
  String get category => 'Category';

  @override
  String get selectCategory => 'Select Category';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get note => 'Note';

  @override
  String get noteHint => 'Add an optional note';

  @override
  String get categoryFood => 'Food & Dining';

  @override
  String get categoryTransportation => 'Transportation';

  @override
  String get categoryHousing => 'Housing & Utilities';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryEntertainment => 'Entertainment';

  @override
  String get categoryHealth => 'Health & Medical';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categorySalary => 'Salary';

  @override
  String get categoryInvestments => 'Investments';

  @override
  String get categoryGroceries => 'Groceries';

  @override
  String get categoryOther => 'Other';

  @override
  String get addBudget => 'Add Budget';

  @override
  String get budgetLimit => 'Budget Limit';

  @override
  String get spent => 'Spent';

  @override
  String get remaining => 'Remaining';

  @override
  String get overBudget => 'Over Budget';

  @override
  String get monthlyBudget => 'Monthly Budget';

  @override
  String get noBudgetsYet => 'No budgets set yet';

  @override
  String get cashFlow => 'Cash Flow';

  @override
  String get netSavings => 'Net Savings';

  @override
  String get spendingByCategory => 'Spending by Category';

  @override
  String get monthlyComparison => 'Monthly Comparison';

  @override
  String get thisMonth => 'This Month';

  @override
  String get lastMonth => 'Last Month';

  @override
  String get thisWeek => 'This Week';

  @override
  String get allTime => 'All Time';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get justNow => 'Just now';

  @override
  String get authErrorInvalidCredentials =>
      'Invalid email or password. Please try again.';

  @override
  String get authErrorEmailAlreadyInUse =>
      'An account with this email already exists.';

  @override
  String get authErrorEmailNotConfirmed =>
      'Please confirm your email address before signing in.';

  @override
  String get authErrorWeakPassword =>
      'Password is too weak. Please choose a stronger password.';

  @override
  String get authErrorInvalidEmail => 'Please enter a valid email address.';

  @override
  String get authErrorInvalidOtp =>
      'The verification code is invalid or expired.';

  @override
  String get authErrorRateLimited =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get authErrorNetwork =>
      'Network connection failed. Please check your internet and try again.';

  @override
  String get authErrorNotConfigured =>
      'Authentication is not configured for this build. Please contact support.';

  @override
  String get authErrorUnknown => 'Something went wrong. Please try again.';

  @override
  String get authCheckEmailConfirmation =>
      'Account created! Please check your email to confirm your account before signing in.';

  @override
  String get authGoogleComingSoon => 'Google sign-in is coming soon.';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authOrContinueWith => 'or continue with';

  @override
  String get authGoogleUnsupportedPlatform =>
      'Google sign-in is not available on Windows desktop.';

  @override
  String get authErrorOauthCancelled => 'Google sign-in was cancelled.';

  @override
  String get authErrorProvider =>
      'Could not sign in with Google. Please try again.';

  @override
  String get authResetEmailSent =>
      'If an account exists for this email, we sent a password reset link.';

  @override
  String get authDisplayNameUpdated => 'Profile name updated successfully.';

  @override
  String get authSignOutFailed =>
      'Unable to sign out right now. Please try again.';

  @override
  String get networkErrorTitle => 'Connection Problem';

  @override
  String get networkErrorMessage =>
      'Unable to connect. Please check your internet connection and try again.';

  @override
  String get noInternetConnection => 'No internet connection';

  @override
  String get connectionTimedOut => 'Connection timed out. Please try again.';

  @override
  String get serverUnavailable =>
      'Service temporarily unavailable. Please try again shortly.';

  @override
  String get offlineModeBanner =>
      'You are offline. Local records remain available and changes will sync when reconnected.';

  @override
  String get offlineActionBlocked =>
      'This action requires an active internet connection.';

  @override
  String get syncPendingNotice => 'Changes saved locally and waiting to sync.';

  @override
  String get syncFailedError =>
      'Sync failed. Please verify your connection and retry.';

  @override
  String get syncSucceededMessage => 'All records synced successfully.';

  @override
  String get authInvalidCredentials =>
      'Invalid email or password. Please try again.';

  @override
  String get authEmailAlreadyInUse =>
      'An account with this email already exists.';

  @override
  String get authEmailNotConfirmed =>
      'Please confirm your email address before signing in.';

  @override
  String get authWeakPassword =>
      'Password is too weak. Use at least 8 characters with letters and numbers.';

  @override
  String get authInvalidEmail => 'Please enter a valid email address.';

  @override
  String get authInvalidOtp => 'The verification code is invalid or expired.';

  @override
  String get authRateLimited =>
      'Too many attempts. Please wait a moment before trying again.';

  @override
  String get authNetworkError =>
      'Network unavailable. Please check your connection and try again.';

  @override
  String get authNotConfigured =>
      'Authentication service is not configured in this build.';

  @override
  String get authUnknownError =>
      'An unexpected authentication error occurred. Please try again.';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get authTermsRequired =>
      'Please agree to the Terms & Conditions to continue.';

  @override
  String get otpCode => 'Verification Code';

  @override
  String get otpCodeHint => 'Enter the 6-digit code';

  @override
  String get otpInvalidError =>
      'Verification code must be at least 6 characters.';

  @override
  String get otpSentNotice =>
      'A verification code has been sent to your email.';

  @override
  String get resendVerificationEmail => 'Resend confirmation email';

  @override
  String get verificationEmailResent =>
      'Confirmation email resent successfully.';

  @override
  String get resetPasswordTitle => 'Reset Password';

  @override
  String get resetPasswordSubtitle =>
      'Enter your email address and we will send you a reset link.';

  @override
  String resetPasswordSent(String email) {
    return 'Password reset link sent to $email';
  }

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get backToLogin => 'Back to Sign In';

  @override
  String get rememberMe => 'Remember Me';

  @override
  String get fullName => 'Full Name';

  @override
  String get fullNameHint => 'Enter your full name';

  @override
  String get importCsvTitle => 'Import CSV';

  @override
  String csvStepProgress(int current, int total) {
    return 'Step $current of $total · Map columns';
  }

  @override
  String get csvColumnMapping => 'Column Mapping';

  @override
  String get csvValidationPreview => 'Validation Preview';

  @override
  String get csvReadyStatus => 'Ready';

  @override
  String get csvErrorsStatus => 'Errors';

  @override
  String get csvDuplicateStatus => 'Duplicate';

  @override
  String get csvInvalidAmountRow => 'Invalid amount';

  @override
  String get csvPossibleDuplicateRow => 'Possible duplicate';

  @override
  String get csvInvalidDateRow => 'Invalid date format';

  @override
  String get csvMissingColumnsError =>
      'Required columns (Date, Amount) are missing from the CSV file.';

  @override
  String get csvEmptyFileError =>
      'The selected CSV file is empty or contains no valid rows.';

  @override
  String get csvUnsupportedFormatError =>
      'Unsupported file format. Please select a valid .csv file.';

  @override
  String get csvReadFailedError =>
      'Could not read the selected CSV file. Please check permissions and try again.';

  @override
  String get csvImportFailedError =>
      'CSV import failed. No transactions were added.';

  @override
  String get csvSecurityNotice =>
      'CSV content is treated as data only. Invalid and duplicate rows are skipped safely.';

  @override
  String csvImportRowsButton(int count) {
    return 'Import $count rows';
  }

  @override
  String csvImportSuccess(int count) {
    return '$count transactions imported successfully';
  }

  @override
  String get csvSelectFilePrompt => 'Select another CSV statement file';

  @override
  String get ocrScannerTitle => 'OCR Receipt Scanner';

  @override
  String get ocrDraftBadge => 'DRAFT';

  @override
  String get ocrScanningReceipt => 'Scanning receipt...';

  @override
  String get ocrScanReceipt => 'Scan Receipt';

  @override
  String get ocrPlaceReceiptPrompt =>
      'Place the receipt inside the frame to scan and extract details';

  @override
  String get ocrDraftReviewTitle => 'Review & Confirm Draft';

  @override
  String get ocrConfirmAndSave => 'Confirm & Save';

  @override
  String get ocrDiscardDraft => 'Discard Draft';

  @override
  String get ocrDraftConfirmedSuccess =>
      'Draft confirmed and saved to transactions';

  @override
  String get ocrDraftDiscardedNotice =>
      'Receipt draft discarded. Balances were not affected.';

  @override
  String get ocrScanFailedError =>
      'Receipt scan failed. Please ensure good lighting and try again.';

  @override
  String get ocrUnreadableReceiptError =>
      'Could not extract clear amounts from this receipt. Please enter manually.';

  @override
  String get ocrCameraPermissionDenied =>
      'Camera permission is required to scan receipts.';

  @override
  String get ocrLowConfidenceWarning =>
      'Low scan confidence. Please verify the merchant and total before confirming.';

  @override
  String get ocrNoTextDetected =>
      'No readable text was detected on the receipt.';

  @override
  String get aiAssistantTitle => 'AI Financial Assistant';

  @override
  String get aiWelcomeMessage =>
      'Welcome to BudgetAI Assistant! Ask me about your budget or savings tips and I will share practical guidance.';

  @override
  String get aiInputHint => 'Ask about savings, budgets, or spending...';

  @override
  String get aiTypingIndicator => 'Analyzing your question...';

  @override
  String get aiUnavailableError =>
      'AI assistant is temporarily unavailable. Your financial records are unaffected.';

  @override
  String get aiRateLimitedError =>
      'Too many AI requests. Please wait a moment before sending another question.';

  @override
  String get aiResponseFailedError =>
      'Could not generate an insight right now. Please try again.';

  @override
  String get aiOfflineNotice =>
      'AI insights require an internet connection, while local balances remain accessible.';

  @override
  String get aiActionBlockedGuardrail =>
      'I am an advisory assistant only and cannot execute transfers, pay bills, or cancel subscriptions on your behalf.';

  @override
  String get aiEmptyPromptError => 'Please enter a question for the assistant.';

  @override
  String get transferSelectSourceError => 'Select a source account';

  @override
  String get transferSameAccountError =>
      'Destination must differ from the source account';

  @override
  String get transferInsufficientBalanceError =>
      'Insufficient balance in the selected source account.';

  @override
  String get transactionSavedSuccess => 'Transaction saved successfully';

  @override
  String get transactionUpdatedSuccess => 'Transaction updated successfully';

  @override
  String get transactionDeletedSuccess => 'Transaction deleted successfully';

  @override
  String unableToSaveError(String reason) {
    return 'Unable to save: $reason';
  }

  @override
  String get darkModeLabel => 'Dark Mode';

  @override
  String get lightModeLabel => 'Light Mode';

  @override
  String get loadingData => 'Loading your data...';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get dataLoadError =>
      'We couldn\'t load your data. Check your connection and try again.';

  @override
  String get checkConnectionRetry =>
      'Please check your connection and try again.';

  @override
  String get failedToLoadAccounts => 'Failed to load accounts';

  @override
  String get loadingAccounts => 'Loading accounts...';

  @override
  String get failedToLoadAnalytics => 'Failed to load analytics';

  @override
  String get loadingAnalytics => 'Loading analytics...';

  @override
  String get failedToLoadTransactions => 'Failed to load transactions';

  @override
  String get loadingTransactions => 'Loading transactions...';

  @override
  String get nothingHereYet => 'Nothing here yet';

  @override
  String get noBudgetsSubtitle =>
      'Add your first budget to start tracking your monthly limits.';

  @override
  String get budgetAdded => 'Budget added';

  @override
  String get budgetUpdated => 'Budget updated';

  @override
  String get budgetDeleted => 'Budget deleted';

  @override
  String get noRecurringBillsYet => 'No recurring bills yet';

  @override
  String get noRecurringBillsSubtitle =>
      'Add your rent or subscriptions to track them easily.';

  @override
  String get addRecurringBill => 'Add Bill';

  @override
  String get noAnalyticsData => 'No analytics yet';

  @override
  String get noAnalyticsDataSubtitle =>
      'Add transactions and your spending insights will appear here.';

  @override
  String get clearFilters => 'Clear filters';
}
