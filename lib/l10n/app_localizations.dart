import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application title
  ///
  /// In en, this message translates to:
  /// **'BudgetAI'**
  String get appTitle;

  /// App tagline
  ///
  /// In en, this message translates to:
  /// **'Smart Financial Management for Egypt'**
  String get tagline;

  /// Currency code for Egyptian Pound
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencyEGP;

  /// Currency display symbol
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencySymbol;

  /// Egyptian minor currency unit singular
  ///
  /// In en, this message translates to:
  /// **'Piastre'**
  String get piastre;

  /// Egyptian minor currency unit plural
  ///
  /// In en, this message translates to:
  /// **'Piastres'**
  String get piastres;

  /// Header label for total balance
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get totalBalance;

  /// Transaction type income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// Transaction type expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// Transaction type transfer
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// Transactions tab / section
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// Section header for recent transactions
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get recentTransactions;

  /// Empty state label for transactions
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactionsYet;

  /// Accounts tab / section
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// Budgets tab / section
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// Analytics tab / section
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// AI Assistant tab / section
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get aiAssistant;

  /// Settings tab / section
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Button to switch language to Arabic
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get switchLanguage;

  /// Label for current active language
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get currentLanguage;

  /// Notice explaining OCR draft status
  ///
  /// In en, this message translates to:
  /// **'Scanned receipts are saved as drafts until confirmed by you.'**
  String get ocrDraftNotice;

  /// Disclaimer that AI does not execute financial transactions
  ///
  /// In en, this message translates to:
  /// **'AI insights are assistive and never modify balances or records automatically.'**
  String get aiDisclaimer;

  /// Save action button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Cancel action button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Confirm action button
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Delete action button
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Edit action button
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Add action button
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Back button
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Next button
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Submit button
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// Done button
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// Close button
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Retry button
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Search placeholder or button
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Filter button
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// Apply button
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// Reset button
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// Generic continue button
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// Log In button
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get login;

  /// Register button
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// Create Account title or button
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// Greeting on login screen
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get welcomeBack;

  /// Welcome message on auth screens
  ///
  /// In en, this message translates to:
  /// **'Welcome to BudgetAI'**
  String get welcomeToApp;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Email field placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailHint;

  /// Password field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Password field placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordHint;

  /// Confirm password field label
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// Confirm password field placeholder
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get confirmPasswordHint;

  /// Forgot password link
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// Prompt to go to registration
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register'**
  String get dontHaveAccount;

  /// Prompt to go to login
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign In'**
  String get alreadyHaveAccount;

  /// Continue without logging in
  ///
  /// In en, this message translates to:
  /// **'Continue to App (Guest / Demo)'**
  String get guestContinue;

  /// Log out action
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logout;

  /// Confirmation prompt before logging out
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirmation;

  /// Generic validation error for required fields
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// Validation error for invalid email
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get invalidEmail;

  /// Validation error for short password
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get invalidPassword;

  /// Validation error when passwords don't match
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// Validation error for invalid currency amount
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid amount'**
  String get invalidAmount;

  /// Validation error for non-positive amounts
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than zero'**
  String get amountMustBePositive;

  /// Add account button
  ///
  /// In en, this message translates to:
  /// **'Add Account'**
  String get addAccount;

  /// Edit account screen title
  ///
  /// In en, this message translates to:
  /// **'Edit Account'**
  String get editAccount;

  /// Delete account action
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// Account name field label
  ///
  /// In en, this message translates to:
  /// **'Account Name'**
  String get accountName;

  /// Account type field label
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get accountType;

  /// Initial balance field label
  ///
  /// In en, this message translates to:
  /// **'Initial Balance'**
  String get initialBalance;

  /// Current balance label
  ///
  /// In en, this message translates to:
  /// **'Current Balance'**
  String get currentBalance;

  /// Bank account type
  ///
  /// In en, this message translates to:
  /// **'Bank Account'**
  String get bankAccount;

  /// Cash account type
  ///
  /// In en, this message translates to:
  /// **'Cash Wallet'**
  String get cashWallet;

  /// Mobile wallet account type
  ///
  /// In en, this message translates to:
  /// **'Mobile Wallet (Vodafone Cash, etc.)'**
  String get mobileWallet;

  /// Credit card account type
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get creditCard;

  /// Savings account type
  ///
  /// In en, this message translates to:
  /// **'Savings Account'**
  String get savingsAccount;

  /// Empty state label for accounts
  ///
  /// In en, this message translates to:
  /// **'No accounts added yet'**
  String get noAccountsYet;

  /// Account selection dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'Select Account'**
  String get selectAccount;

  /// Transfer source account label
  ///
  /// In en, this message translates to:
  /// **'From Account'**
  String get fromAccount;

  /// Transfer destination account label
  ///
  /// In en, this message translates to:
  /// **'To Account'**
  String get toAccount;

  /// Add transaction button
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// Edit transaction button
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTransaction;

  /// Delete transaction button
  ///
  /// In en, this message translates to:
  /// **'Delete Transaction'**
  String get deleteTransaction;

  /// Transaction details screen title
  ///
  /// In en, this message translates to:
  /// **'Transaction Details'**
  String get transactionDetails;

  /// Amount field label
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// Amount field placeholder
  ///
  /// In en, this message translates to:
  /// **'0.00'**
  String get amountHint;

  /// Category field label
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// Category selector placeholder
  ///
  /// In en, this message translates to:
  /// **'Select Category'**
  String get selectCategory;

  /// Date field label
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// Time field label
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// Note field label
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// Note field placeholder
  ///
  /// In en, this message translates to:
  /// **'Add an optional note'**
  String get noteHint;

  /// Food and Dining category
  ///
  /// In en, this message translates to:
  /// **'Food & Dining'**
  String get categoryFood;

  /// Transportation category
  ///
  /// In en, this message translates to:
  /// **'Transportation'**
  String get categoryTransportation;

  /// Housing and Utilities category
  ///
  /// In en, this message translates to:
  /// **'Housing & Utilities'**
  String get categoryHousing;

  /// Shopping category
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get categoryShopping;

  /// Entertainment category
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get categoryEntertainment;

  /// Health and Medical category
  ///
  /// In en, this message translates to:
  /// **'Health & Medical'**
  String get categoryHealth;

  /// Education category
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// Salary income category
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get categorySalary;

  /// Investments category
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get categoryInvestments;

  /// Groceries category
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get categoryGroceries;

  /// Other category
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// Add budget button
  ///
  /// In en, this message translates to:
  /// **'Add Budget'**
  String get addBudget;

  /// Budget limit amount label
  ///
  /// In en, this message translates to:
  /// **'Budget Limit'**
  String get budgetLimit;

  /// Amount spent in budget
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get spent;

  /// Amount remaining in budget
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// Warning when budget is exceeded
  ///
  /// In en, this message translates to:
  /// **'Over Budget'**
  String get overBudget;

  /// Monthly budget label
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget'**
  String get monthlyBudget;

  /// Empty state label for budgets
  ///
  /// In en, this message translates to:
  /// **'No budgets set yet'**
  String get noBudgetsYet;

  /// Cash flow section title
  ///
  /// In en, this message translates to:
  /// **'Cash Flow'**
  String get cashFlow;

  /// Net savings amount label
  ///
  /// In en, this message translates to:
  /// **'Net Savings'**
  String get netSavings;

  /// Category breakdown title
  ///
  /// In en, this message translates to:
  /// **'Spending by Category'**
  String get spendingByCategory;

  /// Monthly comparison title
  ///
  /// In en, this message translates to:
  /// **'Monthly Comparison'**
  String get monthlyComparison;

  /// Period this month
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// Period last month
  ///
  /// In en, this message translates to:
  /// **'Last Month'**
  String get lastMonth;

  /// Period this week
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// Period all time
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get allTime;

  /// Relative date today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Relative date yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// Relative date tomorrow
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// Relative time just now
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// OCR scanner screen title
  ///
  /// In en, this message translates to:
  /// **'Receipt Scanner'**
  String get ocrScannerTitle;

  /// Button to start receipt scan
  ///
  /// In en, this message translates to:
  /// **'Scan Receipt'**
  String get ocrScanReceipt;

  /// Scanning in progress label
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get ocrScanning;

  /// Instruction to place receipt for scanning
  ///
  /// In en, this message translates to:
  /// **'Place the receipt inside the frame'**
  String get ocrPlaceReceipt;

  /// Section header for raw OCR text
  ///
  /// In en, this message translates to:
  /// **'Scanned Text'**
  String get ocrRawText;

  /// Label for extracted OCR text
  ///
  /// In en, this message translates to:
  /// **'Extracted Receipt Data'**
  String get ocrExtractedText;

  /// Merchant name label
  ///
  /// In en, this message translates to:
  /// **'Merchant'**
  String get ocrMerchant;

  /// Draft review screen title
  ///
  /// In en, this message translates to:
  /// **'Review Draft'**
  String get ocrDraftReview;

  /// Confirm draft button
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save'**
  String get ocrConfirmDraft;

  /// Discard draft button
  ///
  /// In en, this message translates to:
  /// **'Discard Draft'**
  String get ocrDiscardDraft;

  /// Snackbar message on successful confirmation
  ///
  /// In en, this message translates to:
  /// **'Receipt confirmed and saved'**
  String get ocrDraftConfirmed;

  /// Snackbar message when draft is discarded
  ///
  /// In en, this message translates to:
  /// **'Draft discarded'**
  String get ocrDraftDiscarded;

  /// Recurring bills screen title
  ///
  /// In en, this message translates to:
  /// **'Recurring Bills'**
  String get recurringBills;

  /// Add recurring bill button
  ///
  /// In en, this message translates to:
  /// **'Add Bill'**
  String get recurringAddBill;

  /// Bill name field label
  ///
  /// In en, this message translates to:
  /// **'Bill Name'**
  String get recurringBillName;

  /// Bill name field placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g., Rent, Netflix'**
  String get recurringBillNameHint;

  /// Bill frequency label
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get recurringFrequency;

  /// Monthly frequency
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get recurringMonthly;

  /// Quarterly frequency
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get recurringQuarterly;

  /// Yearly frequency
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get recurringYearly;

  /// Day of month selector label
  ///
  /// In en, this message translates to:
  /// **'Due Day'**
  String get recurringDayOfMonth;

  /// Due day label
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get recurringDueDay;

  /// Monthly total label in summary
  ///
  /// In en, this message translates to:
  /// **'Monthly Total'**
  String get recurringMonthlyTotal;

  /// Active bills count
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get recurringActive;

  /// Paused bills count
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recurringPaused;

  /// Empty state for recurring bills
  ///
  /// In en, this message translates to:
  /// **'No recurring bills yet'**
  String get recurringNoBills;

  /// Snackbar when bill is added
  ///
  /// In en, this message translates to:
  /// **'Bill added'**
  String get recurringBillAdded;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
