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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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

  /// Localized error when login credentials are incorrect
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. Please try again.'**
  String get authErrorInvalidCredentials;

  /// Localized error when registering an existing email
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authErrorEmailAlreadyInUse;

  /// Localized error when email verification is still pending
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email address before signing in.'**
  String get authErrorEmailNotConfirmed;

  /// Localized error when password does not meet policy
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Please choose a stronger password.'**
  String get authErrorWeakPassword;

  /// Localized error when backend rejects email format
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get authErrorInvalidEmail;

  /// Localized error when OTP verification fails
  ///
  /// In en, this message translates to:
  /// **'The verification code is invalid or expired.'**
  String get authErrorInvalidOtp;

  /// Localized error when auth requests are rate limited
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get authErrorRateLimited;

  /// Localized error for offline or network failures during auth
  ///
  /// In en, this message translates to:
  /// **'Network connection failed. Please check your internet and try again.'**
  String get authErrorNetwork;

  /// Localized error when Supabase config is missing in release builds
  ///
  /// In en, this message translates to:
  /// **'Authentication is not configured for this build. Please contact support.'**
  String get authErrorNotConfigured;

  /// Generic safe error message for unexpected auth failures
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get authErrorUnknown;

  /// Shown after registration when email confirmation is required
  ///
  /// In en, this message translates to:
  /// **'Account created! Please check your email to confirm your account before signing in.'**
  String get authCheckEmailConfirmation;

  /// Shown when Google sign-in button is disabled/out of scope
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is coming soon.'**
  String get authGoogleComingSoon;

  /// Button label to sign in or sign up with Google
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// Divider label above social sign-in buttons
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get authOrContinueWith;

  /// Message shown when Google OAuth deep-link is unavailable on desktop
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not available on Windows desktop.'**
  String get authGoogleUnsupportedPlatform;

  /// Localized label when an OAuth flow is cancelled
  ///
  /// In en, this message translates to:
  /// **'Google sign-in was cancelled.'**
  String get authErrorOauthCancelled;

  /// Generic safe error when OAuth provider returns an error
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with Google. Please try again.'**
  String get authErrorProvider;

  /// Confirmation message after requesting a password reset email
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this email, we sent a password reset link.'**
  String get authResetEmailSent;

  /// Success message after updating user display name
  ///
  /// In en, this message translates to:
  /// **'Profile name updated successfully.'**
  String get authDisplayNameUpdated;

  /// Error message when signing out fails
  ///
  /// In en, this message translates to:
  /// **'Unable to sign out right now. Please try again.'**
  String get authSignOutFailed;

  /// Title displayed when a network request fails
  ///
  /// In en, this message translates to:
  /// **'Connection Problem'**
  String get networkErrorTitle;

  /// Generic network error explanation
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Please check your internet connection and try again.'**
  String get networkErrorMessage;

  /// Offline status label when device has no connectivity
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternetConnection;

  /// Error shown when a network request times out
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Please try again.'**
  String get connectionTimedOut;

  /// Error shown when backend service is unreachable or returning 5xx
  ///
  /// In en, this message translates to:
  /// **'Service temporarily unavailable. Please try again shortly.'**
  String get serverUnavailable;

  /// Banner explaining offline read/local mode behavior
  ///
  /// In en, this message translates to:
  /// **'You are offline. Local records remain available and changes will sync when reconnected.'**
  String get offlineModeBanner;

  /// Notice shown when a network-dependent action is attempted offline
  ///
  /// In en, this message translates to:
  /// **'This action requires an active internet connection.'**
  String get offlineActionBlocked;

  /// Notice indicating queued local changes pending sync
  ///
  /// In en, this message translates to:
  /// **'Changes saved locally and waiting to sync.'**
  String get syncPendingNotice;

  /// Error displayed when synchronization fails
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Please verify your connection and retry.'**
  String get syncFailedError;

  /// Confirmation displayed after sync completes
  ///
  /// In en, this message translates to:
  /// **'All records synced successfully.'**
  String get syncSucceededMessage;

  /// Auth failure when email or password is incorrect
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. Please try again.'**
  String get authInvalidCredentials;

  /// Auth failure when registering with an existing email
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get authEmailAlreadyInUse;

  /// Auth failure when email verification is still pending
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email address before signing in.'**
  String get authEmailNotConfirmed;

  /// Auth failure when password fails strength requirements
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 8 characters with letters and numbers.'**
  String get authWeakPassword;

  /// Auth failure when email format is rejected
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get authInvalidEmail;

  /// Auth failure when OTP verification fails
  ///
  /// In en, this message translates to:
  /// **'The verification code is invalid or expired.'**
  String get authInvalidOtp;

  /// Auth failure when rate limit is exceeded
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment before trying again.'**
  String get authRateLimited;

  /// Auth failure caused by offline or network error
  ///
  /// In en, this message translates to:
  /// **'Network unavailable. Please check your connection and try again.'**
  String get authNetworkError;

  /// Auth failure when backend credentials are missing
  ///
  /// In en, this message translates to:
  /// **'Authentication service is not configured in this build.'**
  String get authNotConfigured;

  /// Fallback auth failure message
  ///
  /// In en, this message translates to:
  /// **'An unexpected authentication error occurred. Please try again.'**
  String get authUnknownError;

  /// Message shown when stored auth session expires
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get authSessionExpired;

  /// Validation warning when registration terms are not accepted
  ///
  /// In en, this message translates to:
  /// **'Please agree to the Terms & Conditions to continue.'**
  String get authTermsRequired;

  /// Label for OTP input field
  ///
  /// In en, this message translates to:
  /// **'Verification Code'**
  String get otpCode;

  /// Placeholder for OTP input field
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get otpCodeHint;

  /// Validation error for short or empty OTP
  ///
  /// In en, this message translates to:
  /// **'Verification code must be at least 6 characters.'**
  String get otpInvalidError;

  /// Confirmation when OTP email is dispatched
  ///
  /// In en, this message translates to:
  /// **'A verification code has been sent to your email.'**
  String get otpSentNotice;

  /// Action button to resend email confirmation
  ///
  /// In en, this message translates to:
  /// **'Resend confirmation email'**
  String get resendVerificationEmail;

  /// SnackBar confirmation after resending verification email
  ///
  /// In en, this message translates to:
  /// **'Confirmation email resent successfully.'**
  String get verificationEmailResent;

  /// Header title on forgot password screen
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// Instructions on forgot password screen
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we will send you a reset link.'**
  String get resetPasswordSubtitle;

  /// Confirmation after requesting password reset
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent to {email}'**
  String resetPasswordSent(String email);

  /// Button to trigger password reset email
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// Link to navigate back to login screen
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get backToLogin;

  /// Remember me checkbox label on login screen
  ///
  /// In en, this message translates to:
  /// **'Remember Me'**
  String get rememberMe;

  /// Full name input label
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// Full name input placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get fullNameHint;

  /// Title for CSV import screen
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsvTitle;

  /// Step progress header in CSV import wizard
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total} · Map columns'**
  String csvStepProgress(int current, int total);

  /// Section title for CSV column mapping
  ///
  /// In en, this message translates to:
  /// **'Column Mapping'**
  String get csvColumnMapping;

  /// Section title for CSV validation preview
  ///
  /// In en, this message translates to:
  /// **'Validation Preview'**
  String get csvValidationPreview;

  /// CSV row status when valid and ready to import
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get csvReadyStatus;

  /// CSV summary tile label for error rows
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get csvErrorsStatus;

  /// CSV summary tile label for duplicate rows
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get csvDuplicateStatus;

  /// CSV row error when amount cannot be parsed
  ///
  /// In en, this message translates to:
  /// **'Invalid amount'**
  String get csvInvalidAmountRow;

  /// CSV row warning when row looks like an existing transaction
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get csvPossibleDuplicateRow;

  /// CSV row error when date cannot be parsed
  ///
  /// In en, this message translates to:
  /// **'Invalid date format'**
  String get csvInvalidDateRow;

  /// Error when CSV file lacks mandatory columns
  ///
  /// In en, this message translates to:
  /// **'Required columns (Date, Amount) are missing from the CSV file.'**
  String get csvMissingColumnsError;

  /// Error when CSV file has no data rows
  ///
  /// In en, this message translates to:
  /// **'The selected CSV file is empty or contains no valid rows.'**
  String get csvEmptyFileError;

  /// Error when selected file is not a CSV
  ///
  /// In en, this message translates to:
  /// **'Unsupported file format. Please select a valid .csv file.'**
  String get csvUnsupportedFormatError;

  /// Error when reading CSV file fails
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected CSV file. Please check permissions and try again.'**
  String get csvReadFailedError;

  /// Error when importing parsed CSV rows fails
  ///
  /// In en, this message translates to:
  /// **'CSV import failed. No transactions were added.'**
  String get csvImportFailedError;

  /// Safety notice for CSV formula/data handling
  ///
  /// In en, this message translates to:
  /// **'CSV content is treated as data only. Invalid and duplicate rows are skipped safely.'**
  String get csvSecurityNotice;

  /// Primary button label to import valid CSV rows
  ///
  /// In en, this message translates to:
  /// **'Import {count} rows'**
  String csvImportRowsButton(int count);

  /// Success message after CSV import completes
  ///
  /// In en, this message translates to:
  /// **'{count} transactions imported successfully'**
  String csvImportSuccess(int count);

  /// Prompt to pick a CSV file
  ///
  /// In en, this message translates to:
  /// **'Select another CSV statement file'**
  String get csvSelectFilePrompt;

  /// App bar title for OCR receipt scanner
  ///
  /// In en, this message translates to:
  /// **'OCR Receipt Scanner'**
  String get ocrScannerTitle;

  /// Badge indicating OCR result stays an isolated draft
  ///
  /// In en, this message translates to:
  /// **'DRAFT'**
  String get ocrDraftBadge;

  /// Loading label while scanning receipt image
  ///
  /// In en, this message translates to:
  /// **'Scanning receipt...'**
  String get ocrScanningReceipt;

  /// Button label to start receipt scan
  ///
  /// In en, this message translates to:
  /// **'Scan Receipt'**
  String get ocrScanReceipt;

  /// Camera overlay guidance for OCR scanning
  ///
  /// In en, this message translates to:
  /// **'Place the receipt inside the frame to scan and extract details'**
  String get ocrPlaceReceiptPrompt;

  /// Title on OCR draft review screen
  ///
  /// In en, this message translates to:
  /// **'Review & Confirm Draft'**
  String get ocrDraftReviewTitle;

  /// Button to promote OCR draft into a confirmed transaction
  ///
  /// In en, this message translates to:
  /// **'Confirm & Save'**
  String get ocrConfirmAndSave;

  /// Button to discard an unconfirmed OCR draft
  ///
  /// In en, this message translates to:
  /// **'Discard Draft'**
  String get ocrDiscardDraft;

  /// Confirmation after saving OCR draft
  ///
  /// In en, this message translates to:
  /// **'Draft confirmed and saved to transactions'**
  String get ocrDraftConfirmedSuccess;

  /// Notice when OCR draft is discarded
  ///
  /// In en, this message translates to:
  /// **'Receipt draft discarded. Balances were not affected.'**
  String get ocrDraftDiscardedNotice;

  /// Error when OCR scanning fails
  ///
  /// In en, this message translates to:
  /// **'Receipt scan failed. Please ensure good lighting and try again.'**
  String get ocrScanFailedError;

  /// Error when OCR returns unreadable text or missing total
  ///
  /// In en, this message translates to:
  /// **'Could not extract clear amounts from this receipt. Please enter manually.'**
  String get ocrUnreadableReceiptError;

  /// Error when camera permission is denied for OCR
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to scan receipts.'**
  String get ocrCameraPermissionDenied;

  /// Warning when OCR confidence score is low
  ///
  /// In en, this message translates to:
  /// **'Low scan confidence. Please verify the merchant and total before confirming.'**
  String get ocrLowConfidenceWarning;

  /// Error when OCR detects zero text
  ///
  /// In en, this message translates to:
  /// **'No readable text was detected on the receipt.'**
  String get ocrNoTextDetected;

  /// App bar title for AI chat screen
  ///
  /// In en, this message translates to:
  /// **'AI Financial Assistant'**
  String get aiAssistantTitle;

  /// Initial greeting message in AI chat
  ///
  /// In en, this message translates to:
  /// **'Welcome to BudgetAI Assistant! Ask me about your budget or savings tips and I will share practical guidance.'**
  String get aiWelcomeMessage;

  /// Input field hint in AI chat
  ///
  /// In en, this message translates to:
  /// **'Ask about savings, budgets, or spending...'**
  String get aiInputHint;

  /// Typing status while AI prepares an advisory response
  ///
  /// In en, this message translates to:
  /// **'Analyzing your question...'**
  String get aiTypingIndicator;

  /// Error when AI endpoint or model cannot be reached
  ///
  /// In en, this message translates to:
  /// **'AI assistant is temporarily unavailable. Your financial records are unaffected.'**
  String get aiUnavailableError;

  /// Error when AI rate limit is reached
  ///
  /// In en, this message translates to:
  /// **'Too many AI requests. Please wait a moment before sending another question.'**
  String get aiRateLimitedError;

  /// Error when AI response parsing or generation fails
  ///
  /// In en, this message translates to:
  /// **'Could not generate an insight right now. Please try again.'**
  String get aiResponseFailedError;

  /// Notice when user opens AI assistant while offline
  ///
  /// In en, this message translates to:
  /// **'AI insights require an internet connection, while local balances remain accessible.'**
  String get aiOfflineNotice;

  /// Non-authoritative AI guardrail refusal message
  ///
  /// In en, this message translates to:
  /// **'I am an advisory assistant only and cannot execute transfers, pay bills, or cancel subscriptions on your behalf.'**
  String get aiActionBlockedGuardrail;

  /// Validation warning when sending an empty AI prompt
  ///
  /// In en, this message translates to:
  /// **'Please enter a question for the assistant.'**
  String get aiEmptyPromptError;

  /// Validation error when source account is missing
  ///
  /// In en, this message translates to:
  /// **'Select a source account'**
  String get transferSelectSourceError;

  /// Validation error when source and destination transfer accounts are identical
  ///
  /// In en, this message translates to:
  /// **'Destination must differ from the source account'**
  String get transferSameAccountError;

  /// Error when transfer exceeds available balance
  ///
  /// In en, this message translates to:
  /// **'Insufficient balance in the selected source account.'**
  String get transferInsufficientBalanceError;

  /// Confirmation when a new transaction or transfer is saved
  ///
  /// In en, this message translates to:
  /// **'Transaction saved successfully'**
  String get transactionSavedSuccess;

  /// Confirmation when an existing transaction is updated
  ///
  /// In en, this message translates to:
  /// **'Transaction updated successfully'**
  String get transactionUpdatedSuccess;

  /// Confirmation when a transaction is deleted
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted successfully'**
  String get transactionDeletedSuccess;

  /// Generic save error with reason
  ///
  /// In en, this message translates to:
  /// **'Unable to save: {reason}'**
  String unableToSaveError(String reason);

  /// Dark theme setting label
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkModeLabel;

  /// Light theme setting label
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get lightModeLabel;

  /// Loading state message
  ///
  /// In en, this message translates to:
  /// **'Loading your data...'**
  String get loadingData;

  /// Error state title
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// Error state message when data fails to load
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your data. Check your connection and try again.'**
  String get dataLoadError;

  /// No description provided for @checkConnectionRetry.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again.'**
  String get checkConnectionRetry;

  /// No description provided for @failedToLoadAccounts.
  ///
  /// In en, this message translates to:
  /// **'Failed to load accounts'**
  String get failedToLoadAccounts;

  /// No description provided for @loadingAccounts.
  ///
  /// In en, this message translates to:
  /// **'Loading accounts...'**
  String get loadingAccounts;

  /// No description provided for @failedToLoadAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Failed to load analytics'**
  String get failedToLoadAnalytics;

  /// No description provided for @loadingAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Loading analytics...'**
  String get loadingAnalytics;

  /// No description provided for @failedToLoadTransactions.
  ///
  /// In en, this message translates to:
  /// **'Failed to load transactions'**
  String get failedToLoadTransactions;

  /// No description provided for @loadingTransactions.
  ///
  /// In en, this message translates to:
  /// **'Loading transactions...'**
  String get loadingTransactions;

  /// Generic empty state title
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHereYet;

  /// Empty state subtitle for budgets
  ///
  /// In en, this message translates to:
  /// **'Add your first budget to start tracking your monthly limits.'**
  String get noBudgetsSubtitle;

  /// Confirmation after adding a budget
  ///
  /// In en, this message translates to:
  /// **'Budget added'**
  String get budgetAdded;

  /// Confirmation after updating a budget
  ///
  /// In en, this message translates to:
  /// **'Budget updated'**
  String get budgetUpdated;

  /// Confirmation after deleting a budget
  ///
  /// In en, this message translates to:
  /// **'Budget deleted'**
  String get budgetDeleted;

  /// Empty state title for recurring bills
  ///
  /// In en, this message translates to:
  /// **'No recurring bills yet'**
  String get noRecurringBillsYet;

  /// No description provided for @noRecurringBillsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your rent or subscriptions to track them easily.'**
  String get noRecurringBillsSubtitle;

  /// Action to add a recurring bill
  ///
  /// In en, this message translates to:
  /// **'Add Bill'**
  String get addRecurringBill;

  /// Empty state title for analytics
  ///
  /// In en, this message translates to:
  /// **'No analytics yet'**
  String get noAnalyticsData;

  /// Empty state subtitle for analytics
  ///
  /// In en, this message translates to:
  /// **'Add transactions and your spending insights will appear here.'**
  String get noAnalyticsDataSubtitle;

  /// Action to clear active filters
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;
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
