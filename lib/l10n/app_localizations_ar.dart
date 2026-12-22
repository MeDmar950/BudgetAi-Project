// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'BudgetAI';

  @override
  String get tagline => 'الإدارة المالية الذكية لمصر';

  @override
  String get currencyEGP => 'ج.م';

  @override
  String get currencySymbol => 'ج.م';

  @override
  String get piastre => 'قرش';

  @override
  String get piastres => 'قروش';

  @override
  String get totalBalance => 'إجمالي الرصيد';

  @override
  String get income => 'دخل';

  @override
  String get expense => 'مصروف';

  @override
  String get transfer => 'تحويل';

  @override
  String get transactions => 'المعاملات';

  @override
  String get recentTransactions => 'أحدث المعاملات';

  @override
  String get noTransactionsYet => 'لا توجد معاملات بعد';

  @override
  String get accounts => 'الحسابات';

  @override
  String get budgets => 'الميزانيات';

  @override
  String get analytics => 'التحليلات';

  @override
  String get aiAssistant => 'المساعد الذكي';

  @override
  String get settings => 'الإعدادات';

  @override
  String get switchLanguage => 'English';

  @override
  String get currentLanguage => 'العربية';

  @override
  String get ocrDraftNotice =>
      'الفواتير الممسوحة ضوئياً تُحفظ كمسودات حتى تؤكدها بنفسك.';

  @override
  String get aiDisclaimer =>
      'توصيات الذكاء الاصطناعي إرشادية ولا تقوم بتعديل الأرصدة أو المعاملات تلقائياً.';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get add => 'إضافة';

  @override
  String get back => 'رجوع';

  @override
  String get next => 'التالي';

  @override
  String get submit => 'إرسال';

  @override
  String get done => 'تم';

  @override
  String get close => 'إغلاق';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get search => 'بحث';

  @override
  String get filter => 'تصفية';

  @override
  String get apply => 'تطبيق';

  @override
  String get reset => 'إعادة تعيين';

  @override
  String get continueButton => 'متابعة';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get register => 'إنشاء حساب';

  @override
  String get createAccount => 'إنشاء حساب جديد';

  @override
  String get welcomeBack => 'مرحباً بعودتك';

  @override
  String get welcomeToApp => 'أهلاً بك في BudgetAI';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get emailHint => 'أدخل بريدك الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get passwordHint => 'أدخل كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get confirmPasswordHint => 'أعد إدخال كلمة المرور';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get dontHaveAccount => 'ليس لديك حساب؟ أنشئ حساباً';

  @override
  String get alreadyHaveAccount => 'لديك حساب بالفعل؟ تسجيل الدخول';

  @override
  String get guestContinue => 'المتابعة كضيف (تجربة)';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirmation => 'هل أنت متأكد من تسجيل الخروج؟';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get invalidEmail => 'يرجى إدخال بريد إلكتروني صحيح';

  @override
  String get invalidPassword => 'يجب ألا تقل كلمة المرور عن 6 أحرف';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get invalidAmount => 'يرجى إدخال مبلغ صحيح';

  @override
  String get amountMustBePositive => 'يجب أن يكون المبلغ أكبر من صفر';

  @override
  String get addAccount => 'إضافة حساب';

  @override
  String get editAccount => 'تعديل الحساب';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get accountName => 'اسم الحساب';

  @override
  String get accountType => 'نوع الحساب';

  @override
  String get initialBalance => 'الرصيد الافتتاحي';

  @override
  String get currentBalance => 'الرصيد الحالي';

  @override
  String get bankAccount => 'حساب بنكي';

  @override
  String get cashWallet => 'محفظة كاش';

  @override
  String get mobileWallet => 'محفظة إلكترونية (فودافون كاش، إلخ)';

  @override
  String get creditCard => 'بطاقة ائتمان';

  @override
  String get savingsAccount => 'حساب توفير';

  @override
  String get noAccountsYet => 'لم تتم إضافة أي حسابات بعد';

  @override
  String get selectAccount => 'اختر الحساب';

  @override
  String get fromAccount => 'من حساب';

  @override
  String get toAccount => 'إلى حساب';

  @override
  String get addTransaction => 'إضافة معاملة';

  @override
  String get editTransaction => 'تعديل المعاملة';

  @override
  String get deleteTransaction => 'حذف المعاملة';

  @override
  String get transactionDetails => 'تفاصيل المعاملة';

  @override
  String get amount => 'المبلغ';

  @override
  String get amountHint => '0.00';

  @override
  String get category => 'الفئة';

  @override
  String get selectCategory => 'اختر الفئة';

  @override
  String get date => 'التاريخ';

  @override
  String get time => 'الوقت';

  @override
  String get note => 'ملاحظات';

  @override
  String get noteHint => 'أضف ملاحظة اختيارية';

  @override
  String get categoryFood => 'طعام ومشروبات';

  @override
  String get categoryTransportation => 'مواصلات وانتقالات';

  @override
  String get categoryHousing => 'سكن وفواتير';

  @override
  String get categoryShopping => 'تسوق ومشتريات';

  @override
  String get categoryEntertainment => 'ترفيه وخروج';

  @override
  String get categoryHealth => 'صحة وعلاج';

  @override
  String get categoryEducation => 'تعليم وتطوير';

  @override
  String get categorySalary => 'مرتب';

  @override
  String get categoryInvestments => 'استثمارات';

  @override
  String get categoryGroceries => 'طلبات البيت وسوبرماركت';

  @override
  String get categoryOther => 'أخرى';

  @override
  String get addBudget => 'إضافة ميزانية';

  @override
  String get budgetLimit => 'الحد الأقصى للميزانية';

  @override
  String get spent => 'المصروف';

  @override
  String get remaining => 'المتبقي';

  @override
  String get overBudget => 'تجاوزت الميزانية';

  @override
  String get monthlyBudget => 'ميزانية شهرية';

  @override
  String get noBudgetsYet => 'لا توجد ميزانيات محددة بعد';

  @override
  String get cashFlow => 'التدفق النقدي';

  @override
  String get netSavings => 'صافي المدخرات';

  @override
  String get spendingByCategory => 'المصروفات حسب الفئة';

  @override
  String get monthlyComparison => 'مقارنة الشهور';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get lastMonth => 'الشهر الماضي';

  @override
  String get thisWeek => 'هذا الأسبوع';

  @override
  String get allTime => 'كل الأوقات';

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get tomorrow => 'غداً';

  @override
  String get justNow => 'الآن';

  @override
  String get authErrorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. يرجى المحاولة مرة أخرى.';

  @override
  String get authErrorEmailAlreadyInUse =>
      'يوجد حساب مسجل بهذا البريد الإلكتروني بالفعل.';

  @override
  String get authErrorEmailNotConfirmed =>
      'يرجى تأكيد بريدك الإلكتروني أولاً قبل تسجيل الدخول.';

  @override
  String get authErrorWeakPassword =>
      'كلمة المرور ضعيفة جداً. يرجى اختيار كلمة مرور أقوى.';

  @override
  String get authErrorInvalidEmail => 'يرجى إدخال بريد إلكتروني صحيح.';

  @override
  String get authErrorInvalidOtp => 'رمز التحقق غير صحيح أو منتهي الصلاحية.';

  @override
  String get authErrorRateLimited =>
      'محاولات كثيرة جداً. يرجى الانتظار قليلاً والمحاولة مرة أخرى.';

  @override
  String get authErrorNetwork =>
      'تعذر الاتصال بالإنترنت. يرجى التحقق من الشبكة والمحاولة مرة أخرى.';

  @override
  String get authErrorNotConfigured =>
      'خدمة تسجيل الدخول غير مهيأة في هذه النسخة. يرجى التواصل مع الدعم.';

  @override
  String get authErrorUnknown => 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';

  @override
  String get authCheckEmailConfirmation =>
      'تم إنشاء الحساب! يرجى مراجعة بريدك الإلكتروني لتأكيد الحساب قبل تسجيل الدخول.';

  @override
  String get authGoogleComingSoon => 'تسجيل الدخول بحساب Google قريباً.';

  @override
  String get authContinueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get authOrContinueWith => 'أو المتابعة باستخدام';

  @override
  String get authGoogleUnsupportedPlatform =>
      'تسجيل الدخول بحساب Google غير متاح على نظام Windows.';

  @override
  String get authErrorOauthCancelled => 'تم إلغاء تسجيل الدخول بحساب Google.';

  @override
  String get authErrorProvider =>
      'تعذر تسجيل الدخول بحساب Google. يرجى المحاولة مرة أخرى.';

  @override
  String get authResetEmailSent =>
      'إذا كان هناك حساب مرتبط بهذا البريد، فقد أرسلنا رابط إعادة تعيين كلمة المرور.';

  @override
  String get authDisplayNameUpdated => 'تم تحديث الاسم بنجاح.';

  @override
  String get authSignOutFailed =>
      'تعذر تسجيل الخروج حالياً. يرجى المحاولة مرة أخرى.';

  @override
  String get networkErrorTitle => 'مشكلة في الاتصال';

  @override
  String get networkErrorMessage =>
      'تعذر الاتصال بالإنترنت. يرجى التحقق من الشبكة والمحاولة مرة أخرى.';

  @override
  String get noInternetConnection => 'لا يوجد اتصال بالإنترنت';

  @override
  String get connectionTimedOut =>
      'انتهت مهلة الاتصال. يرجى المحاولة مرة أخرى.';

  @override
  String get serverUnavailable =>
      'الخدمة غير متاحة مؤقتاً. يرجى المحاولة بعد قليل.';

  @override
  String get offlineModeBanner =>
      'أنت الآن غير متصل بالإنترنت. بياناتك المحلية متاحة وستتم المزامنة عند عودة الاتصال.';

  @override
  String get offlineActionBlocked =>
      'هذا الإجراء يتطلب اتصالاً نشطاً بالإنترنت.';

  @override
  String get syncPendingNotice => 'تم حفظ التغييرات محلياً وبانتظار المزامنة.';

  @override
  String get syncFailedError =>
      'فشلت المزامنة. يرجى التحقق من الاتصال وإعادة المحاولة.';

  @override
  String get syncSucceededMessage => 'تمت مزامنة جميع البيانات بنجاح.';

  @override
  String get authInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. يرجى المحاولة مرة أخرى.';

  @override
  String get authEmailAlreadyInUse =>
      'يوجد حساب مسجل بهذا البريد الإلكتروني بالفعل.';

  @override
  String get authEmailNotConfirmed =>
      'يرجى تأكيد بريدك الإلكتروني أولاً قبل تسجيل الدخول.';

  @override
  String get authWeakPassword =>
      'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل تشمل حروفاً وأرقاماً.';

  @override
  String get authInvalidEmail => 'يرجى إدخال بريد إلكتروني بصيغة صحيحة.';

  @override
  String get authInvalidOtp => 'رمز التحقق غير صحيح أو منتهي الصلاحية.';

  @override
  String get authRateLimited =>
      'محاولات كثيرة جداً. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.';

  @override
  String get authNetworkError =>
      'الشبكة غير متاحة. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.';

  @override
  String get authNotConfigured => 'خدمة المصادقة غير مفعّلة في هذا الإصدار.';

  @override
  String get authUnknownError =>
      'حدث خطأ غير متوقع أثناء المصادقة. يرجى المحاولة مرة أخرى.';

  @override
  String get authSessionExpired =>
      'انتهت صلاحية الجلسة. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get authTermsRequired => 'يرجى الموافقة على الشروط والأحكام أولاً.';

  @override
  String get otpCode => 'رمز التحقق';

  @override
  String get otpCodeHint => 'أدخل رمز التحقق المكون من 6 أرقام';

  @override
  String get otpInvalidError => 'رمز التحقق يجب أن يكون 6 أرقام على الأقل.';

  @override
  String get otpSentNotice => 'تم إرسال رمز التحقق إلى بريدك الإلكتروني.';

  @override
  String get resendVerificationEmail => 'إعادة إرسال بريد التأكيد';

  @override
  String get verificationEmailResent => 'تم إعادة إرسال رسالة التأكيد بنجاح.';

  @override
  String get resetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordSubtitle =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين.';

  @override
  String resetPasswordSent(String email) {
    return 'تم إرسال رابط إعادة التعيين إلى $email';
  }

  @override
  String get sendResetLink => 'إرسال رابط التعيين';

  @override
  String get backToLogin => 'العودة لتسجيل الدخول';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get fullNameHint => 'أدخل اسمك الكامل';

  @override
  String get importCsvTitle => 'استيراد CSV';

  @override
  String csvStepProgress(int current, int total) {
    return 'الخطوة $current من $total · مطابقة الأعمدة';
  }

  @override
  String get csvColumnMapping => 'مطابقة الأعمدة';

  @override
  String get csvValidationPreview => 'معاينة التحقق';

  @override
  String get csvReadyStatus => 'جاهز';

  @override
  String get csvErrorsStatus => 'أخطاء';

  @override
  String get csvDuplicateStatus => 'مكرر';

  @override
  String get csvInvalidAmountRow => 'مبلغ غير صالح';

  @override
  String get csvPossibleDuplicateRow => 'مكرر محتمل';

  @override
  String get csvInvalidDateRow => 'صيغة تاريخ غير صالحة';

  @override
  String get csvMissingColumnsError =>
      'الملف يفتقد الأعمدة الأساسية المطلوبة (التاريخ، المبلغ).';

  @override
  String get csvEmptyFileError =>
      'ملف CSV المحدد فارغ أو لا يحتوي على صفوف صالحة.';

  @override
  String get csvUnsupportedFormatError =>
      'صيغة الملف غير مدعومة. يرجى اختيار ملف CSV صالح.';

  @override
  String get csvReadFailedError =>
      'تعذر قراءة ملف CSV. يرجى التحقق من الصلاحيات والمحاولة مرة أخرى.';

  @override
  String get csvImportFailedError =>
      'فشل استيراد ملف CSV. لم تتم إضافة أي معاملات.';

  @override
  String get csvSecurityNotice =>
      'يُعامل محتوى CSV كبيانات فقط، وتُتجاهل الصفوف غير الصالحة أو المكررة بأمان.';

  @override
  String csvImportRowsButton(int count) {
    return 'استيراد $count معاملة';
  }

  @override
  String csvImportSuccess(int count) {
    return 'تم استيراد $count معاملة بنجاح';
  }

  @override
  String get csvSelectFilePrompt => 'اختر ملف CSV آخر من جهازك';

  @override
  String get ocrScannerTitle => 'ماسح الفواتير (OCR)';

  @override
  String get ocrDraftBadge => 'مسودة آمنة';

  @override
  String get ocrScanningReceipt => 'جاري مسح الفاتورة...';

  @override
  String get ocrScanReceipt => 'مسح فاتورة';

  @override
  String get ocrPlaceReceiptPrompt =>
      'ضع الفاتورة داخل الإطار لمسحها واستخراج البيانات';

  @override
  String get ocrDraftReviewTitle => 'مراجعة وتأكيد المسودة';

  @override
  String get ocrConfirmAndSave => 'تأكيد وحفظ المعاملة';

  @override
  String get ocrDiscardDraft => 'تجاهل المسودة';

  @override
  String get ocrDraftConfirmedSuccess => 'تم تأكيد المسودة وحفظها في المعاملات';

  @override
  String get ocrDraftDiscardedNotice =>
      'تم تجاهل مسودة الفاتورة دون التأثير على الأرصدة.';

  @override
  String get ocrScanFailedError =>
      'فشل مسح الفاتورة. يرجى التأكد من الإضاءة والمحاولة مرة أخرى.';

  @override
  String get ocrUnreadableReceiptError =>
      'تعذر استخراج المبلغ بوضوح من الفاتورة. يرجى الإدخال يدوياً.';

  @override
  String get ocrCameraPermissionDenied =>
      'مطلوب إذن الكاميرا لمسح الفواتير ضوئياً.';

  @override
  String get ocrLowConfidenceWarning =>
      'دقة القراءة منخفضة. يرجى مراجعة اسم المتجر والمبلغ قبل التأكيد.';

  @override
  String get ocrNoTextDetected => 'لم يتم اكتشاف نص واضح في صورة الفاتورة.';

  @override
  String get aiAssistantTitle => 'المساعد المالي الذكي';

  @override
  String get aiWelcomeMessage =>
      'أهلاً بك في مساعد BudgetAI الذكي! اسألني عن ميزانيتك أو طرق التوفير وسأقدم لك نصائح عملية.';

  @override
  String get aiInputHint => 'اسأل عن التوفير أو الميزانية أو مصاريفك...';

  @override
  String get aiTypingIndicator => 'جاري تحليل سؤالك...';

  @override
  String get aiUnavailableError =>
      'المساعد الذكي غير متاح مؤقتاً. سجلاتك المالية لم تتأثر.';

  @override
  String get aiRateLimitedError =>
      'طلبات كثيرة جداً للمساعد الذكي. يرجى الانتظار قليلاً قبل إرسال سؤال جديد.';

  @override
  String get aiResponseFailedError =>
      'تعذر توليد نصيحة مالية الآن. يرجى المحاولة مرة أخرى.';

  @override
  String get aiOfflineNotice =>
      'المساعد الذكي يتطلب اتصالاً بالإنترنت، بينما تظل أرصدتك المحلية متاحة.';

  @override
  String get aiActionBlockedGuardrail =>
      'أنا مساعد استشاري فقط ولا أستطيع تنفيذ تحويلات أو دفع فواتير أو إلغاء اشتراكات نيابةً عنك.';

  @override
  String get aiEmptyPromptError => 'يرجى كتابة سؤال للمساعد الذكي.';

  @override
  String get transferSelectSourceError => 'اختر الحساب المصدر';

  @override
  String get transferSameAccountError =>
      'يجب أن يختلف الحساب الوجهة عن الحساب المصدر';

  @override
  String get transferInsufficientBalanceError =>
      'الرصيد غير كافٍ في الحساب المصدر المحدد.';

  @override
  String get transactionSavedSuccess => 'تم تسجيل المعاملة بنجاح';

  @override
  String get transactionUpdatedSuccess => 'تم تعديل المعاملة بنجاح';

  @override
  String get transactionDeletedSuccess => 'تم حذف المعاملة بنجاح';

  @override
  String unableToSaveError(String reason) {
    return 'تعذر حفظ المعاملة: $reason';
  }

  @override
  String get darkModeLabel => 'الوضع الداكن';

  @override
  String get lightModeLabel => 'الوضع الفاتح';

  @override
  String get loadingData => 'جارٍ تحميل بياناتك...';

  @override
  String get somethingWentWrong => 'حدث خطأ ما';

  @override
  String get dataLoadError =>
      'تعذّر تحميل بياناتك. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get checkConnectionRetry => 'تأكد من اتصالك وحاول مرة أخرى.';

  @override
  String get failedToLoadAccounts => 'حدث خطأ أثناء تحميل الحسابات';

  @override
  String get loadingAccounts => 'جاري تحميل الحسابات...';

  @override
  String get failedToLoadAnalytics => 'حدث خطأ أثناء تحميل التحليلات';

  @override
  String get loadingAnalytics => 'جاري تحميل التحليلات...';

  @override
  String get failedToLoadTransactions => 'حدث خطأ أثناء تحميل المعاملات';

  @override
  String get loadingTransactions => 'جاري تحميل المعاملات...';

  @override
  String get nothingHereYet => 'لا يوجد شيء هنا بعد';

  @override
  String get noBudgetsSubtitle =>
      'أضف أول ميزانية لبدء متابعة حدود الإنفاق الشهرية.';

  @override
  String get budgetAdded => 'تمت إضافة الميزانية';

  @override
  String get budgetUpdated => 'تم تحديث الميزانية';

  @override
  String get budgetDeleted => 'تم حذف الميزانية';

  @override
  String get noRecurringBillsYet => 'لا توجد فواتير متكررة بعد';

  @override
  String get noRecurringBillsSubtitle =>
      'أضف إيجارك أو اشتراكاتك الشهرية لمتابعتها بسهولة.';

  @override
  String get addRecurringBill => 'إضافة فاتورة';

  @override
  String get noAnalyticsData => 'لا توجد تحليلات بعد';

  @override
  String get noAnalyticsDataSubtitle => 'أضف معاملات وستظهر رؤى الإنفاق هنا.';

  @override
  String get clearFilters => 'مسح الفلاتر';
}
