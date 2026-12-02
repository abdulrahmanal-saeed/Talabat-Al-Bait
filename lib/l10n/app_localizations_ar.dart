// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'طلبات البيت';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabMarket => 'السوق';

  @override
  String get tabFood => 'الأكل';

  @override
  String get tabBudget => 'الميزانية';

  @override
  String get tabOurHome => 'بيتنا';

  @override
  String get quickAdd => 'إضافة سريعة';

  @override
  String get quickAddShoppingItem => 'منتج للسوق';

  @override
  String get quickAddFoodIdea => 'فكرة أكل';

  @override
  String get quickAddTask => 'مهمة بيت';

  @override
  String get quickAddReceipt => 'فاتورة';

  @override
  String get quickAddExpense => 'مصروف';

  @override
  String get quickAddInventory => 'منتج في المخزون';

  @override
  String get comingSoonTitle => 'قريبًا';

  @override
  String comingSoonBody(String phase) {
    return 'الميزة دي لسه مش شغالة. هتتفعّل في $phase.';
  }

  @override
  String get phase3 => 'المرحلة 3';

  @override
  String get phase4 => 'المرحلة 4';

  @override
  String get phase5 => 'المرحلة 5';

  @override
  String get phase7 => 'المرحلة 7';

  @override
  String get phase2 => 'المرحلة 2';

  @override
  String get homeEmptyTitle => 'لوحة البيت';

  @override
  String get homeEmptyBody =>
      'هتظهر هنا بيانات بيتكم الحقيقية بعد إنشاء البيت وتسجيل الدخول (المرحلة 2).';

  @override
  String get marketTitle => 'طلبات السوق';

  @override
  String get foodTitle => 'هناكل إيه؟';

  @override
  String get budgetTitle => 'الميزانية';

  @override
  String get ourHomeTitle => 'بيتنا';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get digits => 'شكل الأرقام';

  @override
  String get digitsWestern => 'أرقام إنجليزية (1 2 3)';

  @override
  String get digitsArabicIndic => 'أرقام عربية (١ ٢ ٣)';

  @override
  String get syncStatus => 'حالة المزامنة';

  @override
  String syncPendingCount(int count) {
    return '$count عملية في الانتظار';
  }

  @override
  String get syncAllSynced => 'كله متزامن';

  @override
  String get syncNotConnected => 'غير متصل بالسيرفر (لسه مفيش حساب)';

  @override
  String get version => 'الإصدار';

  @override
  String get defaultCurrency => 'العملة الافتراضية';

  @override
  String get defaultCurrencyValue => 'درهم إماراتي (AED)';

  @override
  String get timezone => 'المنطقة الزمنية';

  @override
  String get timezoneValue => 'آسيا/دبي';

  @override
  String get errorGeneric => 'حصلت مشكلة. جرّب تاني.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get close => 'إغلاق';

  @override
  String get authSignInTitle => 'تسجيل الدخول';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة السر';

  @override
  String get authDisplayName => 'اسمك';

  @override
  String get authSignInCta => 'دخول';

  @override
  String get authSignUpCta => 'إنشاء حساب';

  @override
  String get authSwitchToSignUp => 'أول مرة هنا؟ اعمل حساب جديد';

  @override
  String get authSwitchToSignIn => 'عندك حساب بالفعل؟ سجّل دخولك';

  @override
  String get authCheckEmail =>
      'بعّتنا لك لينك تأكيد على بريدك. افتحه وبعدين سجّل دخولك.';

  @override
  String get homeSignInTitle => 'سجّل دخولك';

  @override
  String get homeSignInBody =>
      'عشان تنشئ بيتكم أو تنضم لبيت العيلة، سجّل دخولك الأول.';

  @override
  String get homeSignInCta => 'تسجيل الدخول';

  @override
  String get householdCreateTitle => 'إنشاء بيت جديد';

  @override
  String get householdNameLabel => 'اسم البيت';

  @override
  String get householdCreateCta => 'إنشاء';

  @override
  String get householdJoinTitle => 'الانضمام لبيت';

  @override
  String get householdInviteCodeLabel => 'كود الدعوة';

  @override
  String get householdJoinCta => 'انضمام';

  @override
  String get householdManageCta => 'إدارة البيت';

  @override
  String get householdMembersTitle => 'أفراد البيت';

  @override
  String get householdInvitationsTitle => 'الدعوات';

  @override
  String get inviteCreateCta => 'دعوة جديدة';

  @override
  String inviteCodeReady(String code) {
    return 'كود الدعوة: $code\n\nالكود بيظهر مرة واحدة بس. ابعته للي عايز ينضم.';
  }

  @override
  String get inviteShareCta => 'مشاركة';

  @override
  String inviteShareText(String code) {
    return 'تعالى على بيتنا في طلبات البيت! كود الدعوة: $code';
  }

  @override
  String get inviteRevokeCta => 'إلغاء الدعوة';

  @override
  String inviteValidUntil(String date) {
    return 'صالحة لحد $date';
  }

  @override
  String get inviteNoneActive => 'مفيش دعوات شغالة دلوقتي';

  @override
  String get roleOwner => 'المالك';

  @override
  String get roleAdmin => 'مشرف';

  @override
  String get roleMember => 'عضو';

  @override
  String get memberMakeAdminCta => 'تعيين مشرف';

  @override
  String get memberMakeMemberCta => 'إلغاء الإشراف';

  @override
  String get memberRemoveCta => 'إزالة من البيت';

  @override
  String get accountSection => 'الحساب';

  @override
  String get signOutCta => 'تسجيل الخروج';

  @override
  String get dialogClose => 'تم';

  @override
  String get errorNetwork => 'مفيش اتصال بالإنترنت';

  @override
  String get errorInvalidCredentials => 'البريد أو كلمة السر غلط';

  @override
  String get errorEmailInUse => 'البريد ده مسجل بالفعل';

  @override
  String get errorInvalidCode => 'الكود غلط أو منتهي';

  @override
  String get errorRateLimited => 'محاولات كتيرة. استنى شوية وجرب تاني';

  @override
  String get errorAlreadyInHousehold => 'أنت بالفعل في بيت';

  @override
  String get errorForbidden => 'مش مسموح بكده';

  @override
  String get errorOwnerMustRemoveMembers => 'المالك لازم يزيل الأفراد الأول';

  @override
  String get startupConnecting => 'جارٍ الاتصال بالخادم…';

  @override
  String get startupErrorTitle => 'تعذّر الاتصال بالخادم';

  @override
  String get startupRetry => 'إعادة المحاولة';

  @override
  String get startupContinueOffline => 'المتابعة دون اتصال';

  @override
  String get offlineBanner => 'وضع عدم الاتصال: بياناتك محلية على هذا الجهاز';

  @override
  String get marketQuickAddHint => 'اكتب اسم الطلب...';

  @override
  String get marketEmptyTitle => 'القائمة فاضية';

  @override
  String get marketEmptyBody =>
      'اكتب اسم أول طلب في خانة الإضافة فوق وهيتسجل فورًا.';

  @override
  String marketPurchasedSection(int count) {
    return 'اتشرى ($count)';
  }

  @override
  String get marketUndo => 'تراجع';

  @override
  String marketItemDeleted(String name) {
    return 'اتحذف \"$name\"';
  }

  @override
  String get marketUrgent => 'ضروري';

  @override
  String get marketNewList => 'قائمة جديدة';

  @override
  String get marketListActions => 'خيارات القائمة';

  @override
  String get marketCopyList => 'نسخ كنص';

  @override
  String get marketShareList => 'مشاركة القائمة';

  @override
  String get marketReuseList => 'إعادة استخدام';

  @override
  String get marketArchiveList => 'أرشفة القائمة';

  @override
  String get marketPreviousLists => 'قوائم سابقة';

  @override
  String get marketListCopied => 'القائمة اتنسخت';

  @override
  String get marketListNameHint => 'اسم القائمة';

  @override
  String get marketCreate => 'إنشاء';

  @override
  String get marketCancel => 'إلغاء';

  @override
  String get marketNoListsBody =>
      'مفيش قوائم لسه. اعمل أول قائمة وابدأ اكتب طلباتكم.';

  @override
  String get marketAddFailed => 'الطلب ماتسجلش. هنحاول تاني أول ما النت يرجع.';

  @override
  String get marketItemEditTitle => 'تعديل الطلب';

  @override
  String get marketQuantity => 'الكمية';

  @override
  String get marketUnit => 'الوحدة';

  @override
  String get marketNotes => 'ملاحظات';

  @override
  String get marketEstimatedPrice => 'السعر التقريبي';

  @override
  String get marketSave => 'حفظ';

  @override
  String get marketMarkBought => 'اتشرى';

  @override
  String get marketRestore => 'رجّعه للقائمة';

  @override
  String get marketCategoryOther => 'أخرى';

  @override
  String get recurringTitle => 'طلبات البيت المتكررة';

  @override
  String get recurringEmpty =>
      'مفيش طلبات متكررة لسه. ضيف أول واحد من الزرار تحت.';

  @override
  String get recurringAdd => 'طلب متكرر جديد';

  @override
  String get recurringNameHint => 'اسم المنتج';

  @override
  String get recurringFrequency => 'التكرار';

  @override
  String get freqDaily => 'كل يوم';

  @override
  String get freqInterval => 'كل عدد من الأيام';

  @override
  String get freqWeekly => 'كل أسبوع';

  @override
  String get freqWeekdays => 'أيام معينة في الأسبوع';

  @override
  String get freqMonthly => 'كل شهر';

  @override
  String get freqSpecificDates => 'تواريخ معينة';

  @override
  String get recurringIntervalDays => 'كل كام يوم؟';

  @override
  String get recurringAutoAdd => 'يضاف للقائمة لوحده';

  @override
  String get recurringAutoAddOff => 'لو مقفول: هيجيلك تذكير تأكد منه';

  @override
  String recurringNext(String date) {
    return 'المرة الجاية: $date';
  }

  @override
  String get recurringPaused => 'متوقف مؤقتًا';

  @override
  String get recurringPause => 'وقف مؤقت';

  @override
  String get recurringResume => 'شغّل تاني';

  @override
  String get recurringSkip => 'عدّي المرة الجاية';

  @override
  String get recurringCancelRule => 'إلغاء التكرار';

  @override
  String get recurringEditTitle => 'تعديل الطلب المتكرر';

  @override
  String get recurringSpecificDatesHint => 'تواريخ مثل: 2026-12-05, 2026-12-20';

  @override
  String get weekdaySun => 'أحد';

  @override
  String get weekdayMon => 'اثنين';

  @override
  String get weekdayTue => 'ثلاثاء';

  @override
  String get weekdayWed => 'أربعاء';

  @override
  String get weekdayThu => 'خميس';

  @override
  String get weekdayFri => 'جمعة';

  @override
  String get weekdaySat => 'سبت';

  @override
  String get shoppingModeTitle => 'وضع التسوق';

  @override
  String get shoppingModeStart => 'ابدأ جولة تسوق';

  @override
  String get shoppingModeStoreHint => 'اسم السوبرماركت (اختياري)';

  @override
  String get shoppingModeBudgetHint => 'ميزانية الجولة (اختياري)';

  @override
  String get shoppingModeStartCta => 'ابدأ';

  @override
  String shoppingModeProgress(int done, int total) {
    return '$done من $total';
  }

  @override
  String shoppingModeEstimated(String amount) {
    return 'التقريبي: $amount';
  }

  @override
  String shoppingModeActual(String amount) {
    return 'الفعلي: $amount';
  }

  @override
  String shoppingModeRemaining(String amount) {
    return 'المتبقي: $amount';
  }

  @override
  String get shoppingModeOverBudget => 'عدّيت الميزانية!';

  @override
  String get shoppingModePause => 'وقف مؤقت';

  @override
  String get shoppingModeResume => 'كمّل';

  @override
  String get shoppingModeFinish => 'إنهاء الجولة';

  @override
  String get shoppingModeActualPriceTitle => 'السعر الفعلي';

  @override
  String shoppingModeRemaining2(int count) {
    return 'لسه ($count)';
  }

  @override
  String shoppingModeDoneSection(int count) {
    return 'في العربية ($count)';
  }

  @override
  String get shoppingModeNoSession =>
      'ابدأ جولة تسوق عشان تشتري بتركيز: شاشة بسيطة، مربعات كبيرة، ومجموع مباشر.';

  @override
  String get shoppingModeFinalizeFailed =>
      'مفيش نت. هنكمل الإنهاء أول ما يرجع.';

  @override
  String marketListReused(String name) {
    return 'اتعملت قائمة جديدة من \"$name\"';
  }
}
