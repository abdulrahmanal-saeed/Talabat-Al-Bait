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
  String get budgetAddExpense => 'أضف مصروف';

  @override
  String get budgetMonthlySpend => 'المصروف المؤكَّد';

  @override
  String get budgetLimit => 'حد الميزانية الشهري';

  @override
  String get budgetSetLimit => 'حدد الميزانية';

  @override
  String get budgetTotalCategory => 'ميزانية البيت';

  @override
  String get budgetRemaining => 'المتبقي';

  @override
  String get budgetOver => 'تجاوزت الميزانية';

  @override
  String get budgetNear => 'اتصرف ٨٠٪ من الميزانية';

  @override
  String get budgetEmpty => 'مفيش مصروفات مؤكَّدة الشهر ده.';

  @override
  String get budgetLabel => 'وصف المصروف';

  @override
  String get budgetAmount => 'المبلغ';

  @override
  String get budgetCurrency => 'رمز العملة';

  @override
  String get budgetCategory => 'التصنيف (اختياري)';

  @override
  String get budgetDate => 'تاريخ الشراء';

  @override
  String get budgetReceiptToggle => 'سجّل فاتورة';

  @override
  String get budgetEditReceipt => 'تصحيح بيانات الفاتورة';

  @override
  String get budgetReceiptMetadataOnly =>
      'عدّل اسم المتجر أو التاريخ المكتوب على الفاتورة. الفاتورة الأصلية والمبلغ المؤكد وشهر المصروف مش هيتغيّروا.';

  @override
  String get budgetReceiptDate => 'التاريخ على الفاتورة';

  @override
  String get budgetReceiptReasonRequired => 'اكتب سبب التصحيح.';

  @override
  String get budgetReceiptHistory => 'سجل تصحيحات الفاتورة';

  @override
  String get budgetReceiptOriginal => 'الفاتورة الأصلية';

  @override
  String get budgetReviewIssue => 'راجع التغيير المرفوض';

  @override
  String get budgetReceiptStale =>
      'حد عدّل الفاتورة قبلك. قارن آخر نسخة بطلبك، وبعدها الغِ الطلب واكتب التصحيح من جديد لو لسه محتاجه.';

  @override
  String get budgetConflictAmount =>
      'الإجمالي المدفوع مختلف عن المبلغ المسجّل. راجع المصروف الموجود قبل إعادة المحاولة. مفيش سجلات اتدمجت.';

  @override
  String get budgetConflictLinks =>
      'الفاتورة أو الجولة مرتبطة بالفعل، أو البيانات بتشير لمصاريف مختلفة. راجع السجلات قبل إعادة المحاولة. مفيش سجلات اتدمجت.';

  @override
  String get budgetRejectedInvalid =>
      'الخادم ما قبلش التغيير. راجع الطلب قبل ما تعيد المحاولة أو تلغيه.';

  @override
  String get budgetRequestedChange => 'التغيير المطلوب';

  @override
  String get budgetExistingExpenses => 'المصاريف الموجودة';

  @override
  String get budgetReceipt => 'الفاتورة';

  @override
  String get budgetStore => 'المحل (اختياري)';

  @override
  String get budgetLine => 'أضف بند للفاتورة';

  @override
  String get budgetLineName => 'اسم البند';

  @override
  String get budgetRemoveLine => 'احذف بند الفاتورة';

  @override
  String get budgetLineAmount => 'إجمالي البند (اختياري)';

  @override
  String get budgetInvalid => 'راجع الوصف والمبلغ ورمز العملة من ٣ حروف.';

  @override
  String get budgetInvalidAdjustment => 'اكتب مبلغ صحيح وسبب التعديل.';

  @override
  String get budgetCancelRejected => 'إلغاء التغيير المرفوض';

  @override
  String get budgetCancelRejectedBody =>
      'الخادم ما حفظش التغيير ده. تلغيه عشان باقي التغييرات تتزامن؟ الطلب الأصلي هيفضل على الموبايل ومش هيتحسب في الإجمالي.';

  @override
  String get budgetBackendRequired =>
      'الميزانية محتاجة بيت متصل بالخادم. النسخة دي مش هتقدر تحفظ مصاريف.';

  @override
  String get budgetPending => 'في انتظار تأكيد المزامنة';

  @override
  String get budgetAttention => 'فيه تغييرات محفوظة ومحتاجة مراجعة.';

  @override
  String get budgetAdjust => 'سجّل تعديل';

  @override
  String get budgetRefund => 'استرداد كامل';

  @override
  String get budgetPartial => 'استرداد جزئي';

  @override
  String get budgetReturn => 'إرجاع';

  @override
  String get budgetCorrection => 'تصحيح (+/−)';

  @override
  String get budgetReason => 'السبب';

  @override
  String get budgetAdjustmentHistory => 'التعديلات';

  @override
  String get budgetPreviousMonth => 'الشهر السابق';

  @override
  String get budgetNextMonth => 'الشهر التالي';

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
  String get foodIdeas => 'أفكار';

  @override
  String get foodRecipes => 'وصفات';

  @override
  String get foodPlanner => 'خطة الأسبوع';

  @override
  String get foodNewIdea => 'أضف فكرة';

  @override
  String get foodNewRecipe => 'وصفة جديدة';

  @override
  String get foodEdit => 'تعديل';

  @override
  String get foodName => 'اسم الأكلة';

  @override
  String get foodRecipeName => 'اسم الوصفة';

  @override
  String get foodCategory => 'التصنيف';

  @override
  String get foodOptional => 'تفاصيل إضافية';

  @override
  String get foodIngredients => 'المكونات';

  @override
  String get foodIngredientName => 'اسم المكوّن';

  @override
  String get foodAddIngredient => 'أضف مكوّن';

  @override
  String get foodRemoveIngredient => 'احذف المكوّن';

  @override
  String get foodUnit => 'الوحدة';

  @override
  String get foodUnitPiece => 'حبة';

  @override
  String get foodUnitGram => 'غ';

  @override
  String get foodUnitKilo => 'كغ';

  @override
  String get foodUnitMilliliter => 'مل';

  @override
  String get foodUnitLiter => 'لتر';

  @override
  String get foodSteps => 'خطوات التحضير';

  @override
  String get foodServings => 'عدد الحصص';

  @override
  String get foodPrepMinutes => 'التحضير (دقيقة)';

  @override
  String get foodCookMinutes => 'الطهي (دقيقة)';

  @override
  String get foodSearch => 'ابحث بالاسم أو التصنيف';

  @override
  String get foodFavorites => 'المفضلة';

  @override
  String get foodAllCategories => 'كل التصنيفات';

  @override
  String get foodRandom => 'اختارلي أكلة';

  @override
  String get foodNoIdeas => 'اكتب اسم الأكلة عشان تضيف أول فكرة.';

  @override
  String get foodNoMatches => 'مفيش أكلات مطابقة للفلاتر.';

  @override
  String get foodNoRecipes => 'اعمل وصفة أو احفظ واحدة من الوصفات الجاهزة.';

  @override
  String get foodStarterRice => 'رز بالليمون والأعشاب';

  @override
  String get foodStarterRiceSteps =>
      'اغسل الرز. سخّن الزيت في حلة بغطا وقلّب الرز، بعدين ضيف المية. سيبه على نار هادية لحد ما يستوي. ريّحه خمس دقايق وبعدين قلّبه مع الأعشاب وعصير الليمون.';

  @override
  String get foodStarterPasta => 'مكرونة بالطماطم والحمص';

  @override
  String get foodStarterPastaSteps =>
      'اسلق المكرونة وسيب شوية من مية السلق. شوّح الطماطم المقطعة في الزيت لحد ما تطرى. ضيف الحمص والمكرونة وشوية من مية السلق وسخّنهم مع بعض.';

  @override
  String get foodStarterYogurt => 'زبادي بالخيار والنعناع';

  @override
  String get foodStarterYogurtSteps =>
      'قطّع الخيار مكعبات ونشّفه. قلّب النعناع المفروم وعصير الليمون مع الزبادي وبعدين ضيف الخيار. برّده قبل التقديم لو عندك وقت.';

  @override
  String get foodRice => 'رز';

  @override
  String get foodOil => 'زيت زيتون';

  @override
  String get foodLemon => 'ليمون';

  @override
  String get foodParsley => 'بقدونس';

  @override
  String get foodWater => 'مية';

  @override
  String get foodPasta => 'مكرونة';

  @override
  String get foodTomato => 'طماطم';

  @override
  String get foodChickpeas => 'حمص مسلوق';

  @override
  String get foodYogurt => 'زبادي سادة';

  @override
  String get foodCucumber => 'خيار';

  @override
  String get foodMint => 'نعناع';

  @override
  String get foodVote => 'صوّت';

  @override
  String foodVotes(int count) {
    return 'الأصوات: $count';
  }

  @override
  String get foodStarterRecipes => 'وصفات جاهزة';

  @override
  String get foodSaveStarter => 'احفظ في وصفاتي';

  @override
  String get foodPlannerEmpty => 'اختار أكلة لأي يوم.';

  @override
  String get foodNoMealsToPlan => 'أضف فكرة أو وصفة عشان تبدأ تخطط.';

  @override
  String get foodSchedule => 'خطط وجبة';

  @override
  String get foodMeal => 'الأكلة';

  @override
  String get foodMealSlot => 'وقت الوجبة';

  @override
  String get foodBreakfast => 'فطار';

  @override
  String get foodLunch => 'غدا';

  @override
  String get foodDinner => 'عشا';

  @override
  String get foodCustomSlot => 'وقت مخصص';

  @override
  String get foodSlotName => 'اسم الوقت';

  @override
  String get foodPreviousWeek => 'الأسبوع السابق';

  @override
  String get foodNextWeek => 'الأسبوع التالي';

  @override
  String get foodReuseWeek => 'كرّر الأسبوع اللي فات';

  @override
  String get foodCooked => 'اتطبخت';

  @override
  String get foodMarkCooked => 'علّم إنها اتطبخت';

  @override
  String get foodRemoveMeal => 'احذف من الخطة';

  @override
  String get foodHistory => 'سجل الأكلات';

  @override
  String get foodHistoryEmpty => 'الأكلات اللي اتطبخت هتظهر هنا.';

  @override
  String get foodShoppingList => 'اعمل قائمة سوق';

  @override
  String get foodShoppingPreview => 'مكونات الأسبوع';

  @override
  String foodShoppingName(String date) {
    return 'وجبات • $date';
  }

  @override
  String get foodShoppingSaved => 'القائمة اتحفظت في السوق.';

  @override
  String get foodShoppingNeedsIngredients =>
      'أضف مكونات لوجبة في الأسبوع ده الأول.';

  @override
  String get foodShoppingQuantityLimit =>
      'إجمالي كمية أحد المكونات كبير جدًا. قسّم الخطة على قوائم أصغر.';

  @override
  String get foodShoppingNeedsHousehold =>
      'انضم لبيت عشان تعمل قائمة سوق مشتركة.';

  @override
  String get foodPending => 'في انتظار المزامنة';

  @override
  String get foodDiscardRejected => 'إلغاء التغيير المرفوض';

  @override
  String get foodDiscardRejectedBody =>
      'الخادم ما حفظش التغيير ده. تلغيه مع أي تغييرات في الأكل لسه ما اتزامنتش وبتعتمد عليه؟ باقي التغييرات هتكمل مزامنة.';

  @override
  String get foodSyncFailed =>
      'تغييرات الأكل محفوظة على الموبايل. اضغط إعادة المحاولة للمزامنة.';

  @override
  String get foodBadIngredient => 'اكتب الاسم والكمية من ٠٫٠١ لحد ٩٩٩٩٫٩٩.';

  @override
  String get foodBadNumbers =>
      'اكتب من ١ إلى ١٠٠ حصة، والوقت من ٠ إلى ١٤٤٠ دقيقة.';

  @override
  String foodListRange(String first, String last) {
    return '$first – $last';
  }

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
  String get marketCopyList => 'نسخ القائمة';

  @override
  String get marketShareList => 'مشاركة القائمة';

  @override
  String get marketReuseList => 'إعادة استخدام القائمة';

  @override
  String get marketArchiveList => 'أرشفة القائمة';

  @override
  String get marketPreviousLists => 'القوائم السابقة';

  @override
  String get marketListCopied => 'تم نسخ القائمة';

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
  String get shoppingCheckoutTitle => 'إنهاء التسوق وتسجيل المصروف';

  @override
  String get shoppingCheckoutConfirmedTotal => 'الإجمالي المدفوع فعلاً';

  @override
  String get shoppingCheckoutNew => 'عملية شراء جديدة';

  @override
  String get shoppingCheckoutLinkReceipt => 'تستخدم الفاتورة الموجودة دي؟';

  @override
  String get shoppingCheckoutDescription => 'جولة تسوق';

  @override
  String get shoppingCheckoutPending =>
      'الإنهاء محفوظ على الموبايل وفي انتظار المزامنة.';

  @override
  String get shoppingCheckoutNeedsAttention =>
      'إنهاء التسوق محتاج مراجعة. افتح الميزانية لإعادة المحاولة أو الإلغاء.';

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
  String get inventory => 'المخزون';

  @override
  String get inventorySetup =>
      'سجّل الدخول وانضم لبيت علشان تستخدم المخزون المشترك.';

  @override
  String get inventoryEmpty => 'المخزون فاضي. ضيف صنف وبعدين سجّل أول دفعة.';

  @override
  String get inventoryAddItem => 'إضافة صنف';

  @override
  String get inventoryItemName => 'اسم الصنف';

  @override
  String get inventoryUnit => 'الوحدة';

  @override
  String get inventoryPieces => 'قطع';

  @override
  String get inventoryKg => 'كجم';

  @override
  String get inventoryL => 'لتر';

  @override
  String get inventoryAddBatch => 'إضافة دفعة';

  @override
  String get inventoryQuantity => 'الكمية';

  @override
  String get inventoryExpiry => 'تاريخ الصلاحية';

  @override
  String get inventoryNoExpiry => 'من غير تاريخ صلاحية';

  @override
  String get inventoryExpired => 'عدّى تاريخ الصلاحية';

  @override
  String get inventoryToday => 'تنتهي الصلاحية النهارده';

  @override
  String get inventorySoon => 'الصلاحية تنتهي خلال ٧ أيام';

  @override
  String get inventoryHave => 'موجود';

  @override
  String get inventoryLow => 'قرب يخلص';

  @override
  String get inventoryOut => 'خلص';

  @override
  String get inventoryUse => 'تسجيل استخدام';

  @override
  String get inventoryCorrect => 'تصحيح الدفعة';

  @override
  String get inventoryDiscard => 'التخلص من الدفعة';

  @override
  String get inventoryDiscardPrompt =>
      'أكد إنك تخلّصت من الكمية الباقية في الدفعة دي.';

  @override
  String get inventoryPending => 'اتحفظ على الجهاز ومستني المزامنة.';

  @override
  String get inventoryRejected =>
      'التغيير ما اتحفظش. راجع المخزون الحالي وجرّب تاني.';

  @override
  String get inventoryStale =>
      'في حد غيّر الدفعة دي. راجع المخزون الحالي قبل ما تحاول تاني.';

  @override
  String get inventoryDuplicate =>
      'الصنف ده ممكن يكون موجود. راجع القائمة قبل ما تضيفه تاني.';

  @override
  String get inventoryRemoveDraft => 'إلغاء المسودة المرفوضة';

  @override
  String get inventoryRetry => 'زامن دلوقتي';

  @override
  String get inventoryInvalid => 'راجع الاسم أو الكمية وجرّب تاني.';

  @override
  String get inventoryLastKnown =>
      'ده آخر مخزون متزامن. التغييرات بتظهر بعد المزامنة.';

  @override
  String get inventoryClearExpiry => 'مسح تاريخ الصلاحية';

  @override
  String get inventoryDetails => 'عرض الكميات';

  @override
  String get inventorySummary => 'إخفاء الكميات';

  @override
  String get inventoryNoBatches => 'مفيش دفعات متبقية.';

  @override
  String get inventoryStockNeeded =>
      'المخزون المتاح ما بيحسبش الدفعات اللي عدّى تاريخ صلاحيتها.';

  @override
  String get inventoryUtcDates =>
      'تواريخ الصلاحية معروضة بتوقيت UTC لأن توقيت البيت مش متاح.';

  @override
  String inventoryExpiryDateValue(String date) {
    return 'الصلاحية: $date';
  }

  @override
  String inventoryBatchQuantity(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String get inventoryFirstSync => 'المخزون مستني أول مزامنة.';

  @override
  String get priceHistory => 'سجل الأسعار';

  @override
  String get priceHistoricalOnly =>
      'ده سجل مشتريات البيت بس، مش أسعار المحلات الحالية.';

  @override
  String get pricePickProduct => 'اختار صنف';

  @override
  String get priceNoProducts => 'ضيف صنف في السوق الأول.';

  @override
  String get priceNoHistory =>
      'مفيش مشتريات مسجلة للصنف ده بالعملة والوحدة دي.';

  @override
  String get priceMostRecent => 'ظاهر أحدث ٥٠ سعر بحد أقصى.';

  @override
  String get priceUnknownStore => 'المحل مش متسجل';

  @override
  String priceNormalized(String amount, String currency, String unit) {
    return '$amount $currency لكل $unit';
  }

  @override
  String get priceLinkLine => 'سجّل في سجل الأسعار';

  @override
  String get pricePackageHint =>
      'اكتب حجم العبوة الواحدة. لو الوحدة قطع، اكتب عدد القطع في العبوة، مش عدد العبوات اللي اشتريتها.';

  @override
  String get pricePackageSize => 'حجم العبوة الواحدة';

  @override
  String get priceGrams => 'جم';

  @override
  String get priceMilliliters => 'مل';

  @override
  String get priceDraftQueued => 'السعر اتحفظ على الجهاز ومستني المزامنة.';

  @override
  String get priceDraftConflict => 'السطر ده مربوط بصنف أو حجم عبوة مختلف.';

  @override
  String get priceRefresh => 'حدّث السجل';

  @override
  String priceLinePaid(String amount) {
    return 'المدفوع في السطر ده: $amount';
  }

  @override
  String get priceOnePiece => 'قطعة';

  @override
  String get offersTitle => 'العروض المحفوظة';

  @override
  String get offersManualOnly =>
      'دي عروض أهل البيت حفظوها. السعر والتوفر مش متأكدين منهم.';

  @override
  String get offersAdd => 'احفظ عرض';

  @override
  String get offersQueued => 'العرض اتحفظ على الجهاز ومستني المزامنة.';

  @override
  String get offersNoList => 'اعمل قائمة تسوّق الأول.';

  @override
  String get offersChooseList => 'اختار قائمة تسوّق';

  @override
  String get offersListSaved => 'الصنف اتضاف لقائمة التسوّق.';

  @override
  String get offersCurrent => 'المحفوظة والقادمة';

  @override
  String get offersArchive => 'العروض المنتهية';

  @override
  String get offersRefresh => 'حدّث العروض';

  @override
  String get offersNoArchive => 'مفيش عروض منتهية.';

  @override
  String get offersEmpty => 'لسه مفيش عروض محفوظة.';

  @override
  String get offersLatest => 'ظاهر أحدث ١٠٠ عرض في القائمة دي.';

  @override
  String offersPriceLabel(String amount) {
    return 'سعر العرض: $amount';
  }

  @override
  String offersOriginalLabel(String amount) {
    return 'السعر الأصلي: $amount';
  }

  @override
  String offersSavings(String amount) {
    return 'التوفير المتوقع: $amount';
  }

  @override
  String offersStartsLabel(String date) {
    return 'يبدأ: $date';
  }

  @override
  String offersEndsLabel(String date) {
    return 'ينتهي: $date';
  }

  @override
  String get offersNotStarted => 'لسه ما بدأش';

  @override
  String get offersExpired => 'انتهى';

  @override
  String get offersUnverifiedSource => 'رابط ضافه حد من البيت، مش متحقق منه';

  @override
  String get offersToList => 'ضيف لقائمة التسوّق';

  @override
  String get offersStore => 'المحل';

  @override
  String get offersStarts => 'تاريخ البداية (اختياري)';

  @override
  String get offersEnds => 'تاريخ النهاية (اختياري)';

  @override
  String get offersSource => 'رابط المصدر (اختياري)';

  @override
  String get offersNotes => 'ملاحظات (اختياري)';

  @override
  String get offersInvalid =>
      'راجع الصنف والمحل والأسعار والتواريخ ورابط المصدر.';

  @override
  String get offersDraftRejected =>
      'في عرض ما اتحفظش. راجع المسودة المرفوضة أو الغيها من الميزانية.';

  @override
  String get offersPending =>
      'في عرض مستني المزامنة، لسه مش ظاهر في القائمة المشتركة.';

  @override
  String get priceComparison => 'مقارنة الأسعار المسجلة';

  @override
  String priceComparisonSample(String count) {
    return 'الحساب من أحدث سطور الفواتير الظاهرة تحت ($count).';
  }

  @override
  String priceComparisonLatest(String rate) {
    return 'أحدث سعر: $rate';
  }

  @override
  String priceComparisonLowest(String rate) {
    return 'أقل سعر: $rate';
  }

  @override
  String priceComparisonHighest(String rate) {
    return 'أعلى سعر: $rate';
  }

  @override
  String priceComparisonAverage(String rate) {
    return 'متوسط السعر لكل سطر مسجّل: $rate';
  }

  @override
  String priceComparisonLowStore(String store) {
    return 'المحل اللي اتسجّل فيه أقل سعر: $store';
  }

  @override
  String get priceTrendTitle => 'تغيّر الأسعار المسجّلة';

  @override
  String get priceTrendBasis =>
      'كل نقطة هي سعر وحدة مسجّل في تاريخ الشراء. الأسعار بالتفصيل تحت.';

  @override
  String get priceTrendOneDay => 'المشتريات دي كلها في نفس اليوم.';

  @override
  String get offersCompare => 'قارن بسجل المشتريات';

  @override
  String get offersCompareHint =>
      'اختار نفس الصنف واكتب إجمالي الكمية اللي سعر العرض بيغطيها. المقارنة مش هتغيّر العرض المحفوظ.';

  @override
  String get offersCompareBasis =>
      'نفس الصنف والعملة والوحدة. العرض مش متحقق منه، والسعر التاني من مشتريات سابقة.';

  @override
  String offersLastRecorded(String rate) {
    return 'أحدث شراء مسجّل: $rate';
  }

  @override
  String get receiptStockAdd => 'ضيف للمخزون';

  @override
  String get receiptStockConfirm =>
      'اختار صنف من المخزون واكتب الكمية الفعلية بوحدته. الفاتورة والمصروف مش هيتغيروا. كل سطر يتضاف مرة واحدة.';

  @override
  String get receiptStockNoItems => 'ضيف الصنف المناسب في المخزون الأول.';

  @override
  String get receiptStockChoose => 'اختار صنف من المخزون';

  @override
  String get receiptStockDuplicate =>
      'السطر ده اتضاف للمخزون قبل كده. مفيش كمية جديدة اتضافت.';

  @override
  String get receiptStockQueued =>
      'الإضافة اتحفظت على الجهاز ومستنية مزامنة المخزون.';

  @override
  String receiptStockReference(String quantity) {
    return 'الكمية المكتوبة في الفاتورة: $quantity';
  }

  @override
  String get inventoryEditItem => 'تعديل الصنف';

  @override
  String get inventoryMovements => 'سجل الحركة';

  @override
  String get inventoryNoMovements => 'لسه مفيش حركة.';

  @override
  String get inventoryMovementsOffline => 'ما قدرناش نحمّل سجل الحركة.';

  @override
  String inventoryLowStockThreshold(String unit) {
    return 'حد المخزون المنخفض ($unit)، اختياري';
  }

  @override
  String get inventoryRecentMovements => 'آخر ٥٠ حركة';

  @override
  String inventoryExpiryChanged(String before, String after) {
    return 'الصلاحية: $before ← $after';
  }

  @override
  String get inventoryStorageLocation => 'مكان التخزين';

  @override
  String get inventoryFridge => 'التلاجة';

  @override
  String get inventoryFreezer => 'الفريزر';

  @override
  String get inventoryKitchen => 'المطبخ';

  @override
  String get inventoryPantry => 'خزانة الأكل';

  @override
  String get inventoryBathroom => 'الحمّام';

  @override
  String get inventoryCleaning => 'أدوات التنظيف';

  @override
  String get inventoryCustomLocation => 'مكان تاني';

  @override
  String get inventoryCustomLocationName => 'اسم المكان';

  @override
  String get inventoryCustomLocationRequired => 'اكتب اسم المكان.';

  @override
  String get inventoryNoLocation => 'من غير مكان';

  @override
  String get inventoryStockNote => 'ملاحظات المخزون';

  @override
  String get priceSaveWithReceipt => 'هيسجّل السعر مع حفظ الفاتورة';

  @override
  String get priceSavedWithReceipt => 'متسجّل في سجل الأسعار';

  @override
  String get priceRemoveFromReceipt => 'إلغاء ربط السعر';

  @override
  String get pricePaidLineRequired => 'المدفوع للبند (مطلوب)';

  @override
  String get inventoryRestockShopping => 'ضيف لقائمة التسوّق';

  @override
  String get inventoryShoppingListsUnavailable =>
      'ما قدرناش نحمّل قوائم التسوّق. جرّب تاني.';

  @override
  String inventoryRestockHint(String item) {
    return 'ضيف $item كبند جديد. تقدر تحدد كمية الشرا من القائمة.';
  }

  @override
  String get tasksHome => 'مهام البيت';

  @override
  String get tasksAdd => 'ضيف مهمة';

  @override
  String get tasksTitle => 'عنوان المهمة';

  @override
  String get tasksTitleRequired => 'اكتب عنوان لحد ١٢٠ حرف.';

  @override
  String get tasksSetup => 'سجّل دخولك وانضم لبيت عشان تستخدم المهام المشتركة.';

  @override
  String get tasksSyncNote =>
      'دي آخر مهام اتزامنت. التغييرات بتظهر بعد المزامنة.';

  @override
  String get tasksSync => 'زامن المهام';

  @override
  String get tasksChange => 'تغيير في مهمة';

  @override
  String get tasksPending => 'مستني المزامنة';

  @override
  String get tasksStale => 'المهمة اتغيّرت. راجع حالتها الحالية.';

  @override
  String get tasksRejected => 'ما قدرناش نحفظ التغيير ده.';

  @override
  String get tasksEmpty => 'لسه مفيش مهام.';

  @override
  String get tasksFirstSync => 'مستني أول مزامنة.';

  @override
  String get tasksCompleted => 'خلصت';

  @override
  String get tasksOpen => 'لسه مفتوحة';

  @override
  String get tasksEdit => 'تعديل المهمة';

  @override
  String get tasksDescription => 'وصف (اختياري)';

  @override
  String get tasksNotes => 'ملاحظات (اختياري)';

  @override
  String get tasksCategory => 'الفئة (اختياري)';

  @override
  String get tasksPriority => 'الأولوية';

  @override
  String get tasksNoPriority => 'من غير أولوية';

  @override
  String get tasksNormalPriority => 'عادية';

  @override
  String get tasksHighPriority => 'أولوية عالية';

  @override
  String get tasksAssignees => 'الأعضاء المكلّفين (اختياري)';

  @override
  String get tasksMembersUnavailable => 'ما قدرناش نحمّل قائمة الأعضاء.';

  @override
  String get tasksRemoveUnavailable =>
      'شيل الأعضاء اللي خرجوا من البيت من المهمة';

  @override
  String tasksAssignedCount(int count) {
    return 'المكلّفين: $count';
  }

  @override
  String get tasksDueHeading => 'الموعد (اختياري)';

  @override
  String tasksDueHouseholdTime(String zone) {
    return 'المواعيد بتوقيت البيت: $zone';
  }

  @override
  String get tasksDueDate => 'يوم التسليم';

  @override
  String get tasksDueTime => 'وقت التسليم (اختياري)';

  @override
  String get tasksClearDueDate => 'شيل يوم ووقت التسليم';

  @override
  String get tasksClearDueTime => 'شيل وقت التسليم';

  @override
  String get tasksScheduled => 'المهام المفتوحة بمواعيد';

  @override
  String get tasksNoScheduled => 'مفيش مهام مفتوحة ليها موعد.';

  @override
  String get tasksMoreActions => 'خيارات المهمة';

  @override
  String get tasksHistory => 'سجل إكمال المهمة';

  @override
  String get tasksHistoryEmpty => 'لسه مفيش إكمال أو إعادة فتح مسجّلة.';

  @override
  String get tasksHistoryUnavailable => 'ما قدرناش نحمّل سجل إكمال المهمة.';

  @override
  String get tasksHistoryLimit => 'آخر ٥٠ تغيير · بتوقيت الجهاز ده';

  @override
  String get tasksReopened => 'اتفتحت تاني';

  @override
  String get tasksMemberUnavailable => 'اسم العضو مش متاح';

  @override
  String get tasksRepeat => 'التكرار (اختياري)';

  @override
  String get tasksRepeatDaily => 'يومي';

  @override
  String get tasksRepeatWeekly => 'أسبوعي';

  @override
  String get tasksRepeatMonthly => 'شهري';

  @override
  String get tasksRepeatCustom => 'فترة تكرار مخصّصة';

  @override
  String get tasksRepeatNone => 'من غير تكرار';

  @override
  String get tasksRepeatDays => 'عدد الأيام بين كل مرة';

  @override
  String get tasksRepeatDaysError => 'اكتب عدد صحيح من ١ لحد ٣٦٥.';

  @override
  String get tasksRepeatHint =>
      'لما تكمّل المهمة، المرة الجاية بتتحسب من موعدها الحالي.';

  @override
  String tasksRepeatEveryDays(int count) {
    return 'كل $count يوم';
  }

  @override
  String get monthReportTitle => 'التقرير المالي الشهري';

  @override
  String get monthReportUnavailable => 'تقرير هذا البيت غير متاح.';

  @override
  String get reportRangeTitle => 'الإنفاق حسب الفترة';

  @override
  String get reportRangeTotal => 'الإنفاق المؤكد في هذه الفترة';

  @override
  String get reportRangePick => 'اختار التواريخ';

  @override
  String get reportRangeScope =>
      'صافي المصاريف المؤكدة بالعملة المحددة حسب تاريخ الشراء الأصلي. قد تكون المزامنة غير مكتملة. لا يغيّر هذا التقرير الميزانيات الشهرية أو ملفات التصدير.';

  @override
  String reportRangeDates(String start, String end) {
    return 'من $start إلى $end، شامل اليومين';
  }

  @override
  String get reportRangeNoData =>
      'لا توجد مصاريف مؤكدة في هذه الفترة على الجهاز.';

  @override
  String get reportRangeChart => 'الإنفاق المسجّل حسب اليوم';

  @override
  String get reportRangeChartScope =>
      'تظهر الأيام التي فيها سجلات فقط. الأشرطة لها نفس نقطة الصفر والمقياس. مرّر الرسم لعرض أيام أكثر، أو اضغط على يوم لإبراز مبلغه.';

  @override
  String reportRangeSelected(String day, String amount) {
    return 'المحدد: $day، $amount';
  }

  @override
  String get monthReportCache =>
      'يعتمد على السجلات المؤكدة التي تمت مزامنتها مع هذا الجهاز. قد تكون بيانات الشهر غير مكتملة. المسودات غير مشمولة.';

  @override
  String get reportDailySpendTitle => 'متوسط الإنفاق اليومي المسجّل';

  @override
  String reportDailySpendValue(String amount, String days) {
    return '$amount يوميًا على مدى $days يومًا تقويميًا';
  }

  @override
  String get monthReportEmpty =>
      'لا توجد مصاريف مؤكدة لهذا الشهر على هذا الجهاز.';

  @override
  String get monthReportPrevious => 'مصاريف الشهر السابق';

  @override
  String get monthReportChange => 'الفرق عن الشهر السابق';

  @override
  String get monthReportCategories => 'المصاريف حسب الفئة';

  @override
  String get monthReportUncategorized => 'بدون فئة';

  @override
  String get monthReportLimitUse => 'نسبة استخدام الميزانية (مقرّبة)';

  @override
  String monthReportPercent(String number) {
    return '$number٪';
  }

  @override
  String get monthReportStores => 'المصاريف حسب متجر الفاتورة';

  @override
  String get monthReportUnknownStore => 'المتجر غير مسجل في الفاتورة';

  @override
  String get annualComparisonTitle => 'نفس الشهور من السنة السابقة';

  @override
  String get annualComparisonScope =>
      'من يناير حتى الشهر المحدد في كل سنة. الأرقام من سجلات هذا الجهاز، وقد لا يكون الشهر المحدد انتهى بعد.';

  @override
  String get annualComparisonNoData => 'لا توجد سجلات';

  @override
  String annualComparisonYearAmount(String year, String amount) {
    return '$year: $amount';
  }

  @override
  String get reportCsvShare => 'مشاركة CSV';

  @override
  String get reportCsvShareWarning =>
      'الملف يحتوي على إجمالي مصاريف البيت والميزانية والفئات وأسماء متاجر الفواتير. اختر التطبيق والمستلم بنفسك. اختر تطبيقًا تثق به لحفظ هذا الملف أو إرساله.';

  @override
  String get reportCsvChooseApp => 'اختيار التطبيق';

  @override
  String get reportXlsxShare => 'مشاركة Excel';

  @override
  String get reportPdfShare => 'مشاركة PDF';

  @override
  String get receiptReportTitle => 'الفواتير المسجلة';

  @override
  String get receiptReportScope =>
      'يُحسب عدد الفواتير المتزامنة حسب التاريخ والعملة. يُحسب الاسم المطابق مرة واحدة في الشهر. البنود والأسماء لا تمثّل كميات أو هويات منتجات مؤكدة.';

  @override
  String get receiptReportEmpty =>
      'لا توجد فواتير متزامنة لهذا الشهر وهذه العملة.';

  @override
  String get receiptReportCount => 'الفواتير';

  @override
  String get receiptReportLineCount => 'البنود المسجلة في الفواتير';

  @override
  String get receiptReportDistinctNames =>
      'أسماء المنتجات المختلفة في الفواتير';

  @override
  String get pantrySuggestionTitle => 'وصفات تناسب المخزون';

  @override
  String get pantrySuggestionScope =>
      'يُطابق أسماء المكونات والوحدات والكميات مع المخزون المتزامن. لا يشمل الدفعات التي تجاوزت تاريخ الصلاحية المسجل. تأكد من الموجود قبل الطبخ.';

  @override
  String get pantrySuggestionEmpty =>
      'لا توجد وصفات محفوظة مطابقة في هذه القائمة.';

  @override
  String get pantrySuggestionUnavailable => 'المخزون أو تاريخ البيت غير متاح.';

  @override
  String get mealFavoritesReportTitle => 'مفضلاتي في خطة هذا الشهر';

  @override
  String get mealFavoritesReportScope =>
      'حتى عشر أكلات من خطة هذا الشهر ضمن مفضلاتك الحالية. لا يعرض هذا القسم تفضيلات الأعضاء الآخرين.';

  @override
  String get mealFavoritesReportEmpty =>
      'لا توجد مفضلات متزامنة ضمن الأكلات المخططة.';

  @override
  String get mealFavoritesReportUnavailable =>
      'بعض تفاصيل الأكلات المفضلة غير متاحة على هذا الجهاز.';

  @override
  String get mealEstimateTitle => 'قدّر تكلفة المكونات الناقصة';

  @override
  String get mealEstimateScope =>
      'يعتمد على الوصفة والمخزون المتزامنين. اختار الصنف المطابق لكل مكوّن ناقص. التقدير يستخدم آخر سعر مدفوع مؤكّد للكمية المطلوبة، مش سعر شراء العبوة الكاملة حاليًا.';

  @override
  String mealEstimateNeeded(String amount) {
    return 'المطلوب: $amount';
  }

  @override
  String mealEstimateMissing(String amount) {
    return 'الناقص: $amount';
  }

  @override
  String get mealEstimateStockUnknown =>
      'لا يمكن تأكيد الكمية الصالحة من المخزون.';

  @override
  String get mealEstimatePickProduct => 'اختار الصنف المطابق';

  @override
  String mealEstimateSource(String amount, String date) {
    return 'التقدير $amount، حسب فاتورة بتاريخ $date.';
  }

  @override
  String get mealEstimateNoPrice => 'لا يوجد سعر مؤكد مطابق محدد.';

  @override
  String mealEstimateTotal(String amount) {
    return 'التكلفة التقديرية للكميات الناقصة: $amount';
  }

  @override
  String get mealEstimateNoTotal =>
      'مفيش إجمالي لحد ما تتحدد تكلفة كل المكونات الناقصة.';

  @override
  String get mealEstimateUnavailable =>
      'تحتاج وصفة متزامنة وبيانات مخزون موثوقة.';

  @override
  String get mealReportTitle => 'الوجبات المسجلة';

  @override
  String get mealReportUnavailable => 'سجلات الوجبات غير متاحة.';

  @override
  String get mealReportScope =>
      'يعرض الوجبات المتزامنة حسب يومها في الخطة. يشمل عدد الوجبات المطبوخة ما سُجّل كمطبوخ حتى إذا كان الطبخ في يوم آخر. العملة لا تؤثر على العدد.';

  @override
  String get mealReportEmpty =>
      'لا توجد وجبات مخططة متزامنة لهذا الشهر على هذا الجهاز.';

  @override
  String get mealReportPlanned => 'الوجبات المخططة';

  @override
  String get mealReportCooked => 'سُجّلت كمطبوخة';

  @override
  String get taskReportTitle => 'المهام المستحقة في هذا الشهر';

  @override
  String get taskReportUnavailable => 'سجلات المهام المتزامنة غير متاحة.';

  @override
  String get taskReportScope =>
      'يعرض آخر حالة متزامنة للمهام المستحقة في الشهر المحدد. يشمل التكرار المهام المفتوحة أو المكتملة. المهام بلا موعد والتغييرات المعلّقة غير مشمولة.';

  @override
  String get taskReportEmpty => 'لا توجد مهام متزامنة مستحقة في هذا الشهر.';

  @override
  String get taskReportRepeating => 'متكررة';

  @override
  String get monthPriceChangesTitle => 'أكبر تغيّرات الأسعار المسجّلة';

  @override
  String get monthPriceChangesScope =>
      'حتى خمسة تغيّرات بنسبة 10٪ أو أكثر عن الشهر السابق. يقارن متوسط السعر المدفوع للعبوة من الفواتير المؤكدة لنفس الصنف والمتجر وحجم العبوة. لا يقيس الخصومات أو التوفير.';

  @override
  String get monthPriceChangesUnavailable => 'مقارنات الأسعار غير متاحة.';

  @override
  String get monthPriceChangesNoComparable =>
      'لا توجد أسعار مؤكدة قابلة للمقارنة بين الشهرين.';

  @override
  String get monthPriceChangesNone =>
      'لم تتغيّر الأسعار المسجّلة القابلة للمقارنة بنسبة 10٪ أو أكثر.';

  @override
  String monthPriceChangesPack(String store, String size, String unit) {
    return '$store · $size $unit لكل عبوة';
  }

  @override
  String monthPriceChangesRates(String before, String after) {
    return 'السابق: $before. المحدد: $after.';
  }

  @override
  String monthPriceChangesUp(String rate) {
    return 'ارتفاع $rate';
  }

  @override
  String monthPriceChangesDown(String rate) {
    return 'انخفاض $rate';
  }

  @override
  String monthPriceChangesSample(String before, String after) {
    return 'بنود الفواتير: $before في السابق، و$after في المحدد.';
  }

  @override
  String get tripReportTitle => 'جولات التسوق';

  @override
  String get tripReportAverage => 'متوسط تكلفة الجولة المسجّلة';

  @override
  String tripReportAverageBasis(
    String amount,
    String priced,
    String completed,
  ) {
    return '$amount، محسوب من $priced من أصل $completed جولات مكتملة';
  }

  @override
  String tripReportNoCost(String currency) {
    return 'لا توجد تكاليف مؤكدة للجولات بعملة $currency.';
  }

  @override
  String get tripReportStores => 'المتاجر الأكثر زيارة';

  @override
  String get tripReportStoreScope =>
      'حتى خمسة أسماء متاجر مسجّلة في جولات مكتملة. يُحسب كل اسم كما كُتب.';

  @override
  String get tripReportUnnamed => 'جولات دون متجر مسجّل';

  @override
  String get tripReportScope =>
      'عدد جولات التسوق المؤكدة التي انتهت خلال الشهر المحدد بتوقيت البيت، بغض النظر عن العملة. لا يشمل التسوق خارج التطبيق.';

  @override
  String get tripReportUnavailable =>
      'عدد الجولات غير متاح. اتصل بالإنترنت وحاول مرة أخرى.';

  @override
  String get tripReportCompleted => 'اكتملت في التطبيق';

  @override
  String get inventoryReportActivity => 'حركة المخزون هذا الشهر';

  @override
  String get inventoryReportActivityScope =>
      'عدد حركات دفعات المخزون المؤكدة خلال الشهر بتوقيت البيت. التخلص بعد تاريخ الصلاحية المسجّل لا يحدد سبب التخلص.';

  @override
  String get inventoryReportActivityAdded => 'إضافات الدفعات';

  @override
  String get inventoryReportActivityUsed => 'عمليات استخدام الدفعات';

  @override
  String get inventoryReportActivityCorrected => 'تصحيحات الدفعات';

  @override
  String get inventoryReportActivityDiscarded => 'عمليات التخلص من الدفعات';

  @override
  String get inventoryReportActivityProducts => 'أصناف مختلفة تم التخلص منها';

  @override
  String get inventoryReportActivityPast =>
      'عمليات التخلص بعد تاريخ الصلاحية المسجّل';

  @override
  String get inventoryReportActivityUnavailable =>
      'بيانات حركة المخزون غير متاحة.';

  @override
  String get stockReportTitle => 'صلاحية المخزون الحالي';

  @override
  String get stockReportUnavailable => 'المخزون المتزامن غير متاح.';

  @override
  String get stockReportScope =>
      'يحسب الدفعات الموجودة في المخزون المتزامن على الجهاز حسب تاريخ اليوم بتوقيت البيت، بغض النظر عن شهر التقرير المحدد. هذه تواريخ مسجلة وليست تقديرًا لسلامة الطعام أو الهدر.';

  @override
  String get stockReportSoon => 'الصلاحية تنتهي اليوم أو خلال ٧ أيام';

  @override
  String get stockReportPast => 'تجاوزت الصلاحية المسجلة';

  @override
  String get stockReportUnknown => 'بلا تاريخ صلاحية مسجل';

  @override
  String get taskBackupTitle => 'نسخ المهام واسترجاعها';

  @override
  String get taskBackupScopeLabel =>
      'لمالك هذا البيت. تشمل النسخة المهام المؤكدة فقط، وليس المصاريف أو المخزون أو سجل المهام. يمكن إضافة المهام الناقصة لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.';

  @override
  String get taskBackupExport => 'تصدير نسخة المهام';

  @override
  String get taskBackupPrivacy =>
      'يحتوي الملف على عناوين المهام وملاحظاتها ومعرّفات الأعضاء. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.';

  @override
  String get taskBackupPick => 'اختيار نسخة لمعاينة الاسترجاع';

  @override
  String get taskBackupPreview => 'معاينة استرجاع المهام';

  @override
  String get taskBackupPreviewScope =>
      'لم يتغيّر شيء. راجع الأعداد قبل الاسترجاع.';

  @override
  String taskBackupPreviewMissing(int count) {
    return 'المهام الناقصة: $count';
  }

  @override
  String taskBackupPreviewUnchanged(int count) {
    return 'المهام المطابقة: $count';
  }

  @override
  String taskBackupPreviewConflicts(int count) {
    return 'تغيّرت منذ النسخ: $count';
  }

  @override
  String taskBackupPreviewUnavailable(int count) {
    return 'بيانات مرتبطة غير متاحة: $count';
  }

  @override
  String get taskBackupBlocked =>
      'لن تُسترجع أي مهام من هذا الملف ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة.';

  @override
  String get taskBackupRestoreConfirm => 'استرجاع المهام الناقصة';

  @override
  String get taskBackupInvalid =>
      'لا يمكن استخدام نسخة المهام. تأكد من نوع الملف والبيت.';

  @override
  String get taskBackupStale =>
      'تغيّرت المهام بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get taskBackupUnavailable =>
      'نسخ المهام غير متاح. تحقق من الاتصال وصلاحيتك في البيت.';

  @override
  String taskBackupRestored(int count) {
    return 'المهام المسترجعة: $count';
  }

  @override
  String get taskBackupOpen => 'إدارة نسخ المهام';

  @override
  String get backupSettingsSection => 'نسخ البيت الاحتياطية';

  @override
  String get recipeBackupOpen => 'إدارة نسخ الوصفات والأفكار';

  @override
  String get recipeBackupTitle => 'نسخ الوصفات والأفكار';

  @override
  String get recipeBackupScope =>
      'لمالك هذا البيت. تشمل النسخة الوصفات وأفكار الأكل المؤكدة، وليس خطط الوجبات أو المفضلة أو التصويت. يمكن استرجاع الناقص لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.';

  @override
  String get recipeBackupExport => 'تصدير الوصفات والأفكار';

  @override
  String get recipeBackupPrivacy =>
      'يحتوي الملف على وصفات وأفكار أكل وملاحظات ومعرّفات أصحابها. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.';

  @override
  String get recipeBackupPreview => 'معاينة استرجاع الوصفات والأفكار';

  @override
  String recipeBackupMissing(int count) {
    return 'الوصفات والأفكار الناقصة: $count';
  }

  @override
  String recipeBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String get recipeBackupBlocked =>
      'لن تُسترجع أي وصفات أو أفكار ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة.';

  @override
  String get recipeBackupRestore => 'استرجاع الوصفات والأفكار الناقصة';

  @override
  String recipeBackupRestored(int count) {
    return 'السجلات المسترجعة: $count';
  }

  @override
  String get recipeBackupUnavailable =>
      'نسخ الوصفات غير متاح. تحقق من الاتصال وصلاحيتك في البيت.';

  @override
  String get recipeBackupStale =>
      'تغيّرت الوصفات أو الأفكار بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get recipeBackupInvalid =>
      'لا يمكن استخدام نسخة الوصفات. تأكد من نوع الملف والبيت.';

  @override
  String get mealBackupOpen => 'إدارة نسخ الوجبات';

  @override
  String get mealBackupTitle => 'نسخ الوجبات واسترجاعها';

  @override
  String get mealBackupScope =>
      'لمالك هذا البيت. تشمل النسخة خطط الوجبات المؤكدة وما إذا تم طهيها. الوصفات وأفكار الأكل لها نسخة منفصلة. يمكن استرجاع الوجبات الناقصة لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.';

  @override
  String get mealBackupExport => 'تصدير نسخة الوجبات';

  @override
  String get mealBackupPrivacy =>
      'يحتوي الملف على خطط وجبات وتواريخ ومعرّفات من طهوا الوجبات. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.';

  @override
  String get mealBackupPreview => 'معاينة استرجاع الوجبات';

  @override
  String mealBackupMissing(int count) {
    return 'الوجبات الناقصة: $count';
  }

  @override
  String mealBackupUnchanged(int count) {
    return 'الوجبات المطابقة: $count';
  }

  @override
  String mealBackupConflicts(int count) {
    return 'وجبات أو مواعيد متعارضة: $count';
  }

  @override
  String get mealBackupBlocked =>
      'لن تُسترجع أي وجبات ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة. استرجع الوصفة أو فكرة الأكل المطلوبة أولًا.';

  @override
  String get mealBackupRestore => 'استرجاع الوجبات الناقصة';

  @override
  String mealBackupRestored(int count) {
    return 'الوجبات المسترجعة: $count';
  }

  @override
  String get mealBackupUnavailable =>
      'نسخ الوجبات غير متاح. تحقق من الاتصال وصلاحيتك في البيت.';

  @override
  String get mealBackupStale =>
      'تغيّرت الوجبات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get mealBackupInvalid =>
      'لا يمكن استخدام نسخة الوجبات. تأكد من نوع الملف والبيت.';

  @override
  String get inventoryBackupOpen => 'إدارة نسخ المخزون';

  @override
  String get inventoryBackupTitle => 'نسخ المخزون واسترجاعه';

  @override
  String get inventoryBackupScope =>
      'تشمل النسخة أصناف المخزون المؤكدة ودفعاتها وسجل حركتها. يمكن للمالك استرجاع السجلات الناقصة لنفس البيت فقط إذا لم تُسجّل تغييرات في المخزون منذ النسخ. يلزم اتصال بالإنترنت.';

  @override
  String get inventoryBackupExport => 'تصدير نسخة المخزون';

  @override
  String get inventoryBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على سجلات مخزون خاصة وروابط لبنود الإيصالات، دون مبالغها أو صورها. احفظه في مكان تثق به.';

  @override
  String get inventoryBackupPreview => 'معاينة استرجاع المخزون';

  @override
  String inventoryBackupMissing(int count) {
    return 'الأصناف أو الدفعات الناقصة: $count';
  }

  @override
  String inventoryBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String inventoryBackupConflicts(int count) {
    return 'الأصناف أو الدفعات المتعارضة: $count';
  }

  @override
  String inventoryBackupUnresolved(int count) {
    return 'روابط ناقصة أو حركة مخزون أحدث: $count';
  }

  @override
  String get inventoryBackupBlocked =>
      'لن يُسترجع المخزون من هذا الملف. قد تكون حركة المخزون تغيّرت، أو توجد سجلات مطلوبة ناقصة أو متعارضة.';

  @override
  String get inventoryBackupRestore => 'استرجاع سجلات المخزون الناقصة';

  @override
  String inventoryBackupRestored(int count) {
    return 'سجلات المخزون المسترجعة: $count';
  }

  @override
  String get inventoryBackupUnavailable =>
      'نسخ المخزون غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.';

  @override
  String get inventoryBackupStale =>
      'تغيّر المخزون بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get inventoryBackupInvalid =>
      'لا يمكن استخدام نسخة المخزون. تأكد من نوع الملف والبيت وحجمه.';

  @override
  String get budgetBackupOpen => 'إدارة نسخ حدود الميزانية';

  @override
  String get budgetBackupTitle => 'نسخ حدود الميزانية واسترجاعها';

  @override
  String get budgetBackupScope =>
      'تشمل النسخة حدود الميزانية الشهرية المؤكدة، دون المصروفات أو الإيصالات أو المبالغ المستردة. يمكن للمالك استرجاع الحدود الناقصة لنفس البيت فقط. لن يُسترجع حدّ تغيّر منذ النسخ. يلزم اتصال بالإنترنت.';

  @override
  String get budgetBackupExport => 'تصدير حدود الميزانية';

  @override
  String get budgetBackupPrivacy =>
      'يحتوي الملف على حدود ميزانية وفئات ومعرّفات خاصة. الملف غير مشفّر، فاحفظه في مكان تثق به.';

  @override
  String get budgetBackupPreview => 'معاينة استرجاع حدود الميزانية';

  @override
  String budgetBackupMissing(int count) {
    return 'الحدود الناقصة: $count';
  }

  @override
  String budgetBackupUnchanged(int count) {
    return 'الحدود المطابقة: $count';
  }

  @override
  String budgetBackupConflicts(int count) {
    return 'حدود ميزانية متعارضة: $count';
  }

  @override
  String get budgetBackupBlocked =>
      'لن تُسترجع حدود الميزانية ما دامت هناك تعارضات أو روابط ناقصة أو تعديلات أحدث.';

  @override
  String get budgetBackupRestore => 'استرجاع الحدود الناقصة';

  @override
  String budgetBackupRestored(int count) {
    return 'الحدود المسترجعة: $count';
  }

  @override
  String get budgetBackupUnavailable =>
      'نسخ حدود الميزانية غير متاح. تحقق من الاتصال وصلاحيتك في البيت.';

  @override
  String get budgetBackupStale =>
      'تغيّرت حدود الميزانية بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get budgetBackupInvalid =>
      'لا يمكن استخدام نسخة حدود الميزانية. تأكد من نوع الملف والبيت.';

  @override
  String get expenseBackupOpen => 'إدارة نسخ المصروفات المستقلة';

  @override
  String get expenseBackupTitle => 'نسخ المصروفات المستقلة';

  @override
  String get expenseBackupScope =>
      'تشمل النسخة المصروفات المؤكدة غير المرتبطة بإيصال أو مشوار تسوق، مع المبالغ المستردة والتعديلات عليها. يمكن للمالك استرجاع المصروفات الناقصة لنفس البيت فقط. يلزم اتصال بالإنترنت.';

  @override
  String get expenseBackupExport => 'تصدير المصروفات المستقلة';

  @override
  String get expenseBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على مبالغ وأسماء مصروفات وملاحظات خاصة. احفظه في مكان تثق به. لا يشمل الإيصالات أو مشاوير التسوق.';

  @override
  String get expenseBackupPreview => 'معاينة استرجاع المصروفات';

  @override
  String expenseBackupMissing(int count) {
    return 'المصروفات الناقصة: $count';
  }

  @override
  String expenseBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String expenseBackupConflicts(int count) {
    return 'مشتريات متعارضة: $count';
  }

  @override
  String get expenseBackupBlocked =>
      'لن تُسترجع مصروفات إذا تعارضت عملية شراء، أو وُجد تعديل أحدث، أو تعذّر التحقق من سجلاتها الأصلية.';

  @override
  String get expenseBackupRestore => 'استرجاع المصروفات الناقصة';

  @override
  String expenseBackupRestored(int count) {
    return 'المصروفات المسترجعة: $count';
  }

  @override
  String get expenseBackupUnavailable =>
      'نسخ المصروفات المستقلة غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.';

  @override
  String get expenseBackupStale =>
      'تغيّرت المصروفات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get expenseBackupInvalid =>
      'لا يمكن استخدام نسخة المصروفات. تأكد من نوع الملف والبيت.';

  @override
  String get receiptPurchaseBackupOpen => 'إدارة نسخ المشتريات بإيصالات';

  @override
  String get receiptPurchaseBackupTitle => 'نسخ المشتريات بإيصالات';

  @override
  String get receiptPurchaseBackupScope =>
      'تشمل النسخة المشتريات المؤكدة المرتبطة بإيصالات وبنودها وتعديلاتها المسجلة. لا تشمل الصور أو المشتريات المرتبطة بمشوار تسوق. يمكن استرجاع المشتريات الناقصة لنفس البيت. يلزم اتصال بالإنترنت.';

  @override
  String get receiptPurchaseBackupExport => 'تصدير المشتريات بإيصالات';

  @override
  String get receiptPurchaseBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على تفاصيل الإيصالات والمبالغ والتعديلات ومعرّفات أصحابها. احفظه في مكان تثق به. لا يشمل صور الإيصالات.';

  @override
  String get receiptPurchaseBackupPreview =>
      'معاينة استرجاع المشتريات بإيصالات';

  @override
  String receiptPurchaseBackupMissing(int count) {
    return 'المشتريات الناقصة: $count';
  }

  @override
  String receiptPurchaseBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String receiptPurchaseBackupConflicts(int count) {
    return 'مشتريات متعارضة: $count';
  }

  @override
  String get receiptPurchaseBackupBlocked =>
      'لن يتم الاسترجاع إذا تعارضت مشتريات، أو تغيّرت السجلات المالية منذ النسخ، أو ارتبط إيصال بالمخزون أو بمشوار تسوق.';

  @override
  String get receiptPurchaseBackupRestore => 'استرجاع المشتريات الناقصة';

  @override
  String receiptPurchaseBackupRestored(int count) {
    return 'المشتريات المسترجعة: $count';
  }

  @override
  String get receiptPurchaseBackupUnavailable =>
      'نسخ المشتريات بإيصالات غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.';

  @override
  String get receiptPurchaseBackupStale =>
      'تغيّرت السجلات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get receiptPurchaseBackupInvalid =>
      'لا يمكن استخدام نسخة المشتريات بإيصالات. تأكد من نوع الملف والبيت.';

  @override
  String get shoppingExportOpen => 'تصدير بيانات التسوق';

  @override
  String get shoppingExportTitle => 'تصدير بيانات التسوق';

  @override
  String get shoppingExportScope =>
      'لمالك البيت. يشمل القوائم والمنتجات وعناصر التسوق وجداول الشراء المتكرر والمشاوير المتزامنة. الملف للرجوع إليه فقط، ولا يمكن استرجاع القوائم أو إعادة تشغيل الجداول منه. لا يشمل تفاصيل الإيصالات أو كلمات المرور أو الصور.';

  @override
  String get shoppingExportAction => 'اختيار مكان التصدير';

  @override
  String get shoppingExportPrivacy =>
      'يحتوي هذا الملف غير المشفّر على تفاصيل التسوق والتكاليف ومعرّفات الأعضاء. احفظه في مكان تثق به. لن يتم إرسال البيانات تلقائيًا.';

  @override
  String get shoppingExportUnavailable =>
      'تصدير التسوق غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.';

  @override
  String get shoppingBackupOpen => 'إدارة نسخ قوائم التسوق';

  @override
  String get shoppingBackupTitle => 'نسخ قوائم التسوق';

  @override
  String get shoppingBackupScope =>
      'تشمل النسخة المنتجات والقوائم المؤكدة والعناصر غير المرتبطة بجدول شراء متكرر. لا تشمل المشاوير أو الإيصالات المرتبطة أو الصور أو الباركود. يمكن استرجاع السجلات الناقصة لنفس البيت دون التراجع عن الحذف. يلزم اتصال بالإنترنت.';

  @override
  String get shoppingBackupExport => 'تصدير نسخة قوائم التسوق';

  @override
  String get shoppingBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على أسماء قوائم وملاحظات وأسعار ومعرّفات أعضاء خاصة. احفظه في مكان تثق به.';

  @override
  String get shoppingBackupPreview => 'معاينة استرجاع قوائم التسوق';

  @override
  String shoppingBackupMissing(int count) {
    return 'سجلات التسوق الناقصة: $count';
  }

  @override
  String shoppingBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String shoppingBackupConflicts(int count) {
    return 'سجلات التسوق المتعارضة: $count';
  }

  @override
  String get shoppingBackupBlocked =>
      'لن تُسترجع سجلات ما دامت هناك تعارضات أو سجلات محذوفة أو أحدث أو روابط ناقصة.';

  @override
  String get shoppingBackupRestore => 'استرجاع سجلات التسوق الناقصة';

  @override
  String shoppingBackupRestored(int count) {
    return 'سجلات التسوق المسترجعة: $count';
  }

  @override
  String get shoppingBackupUnavailable =>
      'نسخ التسوق غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.';

  @override
  String get shoppingBackupStale =>
      'تغيّرت سجلات التسوق بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get shoppingBackupInvalid =>
      'لا يمكن استخدام نسخة التسوق. تأكد من نوع الملف والبيت.';

  @override
  String get tripBackupOpen => 'إدارة نسخ مشاوير التسوق المكتملة';

  @override
  String get tripBackupTitle => 'نسخ المشاوير المكتملة';

  @override
  String get tripBackupScope =>
      'تشمل النسخة مشاوير التسوق المكتملة وسجلات الدفع المؤكدة إن وُجدت. لا تشمل المشاوير الجارية أو المتوقفة مؤقتًا أو صور الإيصالات. يسترجع السجل الناقص لنفس البيت دون إعادة الدفع. يلزم اتصال بالإنترنت.';

  @override
  String get tripBackupExport => 'تصدير المشاوير المكتملة';

  @override
  String get tripBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على سجل التسوق وتفاصيل الإيصالات والمبالغ ومعرّفات الأعضاء. احفظه في مكان تثق به.';

  @override
  String get tripBackupPreview => 'معاينة استرجاع المشاوير المكتملة';

  @override
  String tripBackupMissing(int count) {
    return 'سجلات المشاوير الناقصة: $count';
  }

  @override
  String tripBackupUnchanged(int count) {
    return 'السجلات المطابقة: $count';
  }

  @override
  String tripBackupConflicts(int count) {
    return 'سجلات مشاوير متعارضة: $count';
  }

  @override
  String get tripBackupBlocked =>
      'لن تُسترجع المشاوير إذا نقصت سجلات التأكيد، أو استُخدم إيصال للمخزون، أو وُجدت بيانات أحدث أو متعارضة.';

  @override
  String get tripBackupRestore => 'استرجاع سجلات المشاوير الناقصة';

  @override
  String tripBackupRestored(int count) {
    return 'سجلات المشاوير المسترجعة: $count';
  }

  @override
  String get tripBackupUnavailable =>
      'نسخ المشاوير غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.';

  @override
  String get tripBackupStale =>
      'تغيّرت سجلات المشاوير بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get tripBackupInvalid =>
      'لا يمكن استخدام نسخة المشاوير. تأكد من نوع الملف والبيت.';

  @override
  String get recurringBackupOpen => 'إدارة نسخ الشراء المتكرر';

  @override
  String get recurringBackupTitle => 'نسخ الشراء المتكرر';

  @override
  String get recurringBackupScope =>
      'تشمل النسخة قواعد الشراء المتكرر المؤكدة وسجل مرات تشغيلها. تبقى القاعدة متوقفة بعد الاسترجاع ولا تعيد أي مرة سابقة. يمكن للمالك اختيار موعد مستقبلي من الجداول المسترجعة. لنفس البيت فقط.';

  @override
  String get recurringBackupExport => 'تصدير نسخة الشراء المتكرر';

  @override
  String get recurringBackupPrivacy =>
      'يحتوي هذا الملف غير المشفّر على جداول شراء وتكاليف ومعرّفات أعضاء خاصة. احفظه في مكان تثق به.';

  @override
  String get recurringBackupPreview => 'معاينة استرجاع جداول الشراء';

  @override
  String recurringBackupMissing(int count) {
    return 'الجداول الناقصة: $count';
  }

  @override
  String recurringBackupUnchanged(int count) {
    return 'الجداول المطابقة: $count';
  }

  @override
  String recurringBackupConflicts(int count) {
    return 'الجداول المتعارضة: $count';
  }

  @override
  String get recurringBackupBlocked =>
      'لن تُسترجع الجداول إذا وُجدت روابط ناقصة أو سجلات أحدث أو تعارضات.';

  @override
  String get recurringBackupRestore => 'استرجاع الجداول وهي متوقفة';

  @override
  String recurringBackupRestored(int count) {
    return 'الجداول المسترجعة وهي متوقفة: $count';
  }

  @override
  String get recurringBackupUnavailable =>
      'نسخ جداول الشراء غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.';

  @override
  String get recurringBackupStale =>
      'تغيّرت الجداول بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.';

  @override
  String get recurringBackupInvalid =>
      'لا يمكن استخدام نسخة الجداول. تأكد من نوع الملف والبيت.';

  @override
  String get recoveredSchedulesOpen => 'الجداول المسترجعة';

  @override
  String get recoveredSchedulesScope =>
      'لن تعمل الجداول المسترجعة حتى تختار وتؤكد موعدًا مستقبليًا بتوقيت البيت. لن تُعاد المواعيد السابقة.';

  @override
  String get recoveredSchedulesEmpty =>
      'لا توجد جداول مسترجعة نشطة بانتظار تحديد موعد بدء.';

  @override
  String get recoveredSchedulesChoose => 'اختيار الموعد';

  @override
  String get recoveredSchedulesStart => 'البدء من هذا الموعد';

  @override
  String recoveredSchedulesConfirm(String stamp, String timezone) {
    return 'هل تريد تشغيل هذا الجدول من $stamp ($timezone)؟ لن تُعاد المواعيد السابقة.';
  }

  @override
  String get recoveredSchedulesInvalid =>
      'اختر موعدًا مستقبليًا يطابق القاعدة بتوقيت البيت الحالي، ثم حاول مرة أخرى.';

  @override
  String get shareRecipe => 'مشاركة الوصفة';

  @override
  String get shareReceiptSummary => 'مشاركة ملخص الإيصال';

  @override
  String get shareReceiptTotal => 'إجمالي الإيصال';

  @override
  String get shareExactTextPrivacy =>
      'راجع النص قبل مشاركته. اختر التطبيق والمستلم على جهازك. لن يُرسل شيء تلقائيًا.';

  @override
  String get monthReportRecorders => 'المصروفات حسب من سجّلها';

  @override
  String get monthReportRecordersScope =>
      'تُنسب المصروفات لمن سجّلها، وليس بالضرورة لمن دفعها. تُحسب المبالغ المستردة والتصحيحات مع المصروف الأصلي.';

  @override
  String get monthReportRecorderUnknown => 'عضو غير متاح أو غير مسجل';

  @override
  String get monthReportYou => 'أنت';

  @override
  String get receiptFrequencyTitle => 'الأكثر ظهورًا في الإيصالات';

  @override
  String get receiptFrequencyScope =>
      'حتى خمسة أسماء في الشهر والعملة المحددين، حسب عدد الإيصالات. يُحسب الاسم مرة واحدة في كل إيصال. يعتمد العدّ على الاسم المسجل، وليس هوية المنتج أو الكميات أو زيارات المتجر.';

  @override
  String get receiptFrequencyProducts => 'المنتجات حسب عدد الإيصالات';

  @override
  String get receiptFrequencyStores => 'المتاجر حسب عدد الإيصالات';

  @override
  String get mealFrequencyTitle => 'الأكثر تسجيلًا كمطهو';

  @override
  String get mealFrequencyScope =>
      'حتى خمس وجبات محفوظة بحسب عدد مرات تسجيلها كمطهوة في الشهر المخطط لها. الأسماء من الوصفات والأفكار المتزامنة.';

  @override
  String get mealFrequencyUnavailable =>
      'بعض أسماء الوجبات أو كلها غير متاحة على هذا الجهاز.';

  @override
  String get receiptDiscountTitle => 'الخصم المسجّل';

  @override
  String get receiptDiscountEdit => 'تعديل الخصم المسجّل';

  @override
  String get receiptDiscountScope =>
      'قيمة الخصم كما هي مكتوبة في الإيصال. لا تغيّر الإجمالي المدفوع أو أي مصروف.';

  @override
  String get receiptDiscountInvalid =>
      'اكتب مبلغًا صحيحًا أو اتركه فارغًا لحذف السجل.';

  @override
  String get receiptDiscountUnavailable => 'الخصم المسجّل غير متاح الآن.';

  @override
  String get receiptDiscountNotRecorded => 'لا يوجد خصم مسجّل على هذا الإيصال.';

  @override
  String get receiptDiscountCheckSave =>
      'تعذّر حفظ الخصم. راجع الإيصال وحاول مرة أخرى.';

  @override
  String get receiptDiscountMonthTitle => 'خصومات الإيصالات المسجّلة';

  @override
  String receiptDiscountCoverage(
    Object total,
    Object recorded,
    Object receipts,
  ) {
    return '$total مسجّلة على $recorded من $receipts إيصالات مؤكدة.';
  }

  @override
  String get receiptDiscountMonthEmpty => 'لا توجد خصومات مسجّلة لهذا الشهر.';

  @override
  String get mealEstimateHistoryTitle => 'تقديرات الأكلات المحفوظة';

  @override
  String get mealEstimateHistoryScope =>
      'تقديرات المكونات الناقصة المحفوظة فقط. لا تمثّل التكلفة الفعلية للوجبات.';

  @override
  String get mealEstimateHistoryEmpty =>
      'لا توجد تقديرات محفوظة لهذا الشهر وهذه العملة.';

  @override
  String get mealEstimateHistoryUnavailable =>
      'التقديرات المحفوظة غير متاحة الآن.';

  @override
  String get mealEstimateHistoryUnknown => 'الوصفة غير متاحة على هذا الجهاز';

  @override
  String mealEstimateSavedAt(Object date, Object ingredients) {
    return 'حُفظ $date · $ingredients مكونات تم التحقق منها';
  }

  @override
  String get mealEstimatePlanOpen => 'تقدير هذه الوجبة';

  @override
  String get mealEstimateSave => 'احفظ التقدير';

  @override
  String get mealEstimateSaveDone => 'تم حفظ التقدير.';

  @override
  String get mealEstimateSaveError =>
      'تعذّر تأكيد الحفظ. راجع التقدير الحالي قبل المحاولة مرة أخرى.';

  @override
  String get mealEstimateWeekOpen => 'تقدير مشتريات الأسبوع';

  @override
  String get mealEstimateWeekScope =>
      'يجمع مكونات وجبات الأسبوع المتزامنة المقررة من اليوم ولم تُعلّم كمطبوخة. يُحسب المخزون مرة واحدة، ويُستبعد ما تنتهي صلاحيته قبل آخر وجبة. هذا تقدير للكميات الناقصة، وليس مصروفًا فعليًا أو سعر العبوات الكاملة.';

  @override
  String get mealEstimateWeekIncomplete =>
      'بعض الوجبات المخططة ليس لها مكونات متزامنة. لا يوجد تقدير للأسبوع بعد.';

  @override
  String get mealEstimateWeekEmpty =>
      'لا توجد وجبات قادمة غير مطبوخة في هذا الأسبوع.';

  @override
  String mealEstimateWeekUsesThrough(Object date) {
    return 'يُحسب المخزون الصالح حتى $date.';
  }

  @override
  String get notificationInboxTitle => 'الإشعارات';

  @override
  String get notificationInboxUnavailable =>
      'سجّل الدخول إلى بيتك لعرض الإشعارات.';

  @override
  String get notificationInboxError =>
      'تعذّر تحديث الإشعارات. جرّب تحديث القائمة.';

  @override
  String get notificationInboxRefresh => 'تحديث';

  @override
  String get notificationInboxReadAll => 'تحديد الكل كمقروء';

  @override
  String get notificationInboxReadOne => 'تحديد كمقروء';

  @override
  String get notificationInboxEmpty => 'لا توجد إشعارات بعد.';

  @override
  String get notificationInboxMore => 'عرض الإشعارات الأقدم';

  @override
  String get notificationInboxShopping => 'طلب جديد في السوق';

  @override
  String get notificationInboxRecurring => 'تذكير بمشتريات متكررة';

  @override
  String get notificationInboxMeal => 'تحديث خطة الأكل';

  @override
  String get notificationInboxBudget => 'تحديث الميزانية';

  @override
  String get notificationInboxGeneric => 'تحديث في البيت';

  @override
  String get notificationPrefsTitle => 'إعدادات الإشعارات';

  @override
  String get notificationPrefsScope =>
      'اختَر التحديثات التي تريد استقبالها. التغييرات لا تمسح سجل الإشعارات.';

  @override
  String get notificationPrefsQuiet => 'ساعات الهدوء';

  @override
  String notificationPrefsZone(Object zone) {
    return 'يتأجل إرسال الإشعارات في ساعات الهدوء حسب توقيت $zone.';
  }

  @override
  String get notificationPrefsStart => 'تبدأ';

  @override
  String get notificationPrefsEnd => 'تنتهي';

  @override
  String get notificationPrefsUnset => 'غير محدد';

  @override
  String get notificationPrefsClear => 'إيقاف ساعات الهدوء';

  @override
  String get notificationPrefsInvalid =>
      'اختر وقتين مختلفين أو أوقف ساعات الهدوء.';

  @override
  String get notificationPrefsConflict =>
      'تعذّر تأكيد الحفظ. حدّث الصفحة للتحقق من أي تغييرات من الهاتف الآخر.';

  @override
  String get notificationPrefsGroup => 'تجميع تحديثات السوق';

  @override
  String get notificationPrefsGroupScope =>
      'اجمع إضافات وتعديلات السوق العادية في فترات من خمس دقائق. الطلبات العاجلة مش بتتجمع، وكل تحديث بيفضل في سجل الإشعارات.';

  @override
  String get notificationEventIdea => 'فكرة أكلة جديدة';

  @override
  String get notificationEventVote => 'تصويت على وجبة';

  @override
  String get notificationEventReceipt => 'إيصال جديد';

  @override
  String get notificationEventExpense => 'مصروف جديد';

  @override
  String get notificationEventTask => 'تم تعيين مهمة لك';

  @override
  String get notificationEventTrip => 'اكتملت جولة السوق';

  @override
  String get notificationShoppingUrgent => 'طلب سوق عاجل';

  @override
  String get notificationShoppingEdit => 'اتعدل طلب في السوق';

  @override
  String get notificationEventMealUpcoming => 'وجبة مخططة لبكرة';

  @override
  String get notificationEventTaskDue => 'موعد مهمة قرب';

  @override
  String get notificationEventTaskOverdue => 'مهمة فات موعدها';

  @override
  String get notificationEventStockLow => 'مخزون البيت قرب يخلص';

  @override
  String get notificationEventStockExpiring => 'تذكير بصلاحية منتجات المخزون';

  @override
  String get notificationEventOfferExpiring => 'تذكير بانتهاء عروض محفوظة';

  @override
  String get notificationEventMonthReport => 'التقرير الشهري متاح';

  @override
  String get notificationEventInvitation => 'تم قبول دعوة البيت';

  @override
  String get homeAttention => 'محتاج انتباه';

  @override
  String get homeAllGood => 'كل حاجة تمام النهارده';

  @override
  String homeTasksOverdue(String count) {
    return '$count مهام متأخرة';
  }

  @override
  String homeTasksToday(String count) {
    return '$count مهام النهارده';
  }

  @override
  String homeStockOut(String count) {
    return '$count أصناف خلصت من المخزون';
  }

  @override
  String homeStockLow(String count) {
    return '$count أصناف قرب تخلص';
  }

  @override
  String homeStockExpiring(String count) {
    return '$count أصناف صلاحيتها قربت تنتهي';
  }

  @override
  String homeStockExpired(String count) {
    return '$count أصناف منتهية الصلاحية';
  }

  @override
  String homeShoppingPending(String count) {
    return '$count أصناف مستنية في قوائم التسوق';
  }

  @override
  String homeShoppingUrgent(String count) {
    return '$count منهم عاجل';
  }

  @override
  String get homeMealsTitle => 'وجبات النهارده';

  @override
  String get homeNoMeals => 'مفيش وجبة متخططة النهارده';

  @override
  String get homePlanMeal => 'خطط وجبة';

  @override
  String get homeMealCooked => 'اتطبخت';

  @override
  String get homeBudgetTitle => 'ميزانية الشهر';

  @override
  String homeBudgetSpent(String amount) {
    return 'صرفتوا $amount';
  }

  @override
  String homeBudgetOfLimit(String limit) {
    return 'من حد $limit';
  }

  @override
  String get homeBudgetNoSpend => 'لسه مفيش مصروفات الشهر ده';

  @override
  String homeBudgetOver(String amount) {
    return 'عدّيتوا الحد بـ $amount';
  }

  @override
  String get homeManageHousehold => 'إدارة البيت';
}
