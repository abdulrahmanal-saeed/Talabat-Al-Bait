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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'طلبات البيت'**
  String get appName;

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabMarket.
  ///
  /// In ar, this message translates to:
  /// **'السوق'**
  String get tabMarket;

  /// No description provided for @tabFood.
  ///
  /// In ar, this message translates to:
  /// **'الأكل'**
  String get tabFood;

  /// No description provided for @tabBudget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get tabBudget;

  /// No description provided for @budgetAddExpense.
  ///
  /// In ar, this message translates to:
  /// **'أضف مصروف'**
  String get budgetAddExpense;

  /// No description provided for @budgetMonthlySpend.
  ///
  /// In ar, this message translates to:
  /// **'المصروف المؤكَّد'**
  String get budgetMonthlySpend;

  /// No description provided for @budgetLimit.
  ///
  /// In ar, this message translates to:
  /// **'حد الميزانية الشهري'**
  String get budgetLimit;

  /// No description provided for @budgetSetLimit.
  ///
  /// In ar, this message translates to:
  /// **'حدد الميزانية'**
  String get budgetSetLimit;

  /// No description provided for @budgetTotalCategory.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية البيت'**
  String get budgetTotalCategory;

  /// No description provided for @budgetRemaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get budgetRemaining;

  /// No description provided for @budgetOver.
  ///
  /// In ar, this message translates to:
  /// **'تجاوزت الميزانية'**
  String get budgetOver;

  /// No description provided for @budgetNear.
  ///
  /// In ar, this message translates to:
  /// **'اتصرف ٨٠٪ من الميزانية'**
  String get budgetNear;

  /// No description provided for @budgetEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مصروفات مؤكَّدة الشهر ده.'**
  String get budgetEmpty;

  /// No description provided for @budgetLabel.
  ///
  /// In ar, this message translates to:
  /// **'وصف المصروف'**
  String get budgetLabel;

  /// No description provided for @budgetAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get budgetAmount;

  /// No description provided for @budgetCurrency.
  ///
  /// In ar, this message translates to:
  /// **'رمز العملة'**
  String get budgetCurrency;

  /// No description provided for @budgetCategory.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف (اختياري)'**
  String get budgetCategory;

  /// No description provided for @budgetDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الشراء'**
  String get budgetDate;

  /// No description provided for @budgetReceiptToggle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل فاتورة'**
  String get budgetReceiptToggle;

  /// No description provided for @budgetEditReceipt.
  ///
  /// In ar, this message translates to:
  /// **'تصحيح بيانات الفاتورة'**
  String get budgetEditReceipt;

  /// No description provided for @budgetReceiptMetadataOnly.
  ///
  /// In ar, this message translates to:
  /// **'عدّل اسم المتجر أو التاريخ المكتوب على الفاتورة. الفاتورة الأصلية والمبلغ المؤكد وشهر المصروف مش هيتغيّروا.'**
  String get budgetReceiptMetadataOnly;

  /// No description provided for @budgetReceiptDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ على الفاتورة'**
  String get budgetReceiptDate;

  /// No description provided for @budgetReceiptReasonRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سبب التصحيح.'**
  String get budgetReceiptReasonRequired;

  /// No description provided for @budgetReceiptHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل تصحيحات الفاتورة'**
  String get budgetReceiptHistory;

  /// No description provided for @budgetReceiptOriginal.
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة الأصلية'**
  String get budgetReceiptOriginal;

  /// No description provided for @budgetReviewIssue.
  ///
  /// In ar, this message translates to:
  /// **'راجع التغيير المرفوض'**
  String get budgetReviewIssue;

  /// No description provided for @budgetReceiptStale.
  ///
  /// In ar, this message translates to:
  /// **'حد عدّل الفاتورة قبلك. قارن آخر نسخة بطلبك، وبعدها الغِ الطلب واكتب التصحيح من جديد لو لسه محتاجه.'**
  String get budgetReceiptStale;

  /// No description provided for @budgetConflictAmount.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي المدفوع مختلف عن المبلغ المسجّل. راجع المصروف الموجود قبل إعادة المحاولة. مفيش سجلات اتدمجت.'**
  String get budgetConflictAmount;

  /// No description provided for @budgetConflictLinks.
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة أو الجولة مرتبطة بالفعل، أو البيانات بتشير لمصاريف مختلفة. راجع السجلات قبل إعادة المحاولة. مفيش سجلات اتدمجت.'**
  String get budgetConflictLinks;

  /// No description provided for @budgetRejectedInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الخادم ما قبلش التغيير. راجع الطلب قبل ما تعيد المحاولة أو تلغيه.'**
  String get budgetRejectedInvalid;

  /// No description provided for @budgetRequestedChange.
  ///
  /// In ar, this message translates to:
  /// **'التغيير المطلوب'**
  String get budgetRequestedChange;

  /// No description provided for @budgetExistingExpenses.
  ///
  /// In ar, this message translates to:
  /// **'المصاريف الموجودة'**
  String get budgetExistingExpenses;

  /// No description provided for @budgetReceipt.
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة'**
  String get budgetReceipt;

  /// No description provided for @budgetStore.
  ///
  /// In ar, this message translates to:
  /// **'المحل (اختياري)'**
  String get budgetStore;

  /// No description provided for @budgetLine.
  ///
  /// In ar, this message translates to:
  /// **'أضف بند للفاتورة'**
  String get budgetLine;

  /// No description provided for @budgetLineName.
  ///
  /// In ar, this message translates to:
  /// **'اسم البند'**
  String get budgetLineName;

  /// No description provided for @budgetRemoveLine.
  ///
  /// In ar, this message translates to:
  /// **'احذف بند الفاتورة'**
  String get budgetRemoveLine;

  /// No description provided for @budgetLineAmount.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي البند (اختياري)'**
  String get budgetLineAmount;

  /// No description provided for @budgetInvalid.
  ///
  /// In ar, this message translates to:
  /// **'راجع الوصف والمبلغ ورمز العملة من ٣ حروف.'**
  String get budgetInvalid;

  /// No description provided for @budgetInvalidAdjustment.
  ///
  /// In ar, this message translates to:
  /// **'اكتب مبلغ صحيح وسبب التعديل.'**
  String get budgetInvalidAdjustment;

  /// No description provided for @budgetCancelRejected.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التغيير المرفوض'**
  String get budgetCancelRejected;

  /// No description provided for @budgetCancelRejectedBody.
  ///
  /// In ar, this message translates to:
  /// **'الخادم ما حفظش التغيير ده. تلغيه عشان باقي التغييرات تتزامن؟ الطلب الأصلي هيفضل على الموبايل ومش هيتحسب في الإجمالي.'**
  String get budgetCancelRejectedBody;

  /// No description provided for @budgetBackendRequired.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية محتاجة بيت متصل بالخادم. النسخة دي مش هتقدر تحفظ مصاريف.'**
  String get budgetBackendRequired;

  /// No description provided for @budgetPending.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار تأكيد المزامنة'**
  String get budgetPending;

  /// No description provided for @budgetAttention.
  ///
  /// In ar, this message translates to:
  /// **'فيه تغييرات محفوظة ومحتاجة مراجعة.'**
  String get budgetAttention;

  /// No description provided for @budgetAdjust.
  ///
  /// In ar, this message translates to:
  /// **'سجّل تعديل'**
  String get budgetAdjust;

  /// No description provided for @budgetRefund.
  ///
  /// In ar, this message translates to:
  /// **'استرداد كامل'**
  String get budgetRefund;

  /// No description provided for @budgetPartial.
  ///
  /// In ar, this message translates to:
  /// **'استرداد جزئي'**
  String get budgetPartial;

  /// No description provided for @budgetReturn.
  ///
  /// In ar, this message translates to:
  /// **'إرجاع'**
  String get budgetReturn;

  /// No description provided for @budgetCorrection.
  ///
  /// In ar, this message translates to:
  /// **'تصحيح (+/−)'**
  String get budgetCorrection;

  /// No description provided for @budgetReason.
  ///
  /// In ar, this message translates to:
  /// **'السبب'**
  String get budgetReason;

  /// No description provided for @budgetAdjustmentHistory.
  ///
  /// In ar, this message translates to:
  /// **'التعديلات'**
  String get budgetAdjustmentHistory;

  /// No description provided for @budgetPreviousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر السابق'**
  String get budgetPreviousMonth;

  /// No description provided for @budgetNextMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر التالي'**
  String get budgetNextMonth;

  /// No description provided for @tabOurHome.
  ///
  /// In ar, this message translates to:
  /// **'بيتنا'**
  String get tabOurHome;

  /// No description provided for @quickAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة سريعة'**
  String get quickAdd;

  /// No description provided for @quickAddShoppingItem.
  ///
  /// In ar, this message translates to:
  /// **'منتج للسوق'**
  String get quickAddShoppingItem;

  /// No description provided for @quickAddFoodIdea.
  ///
  /// In ar, this message translates to:
  /// **'فكرة أكل'**
  String get quickAddFoodIdea;

  /// No description provided for @quickAddTask.
  ///
  /// In ar, this message translates to:
  /// **'مهمة بيت'**
  String get quickAddTask;

  /// No description provided for @quickAddReceipt.
  ///
  /// In ar, this message translates to:
  /// **'فاتورة'**
  String get quickAddReceipt;

  /// No description provided for @quickAddExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get quickAddExpense;

  /// No description provided for @quickAddInventory.
  ///
  /// In ar, this message translates to:
  /// **'منتج في المخزون'**
  String get quickAddInventory;

  /// No description provided for @comingSoonTitle.
  ///
  /// In ar, this message translates to:
  /// **'قريبًا'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In ar, this message translates to:
  /// **'الميزة دي لسه مش شغالة. هتتفعّل في {phase}.'**
  String comingSoonBody(String phase);

  /// No description provided for @phase3.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 3'**
  String get phase3;

  /// No description provided for @phase4.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 4'**
  String get phase4;

  /// No description provided for @phase5.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 5'**
  String get phase5;

  /// No description provided for @phase7.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 7'**
  String get phase7;

  /// No description provided for @phase2.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 2'**
  String get phase2;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة البيت'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'هتظهر هنا بيانات بيتكم الحقيقية بعد إنشاء البيت وتسجيل الدخول (المرحلة 2).'**
  String get homeEmptyBody;

  /// No description provided for @marketTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلبات السوق'**
  String get marketTitle;

  /// No description provided for @foodTitle.
  ///
  /// In ar, this message translates to:
  /// **'هناكل إيه؟'**
  String get foodTitle;

  /// No description provided for @foodIdeas.
  ///
  /// In ar, this message translates to:
  /// **'أفكار'**
  String get foodIdeas;

  /// No description provided for @foodRecipes.
  ///
  /// In ar, this message translates to:
  /// **'وصفات'**
  String get foodRecipes;

  /// No description provided for @foodPlanner.
  ///
  /// In ar, this message translates to:
  /// **'خطة الأسبوع'**
  String get foodPlanner;

  /// No description provided for @foodNewIdea.
  ///
  /// In ar, this message translates to:
  /// **'أضف فكرة'**
  String get foodNewIdea;

  /// No description provided for @foodNewRecipe.
  ///
  /// In ar, this message translates to:
  /// **'وصفة جديدة'**
  String get foodNewRecipe;

  /// No description provided for @foodEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get foodEdit;

  /// No description provided for @foodName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الأكلة'**
  String get foodName;

  /// No description provided for @foodRecipeName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الوصفة'**
  String get foodRecipeName;

  /// No description provided for @foodCategory.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get foodCategory;

  /// No description provided for @foodOptional.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل إضافية'**
  String get foodOptional;

  /// No description provided for @foodIngredients.
  ///
  /// In ar, this message translates to:
  /// **'المكونات'**
  String get foodIngredients;

  /// No description provided for @foodIngredientName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المكوّن'**
  String get foodIngredientName;

  /// No description provided for @foodAddIngredient.
  ///
  /// In ar, this message translates to:
  /// **'أضف مكوّن'**
  String get foodAddIngredient;

  /// No description provided for @foodRemoveIngredient.
  ///
  /// In ar, this message translates to:
  /// **'احذف المكوّن'**
  String get foodRemoveIngredient;

  /// No description provided for @foodUnit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة'**
  String get foodUnit;

  /// No description provided for @foodUnitPiece.
  ///
  /// In ar, this message translates to:
  /// **'حبة'**
  String get foodUnitPiece;

  /// No description provided for @foodUnitGram.
  ///
  /// In ar, this message translates to:
  /// **'غ'**
  String get foodUnitGram;

  /// No description provided for @foodUnitKilo.
  ///
  /// In ar, this message translates to:
  /// **'كغ'**
  String get foodUnitKilo;

  /// No description provided for @foodUnitMilliliter.
  ///
  /// In ar, this message translates to:
  /// **'مل'**
  String get foodUnitMilliliter;

  /// No description provided for @foodUnitLiter.
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get foodUnitLiter;

  /// No description provided for @foodSteps.
  ///
  /// In ar, this message translates to:
  /// **'خطوات التحضير'**
  String get foodSteps;

  /// No description provided for @foodServings.
  ///
  /// In ar, this message translates to:
  /// **'عدد الحصص'**
  String get foodServings;

  /// No description provided for @foodPrepMinutes.
  ///
  /// In ar, this message translates to:
  /// **'التحضير (دقيقة)'**
  String get foodPrepMinutes;

  /// No description provided for @foodCookMinutes.
  ///
  /// In ar, this message translates to:
  /// **'الطهي (دقيقة)'**
  String get foodCookMinutes;

  /// No description provided for @foodSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو التصنيف'**
  String get foodSearch;

  /// No description provided for @foodFavorites.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get foodFavorites;

  /// No description provided for @foodAllCategories.
  ///
  /// In ar, this message translates to:
  /// **'كل التصنيفات'**
  String get foodAllCategories;

  /// No description provided for @foodRandom.
  ///
  /// In ar, this message translates to:
  /// **'اختارلي أكلة'**
  String get foodRandom;

  /// No description provided for @foodNoIdeas.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الأكلة عشان تضيف أول فكرة.'**
  String get foodNoIdeas;

  /// No description provided for @foodNoMatches.
  ///
  /// In ar, this message translates to:
  /// **'مفيش أكلات مطابقة للفلاتر.'**
  String get foodNoMatches;

  /// No description provided for @foodNoRecipes.
  ///
  /// In ar, this message translates to:
  /// **'اعمل وصفة أو احفظ واحدة من الوصفات الجاهزة.'**
  String get foodNoRecipes;

  /// No description provided for @foodStarterRice.
  ///
  /// In ar, this message translates to:
  /// **'رز بالليمون والأعشاب'**
  String get foodStarterRice;

  /// No description provided for @foodStarterRiceSteps.
  ///
  /// In ar, this message translates to:
  /// **'اغسل الرز. سخّن الزيت في حلة بغطا وقلّب الرز، بعدين ضيف المية. سيبه على نار هادية لحد ما يستوي. ريّحه خمس دقايق وبعدين قلّبه مع الأعشاب وعصير الليمون.'**
  String get foodStarterRiceSteps;

  /// No description provided for @foodStarterPasta.
  ///
  /// In ar, this message translates to:
  /// **'مكرونة بالطماطم والحمص'**
  String get foodStarterPasta;

  /// No description provided for @foodStarterPastaSteps.
  ///
  /// In ar, this message translates to:
  /// **'اسلق المكرونة وسيب شوية من مية السلق. شوّح الطماطم المقطعة في الزيت لحد ما تطرى. ضيف الحمص والمكرونة وشوية من مية السلق وسخّنهم مع بعض.'**
  String get foodStarterPastaSteps;

  /// No description provided for @foodStarterYogurt.
  ///
  /// In ar, this message translates to:
  /// **'زبادي بالخيار والنعناع'**
  String get foodStarterYogurt;

  /// No description provided for @foodStarterYogurtSteps.
  ///
  /// In ar, this message translates to:
  /// **'قطّع الخيار مكعبات ونشّفه. قلّب النعناع المفروم وعصير الليمون مع الزبادي وبعدين ضيف الخيار. برّده قبل التقديم لو عندك وقت.'**
  String get foodStarterYogurtSteps;

  /// No description provided for @foodRice.
  ///
  /// In ar, this message translates to:
  /// **'رز'**
  String get foodRice;

  /// No description provided for @foodOil.
  ///
  /// In ar, this message translates to:
  /// **'زيت زيتون'**
  String get foodOil;

  /// No description provided for @foodLemon.
  ///
  /// In ar, this message translates to:
  /// **'ليمون'**
  String get foodLemon;

  /// No description provided for @foodParsley.
  ///
  /// In ar, this message translates to:
  /// **'بقدونس'**
  String get foodParsley;

  /// No description provided for @foodWater.
  ///
  /// In ar, this message translates to:
  /// **'مية'**
  String get foodWater;

  /// No description provided for @foodPasta.
  ///
  /// In ar, this message translates to:
  /// **'مكرونة'**
  String get foodPasta;

  /// No description provided for @foodTomato.
  ///
  /// In ar, this message translates to:
  /// **'طماطم'**
  String get foodTomato;

  /// No description provided for @foodChickpeas.
  ///
  /// In ar, this message translates to:
  /// **'حمص مسلوق'**
  String get foodChickpeas;

  /// No description provided for @foodYogurt.
  ///
  /// In ar, this message translates to:
  /// **'زبادي سادة'**
  String get foodYogurt;

  /// No description provided for @foodCucumber.
  ///
  /// In ar, this message translates to:
  /// **'خيار'**
  String get foodCucumber;

  /// No description provided for @foodMint.
  ///
  /// In ar, this message translates to:
  /// **'نعناع'**
  String get foodMint;

  /// No description provided for @foodVote.
  ///
  /// In ar, this message translates to:
  /// **'صوّت'**
  String get foodVote;

  /// No description provided for @foodVotes.
  ///
  /// In ar, this message translates to:
  /// **'الأصوات: {count}'**
  String foodVotes(int count);

  /// No description provided for @foodStarterRecipes.
  ///
  /// In ar, this message translates to:
  /// **'وصفات جاهزة'**
  String get foodStarterRecipes;

  /// No description provided for @foodSaveStarter.
  ///
  /// In ar, this message translates to:
  /// **'احفظ في وصفاتي'**
  String get foodSaveStarter;

  /// No description provided for @foodPlannerEmpty.
  ///
  /// In ar, this message translates to:
  /// **'اختار أكلة لأي يوم.'**
  String get foodPlannerEmpty;

  /// No description provided for @foodNoMealsToPlan.
  ///
  /// In ar, this message translates to:
  /// **'أضف فكرة أو وصفة عشان تبدأ تخطط.'**
  String get foodNoMealsToPlan;

  /// No description provided for @foodSchedule.
  ///
  /// In ar, this message translates to:
  /// **'خطط وجبة'**
  String get foodSchedule;

  /// No description provided for @foodMeal.
  ///
  /// In ar, this message translates to:
  /// **'الأكلة'**
  String get foodMeal;

  /// No description provided for @foodMealSlot.
  ///
  /// In ar, this message translates to:
  /// **'وقت الوجبة'**
  String get foodMealSlot;

  /// No description provided for @foodBreakfast.
  ///
  /// In ar, this message translates to:
  /// **'فطار'**
  String get foodBreakfast;

  /// No description provided for @foodLunch.
  ///
  /// In ar, this message translates to:
  /// **'غدا'**
  String get foodLunch;

  /// No description provided for @foodDinner.
  ///
  /// In ar, this message translates to:
  /// **'عشا'**
  String get foodDinner;

  /// No description provided for @foodCustomSlot.
  ///
  /// In ar, this message translates to:
  /// **'وقت مخصص'**
  String get foodCustomSlot;

  /// No description provided for @foodSlotName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الوقت'**
  String get foodSlotName;

  /// No description provided for @foodPreviousWeek.
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع السابق'**
  String get foodPreviousWeek;

  /// No description provided for @foodNextWeek.
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع التالي'**
  String get foodNextWeek;

  /// No description provided for @foodReuseWeek.
  ///
  /// In ar, this message translates to:
  /// **'كرّر الأسبوع اللي فات'**
  String get foodReuseWeek;

  /// No description provided for @foodCooked.
  ///
  /// In ar, this message translates to:
  /// **'اتطبخت'**
  String get foodCooked;

  /// No description provided for @foodMarkCooked.
  ///
  /// In ar, this message translates to:
  /// **'علّم إنها اتطبخت'**
  String get foodMarkCooked;

  /// No description provided for @foodRemoveMeal.
  ///
  /// In ar, this message translates to:
  /// **'احذف من الخطة'**
  String get foodRemoveMeal;

  /// No description provided for @foodHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل الأكلات'**
  String get foodHistory;

  /// No description provided for @foodHistoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'الأكلات اللي اتطبخت هتظهر هنا.'**
  String get foodHistoryEmpty;

  /// No description provided for @foodShoppingList.
  ///
  /// In ar, this message translates to:
  /// **'اعمل قائمة سوق'**
  String get foodShoppingList;

  /// No description provided for @foodShoppingPreview.
  ///
  /// In ar, this message translates to:
  /// **'مكونات الأسبوع'**
  String get foodShoppingPreview;

  /// No description provided for @foodShoppingName.
  ///
  /// In ar, this message translates to:
  /// **'وجبات • {date}'**
  String foodShoppingName(String date);

  /// No description provided for @foodShoppingSaved.
  ///
  /// In ar, this message translates to:
  /// **'القائمة اتحفظت في السوق.'**
  String get foodShoppingSaved;

  /// No description provided for @foodShoppingNeedsIngredients.
  ///
  /// In ar, this message translates to:
  /// **'أضف مكونات لوجبة في الأسبوع ده الأول.'**
  String get foodShoppingNeedsIngredients;

  /// No description provided for @foodShoppingQuantityLimit.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي كمية أحد المكونات كبير جدًا. قسّم الخطة على قوائم أصغر.'**
  String get foodShoppingQuantityLimit;

  /// No description provided for @foodShoppingNeedsHousehold.
  ///
  /// In ar, this message translates to:
  /// **'انضم لبيت عشان تعمل قائمة سوق مشتركة.'**
  String get foodShoppingNeedsHousehold;

  /// No description provided for @foodPending.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار المزامنة'**
  String get foodPending;

  /// No description provided for @foodDiscardRejected.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التغيير المرفوض'**
  String get foodDiscardRejected;

  /// No description provided for @foodDiscardRejectedBody.
  ///
  /// In ar, this message translates to:
  /// **'الخادم ما حفظش التغيير ده. تلغيه مع أي تغييرات في الأكل لسه ما اتزامنتش وبتعتمد عليه؟ باقي التغييرات هتكمل مزامنة.'**
  String get foodDiscardRejectedBody;

  /// No description provided for @foodSyncFailed.
  ///
  /// In ar, this message translates to:
  /// **'تغييرات الأكل محفوظة على الموبايل. اضغط إعادة المحاولة للمزامنة.'**
  String get foodSyncFailed;

  /// No description provided for @foodBadIngredient.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الاسم والكمية من ٠٫٠١ لحد ٩٩٩٩٫٩٩.'**
  String get foodBadIngredient;

  /// No description provided for @foodBadNumbers.
  ///
  /// In ar, this message translates to:
  /// **'اكتب من ١ إلى ١٠٠ حصة، والوقت من ٠ إلى ١٤٤٠ دقيقة.'**
  String get foodBadNumbers;

  /// No description provided for @foodListRange.
  ///
  /// In ar, this message translates to:
  /// **'{first} – {last}'**
  String foodListRange(String first, String last);

  /// No description provided for @budgetTitle.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get budgetTitle;

  /// No description provided for @ourHomeTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيتنا'**
  String get ourHomeTitle;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @languageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @theme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'حسب النظام'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @digits.
  ///
  /// In ar, this message translates to:
  /// **'شكل الأرقام'**
  String get digits;

  /// No description provided for @digitsWestern.
  ///
  /// In ar, this message translates to:
  /// **'أرقام إنجليزية (1 2 3)'**
  String get digitsWestern;

  /// No description provided for @digitsArabicIndic.
  ///
  /// In ar, this message translates to:
  /// **'أرقام عربية (١ ٢ ٣)'**
  String get digitsArabicIndic;

  /// No description provided for @syncStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة المزامنة'**
  String get syncStatus;

  /// No description provided for @syncPendingCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} عملية في الانتظار'**
  String syncPendingCount(int count);

  /// No description provided for @syncAllSynced.
  ///
  /// In ar, this message translates to:
  /// **'كله متزامن'**
  String get syncAllSynced;

  /// No description provided for @syncNotConnected.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل بالسيرفر (لسه مفيش حساب)'**
  String get syncNotConnected;

  /// No description provided for @version.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get version;

  /// No description provided for @defaultCurrency.
  ///
  /// In ar, this message translates to:
  /// **'العملة الافتراضية'**
  String get defaultCurrency;

  /// No description provided for @defaultCurrencyValue.
  ///
  /// In ar, this message translates to:
  /// **'درهم إماراتي (AED)'**
  String get defaultCurrencyValue;

  /// No description provided for @timezone.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة الزمنية'**
  String get timezone;

  /// No description provided for @timezoneValue.
  ///
  /// In ar, this message translates to:
  /// **'آسيا/دبي'**
  String get timezoneValue;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة. جرّب تاني.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @authSignInTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get authSignInTitle;

  /// No description provided for @authEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get authPassword;

  /// No description provided for @authDisplayName.
  ///
  /// In ar, this message translates to:
  /// **'اسمك'**
  String get authDisplayName;

  /// No description provided for @authSignInCta.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get authSignInCta;

  /// No description provided for @authSignUpCta.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get authSignUpCta;

  /// No description provided for @authSwitchToSignUp.
  ///
  /// In ar, this message translates to:
  /// **'أول مرة هنا؟ اعمل حساب جديد'**
  String get authSwitchToSignUp;

  /// No description provided for @authSwitchToSignIn.
  ///
  /// In ar, this message translates to:
  /// **'عندك حساب بالفعل؟ سجّل دخولك'**
  String get authSwitchToSignIn;

  /// No description provided for @authCheckEmail.
  ///
  /// In ar, this message translates to:
  /// **'بعّتنا لك لينك تأكيد على بريدك. افتحه وبعدين سجّل دخولك.'**
  String get authCheckEmail;

  /// No description provided for @homeSignInTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك'**
  String get homeSignInTitle;

  /// No description provided for @homeSignInBody.
  ///
  /// In ar, this message translates to:
  /// **'عشان تنشئ بيتكم أو تنضم لبيت العيلة، سجّل دخولك الأول.'**
  String get homeSignInBody;

  /// No description provided for @homeSignInCta.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get homeSignInCta;

  /// No description provided for @householdCreateTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء بيت جديد'**
  String get householdCreateTitle;

  /// No description provided for @householdNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم البيت'**
  String get householdNameLabel;

  /// No description provided for @householdCreateCta.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء'**
  String get householdCreateCta;

  /// No description provided for @householdJoinTitle.
  ///
  /// In ar, this message translates to:
  /// **'الانضمام لبيت'**
  String get householdJoinTitle;

  /// No description provided for @householdInviteCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'كود الدعوة'**
  String get householdInviteCodeLabel;

  /// No description provided for @householdJoinCta.
  ///
  /// In ar, this message translates to:
  /// **'انضمام'**
  String get householdJoinCta;

  /// No description provided for @householdManageCta.
  ///
  /// In ar, this message translates to:
  /// **'إدارة البيت'**
  String get householdManageCta;

  /// No description provided for @householdMembersTitle.
  ///
  /// In ar, this message translates to:
  /// **'أفراد البيت'**
  String get householdMembersTitle;

  /// No description provided for @householdInvitationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدعوات'**
  String get householdInvitationsTitle;

  /// No description provided for @inviteCreateCta.
  ///
  /// In ar, this message translates to:
  /// **'دعوة جديدة'**
  String get inviteCreateCta;

  /// No description provided for @inviteCodeReady.
  ///
  /// In ar, this message translates to:
  /// **'كود الدعوة: {code}\n\nالكود بيظهر مرة واحدة بس. ابعته للي عايز ينضم.'**
  String inviteCodeReady(String code);

  /// No description provided for @inviteShareCta.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get inviteShareCta;

  /// No description provided for @inviteShareText.
  ///
  /// In ar, this message translates to:
  /// **'تعالى على بيتنا في طلبات البيت! كود الدعوة: {code}'**
  String inviteShareText(String code);

  /// No description provided for @inviteRevokeCta.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الدعوة'**
  String get inviteRevokeCta;

  /// No description provided for @inviteValidUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالحة لحد {date}'**
  String inviteValidUntil(String date);

  /// No description provided for @inviteNoneActive.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دعوات شغالة دلوقتي'**
  String get inviteNoneActive;

  /// No description provided for @roleOwner.
  ///
  /// In ar, this message translates to:
  /// **'المالك'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In ar, this message translates to:
  /// **'مشرف'**
  String get roleAdmin;

  /// No description provided for @roleMember.
  ///
  /// In ar, this message translates to:
  /// **'عضو'**
  String get roleMember;

  /// No description provided for @memberMakeAdminCta.
  ///
  /// In ar, this message translates to:
  /// **'تعيين مشرف'**
  String get memberMakeAdminCta;

  /// No description provided for @memberMakeMemberCta.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الإشراف'**
  String get memberMakeMemberCta;

  /// No description provided for @memberRemoveCta.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من البيت'**
  String get memberRemoveCta;

  /// No description provided for @accountSection.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get accountSection;

  /// No description provided for @signOutCta.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOutCta;

  /// No description provided for @dialogClose.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get dialogClose;

  /// No description provided for @errorNetwork.
  ///
  /// In ar, this message translates to:
  /// **'مفيش اتصال بالإنترنت'**
  String get errorNetwork;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In ar, this message translates to:
  /// **'البريد أو كلمة السر غلط'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailInUse.
  ///
  /// In ar, this message translates to:
  /// **'البريد ده مسجل بالفعل'**
  String get errorEmailInUse;

  /// No description provided for @errorInvalidCode.
  ///
  /// In ar, this message translates to:
  /// **'الكود غلط أو منتهي'**
  String get errorInvalidCode;

  /// No description provided for @errorRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كتيرة. استنى شوية وجرب تاني'**
  String get errorRateLimited;

  /// No description provided for @errorAlreadyInHousehold.
  ///
  /// In ar, this message translates to:
  /// **'أنت بالفعل في بيت'**
  String get errorAlreadyInHousehold;

  /// No description provided for @errorForbidden.
  ///
  /// In ar, this message translates to:
  /// **'مش مسموح بكده'**
  String get errorForbidden;

  /// No description provided for @errorOwnerMustRemoveMembers.
  ///
  /// In ar, this message translates to:
  /// **'المالك لازم يزيل الأفراد الأول'**
  String get errorOwnerMustRemoveMembers;

  /// No description provided for @startupConnecting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الاتصال بالخادم…'**
  String get startupConnecting;

  /// No description provided for @startupErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال بالخادم'**
  String get startupErrorTitle;

  /// No description provided for @startupRetry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get startupRetry;

  /// No description provided for @startupContinueOffline.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة دون اتصال'**
  String get startupContinueOffline;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'وضع عدم الاتصال: بياناتك محلية على هذا الجهاز'**
  String get offlineBanner;

  /// No description provided for @marketQuickAddHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الطلب...'**
  String get marketQuickAddHint;

  /// No description provided for @marketEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'القائمة فاضية'**
  String get marketEmptyTitle;

  /// No description provided for @marketEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم أول طلب في خانة الإضافة فوق وهيتسجل فورًا.'**
  String get marketEmptyBody;

  /// No description provided for @marketPurchasedSection.
  ///
  /// In ar, this message translates to:
  /// **'اتشرى ({count})'**
  String marketPurchasedSection(int count);

  /// No description provided for @marketUndo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get marketUndo;

  /// No description provided for @marketItemDeleted.
  ///
  /// In ar, this message translates to:
  /// **'اتحذف \"{name}\"'**
  String marketItemDeleted(String name);

  /// No description provided for @marketUrgent.
  ///
  /// In ar, this message translates to:
  /// **'ضروري'**
  String get marketUrgent;

  /// No description provided for @marketNewList.
  ///
  /// In ar, this message translates to:
  /// **'قائمة جديدة'**
  String get marketNewList;

  /// No description provided for @marketListActions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات القائمة'**
  String get marketListActions;

  /// No description provided for @marketCopyList.
  ///
  /// In ar, this message translates to:
  /// **'نسخ القائمة'**
  String get marketCopyList;

  /// No description provided for @marketShareList.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة القائمة'**
  String get marketShareList;

  /// No description provided for @marketReuseList.
  ///
  /// In ar, this message translates to:
  /// **'إعادة استخدام القائمة'**
  String get marketReuseList;

  /// No description provided for @marketArchiveList.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة القائمة'**
  String get marketArchiveList;

  /// No description provided for @marketPreviousLists.
  ///
  /// In ar, this message translates to:
  /// **'القوائم السابقة'**
  String get marketPreviousLists;

  /// No description provided for @marketListCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ القائمة'**
  String get marketListCopied;

  /// No description provided for @marketListNameHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم القائمة'**
  String get marketListNameHint;

  /// No description provided for @marketCreate.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء'**
  String get marketCreate;

  /// No description provided for @marketCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get marketCancel;

  /// No description provided for @marketNoListsBody.
  ///
  /// In ar, this message translates to:
  /// **'مفيش قوائم لسه. اعمل أول قائمة وابدأ اكتب طلباتكم.'**
  String get marketNoListsBody;

  /// No description provided for @marketAddFailed.
  ///
  /// In ar, this message translates to:
  /// **'الطلب ماتسجلش. هنحاول تاني أول ما النت يرجع.'**
  String get marketAddFailed;

  /// No description provided for @marketItemEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الطلب'**
  String get marketItemEditTitle;

  /// No description provided for @marketQuantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get marketQuantity;

  /// No description provided for @marketUnit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة'**
  String get marketUnit;

  /// No description provided for @marketNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get marketNotes;

  /// No description provided for @marketEstimatedPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر التقريبي'**
  String get marketEstimatedPrice;

  /// No description provided for @marketSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get marketSave;

  /// No description provided for @marketMarkBought.
  ///
  /// In ar, this message translates to:
  /// **'اتشرى'**
  String get marketMarkBought;

  /// No description provided for @marketRestore.
  ///
  /// In ar, this message translates to:
  /// **'رجّعه للقائمة'**
  String get marketRestore;

  /// No description provided for @marketCategoryOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get marketCategoryOther;

  /// No description provided for @recurringTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلبات البيت المتكررة'**
  String get recurringTitle;

  /// No description provided for @recurringEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش طلبات متكررة لسه. ضيف أول واحد من الزرار تحت.'**
  String get recurringEmpty;

  /// No description provided for @recurringAdd.
  ///
  /// In ar, this message translates to:
  /// **'طلب متكرر جديد'**
  String get recurringAdd;

  /// No description provided for @recurringNameHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنتج'**
  String get recurringNameHint;

  /// No description provided for @recurringFrequency.
  ///
  /// In ar, this message translates to:
  /// **'التكرار'**
  String get recurringFrequency;

  /// No description provided for @freqDaily.
  ///
  /// In ar, this message translates to:
  /// **'كل يوم'**
  String get freqDaily;

  /// No description provided for @freqInterval.
  ///
  /// In ar, this message translates to:
  /// **'كل عدد من الأيام'**
  String get freqInterval;

  /// No description provided for @freqWeekly.
  ///
  /// In ar, this message translates to:
  /// **'كل أسبوع'**
  String get freqWeekly;

  /// No description provided for @freqWeekdays.
  ///
  /// In ar, this message translates to:
  /// **'أيام معينة في الأسبوع'**
  String get freqWeekdays;

  /// No description provided for @freqMonthly.
  ///
  /// In ar, this message translates to:
  /// **'كل شهر'**
  String get freqMonthly;

  /// No description provided for @freqSpecificDates.
  ///
  /// In ar, this message translates to:
  /// **'تواريخ معينة'**
  String get freqSpecificDates;

  /// No description provided for @recurringIntervalDays.
  ///
  /// In ar, this message translates to:
  /// **'كل كام يوم؟'**
  String get recurringIntervalDays;

  /// No description provided for @recurringAutoAdd.
  ///
  /// In ar, this message translates to:
  /// **'يضاف للقائمة لوحده'**
  String get recurringAutoAdd;

  /// No description provided for @recurringAutoAddOff.
  ///
  /// In ar, this message translates to:
  /// **'لو مقفول: هيجيلك تذكير تأكد منه'**
  String get recurringAutoAddOff;

  /// No description provided for @recurringNext.
  ///
  /// In ar, this message translates to:
  /// **'المرة الجاية: {date}'**
  String recurringNext(String date);

  /// No description provided for @recurringPaused.
  ///
  /// In ar, this message translates to:
  /// **'متوقف مؤقتًا'**
  String get recurringPaused;

  /// No description provided for @recurringPause.
  ///
  /// In ar, this message translates to:
  /// **'وقف مؤقت'**
  String get recurringPause;

  /// No description provided for @recurringResume.
  ///
  /// In ar, this message translates to:
  /// **'شغّل تاني'**
  String get recurringResume;

  /// No description provided for @recurringSkip.
  ///
  /// In ar, this message translates to:
  /// **'عدّي المرة الجاية'**
  String get recurringSkip;

  /// No description provided for @recurringCancelRule.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التكرار'**
  String get recurringCancelRule;

  /// No description provided for @recurringEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الطلب المتكرر'**
  String get recurringEditTitle;

  /// No description provided for @recurringSpecificDatesHint.
  ///
  /// In ar, this message translates to:
  /// **'تواريخ مثل: 2026-12-05, 2026-12-20'**
  String get recurringSpecificDatesHint;

  /// No description provided for @weekdaySun.
  ///
  /// In ar, this message translates to:
  /// **'أحد'**
  String get weekdaySun;

  /// No description provided for @weekdayMon.
  ///
  /// In ar, this message translates to:
  /// **'اثنين'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In ar, this message translates to:
  /// **'ثلاثاء'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In ar, this message translates to:
  /// **'أربعاء'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In ar, this message translates to:
  /// **'خميس'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In ar, this message translates to:
  /// **'جمعة'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In ar, this message translates to:
  /// **'سبت'**
  String get weekdaySat;

  /// No description provided for @shoppingModeTitle.
  ///
  /// In ar, this message translates to:
  /// **'وضع التسوق'**
  String get shoppingModeTitle;

  /// No description provided for @shoppingModeStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ جولة تسوق'**
  String get shoppingModeStart;

  /// No description provided for @shoppingModeStoreHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم السوبرماركت (اختياري)'**
  String get shoppingModeStoreHint;

  /// No description provided for @shoppingModeBudgetHint.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية الجولة (اختياري)'**
  String get shoppingModeBudgetHint;

  /// No description provided for @shoppingModeStartCta.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get shoppingModeStartCta;

  /// No description provided for @shoppingModeProgress.
  ///
  /// In ar, this message translates to:
  /// **'{done} من {total}'**
  String shoppingModeProgress(int done, int total);

  /// No description provided for @shoppingModeEstimated.
  ///
  /// In ar, this message translates to:
  /// **'التقريبي: {amount}'**
  String shoppingModeEstimated(String amount);

  /// No description provided for @shoppingModeActual.
  ///
  /// In ar, this message translates to:
  /// **'الفعلي: {amount}'**
  String shoppingModeActual(String amount);

  /// No description provided for @shoppingModeRemaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي: {amount}'**
  String shoppingModeRemaining(String amount);

  /// No description provided for @shoppingModeOverBudget.
  ///
  /// In ar, this message translates to:
  /// **'عدّيت الميزانية!'**
  String get shoppingModeOverBudget;

  /// No description provided for @shoppingModePause.
  ///
  /// In ar, this message translates to:
  /// **'وقف مؤقت'**
  String get shoppingModePause;

  /// No description provided for @shoppingModeResume.
  ///
  /// In ar, this message translates to:
  /// **'كمّل'**
  String get shoppingModeResume;

  /// No description provided for @shoppingCheckoutTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء التسوق وتسجيل المصروف'**
  String get shoppingCheckoutTitle;

  /// No description provided for @shoppingCheckoutConfirmedTotal.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي المدفوع فعلاً'**
  String get shoppingCheckoutConfirmedTotal;

  /// No description provided for @shoppingCheckoutNew.
  ///
  /// In ar, this message translates to:
  /// **'عملية شراء جديدة'**
  String get shoppingCheckoutNew;

  /// No description provided for @shoppingCheckoutLinkReceipt.
  ///
  /// In ar, this message translates to:
  /// **'تستخدم الفاتورة الموجودة دي؟'**
  String get shoppingCheckoutLinkReceipt;

  /// No description provided for @shoppingCheckoutDescription.
  ///
  /// In ar, this message translates to:
  /// **'جولة تسوق'**
  String get shoppingCheckoutDescription;

  /// No description provided for @shoppingCheckoutPending.
  ///
  /// In ar, this message translates to:
  /// **'الإنهاء محفوظ على الموبايل وفي انتظار المزامنة.'**
  String get shoppingCheckoutPending;

  /// No description provided for @shoppingCheckoutNeedsAttention.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء التسوق محتاج مراجعة. افتح الميزانية لإعادة المحاولة أو الإلغاء.'**
  String get shoppingCheckoutNeedsAttention;

  /// No description provided for @shoppingModeFinish.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء الجولة'**
  String get shoppingModeFinish;

  /// No description provided for @shoppingModeActualPriceTitle.
  ///
  /// In ar, this message translates to:
  /// **'السعر الفعلي'**
  String get shoppingModeActualPriceTitle;

  /// No description provided for @shoppingModeRemaining2.
  ///
  /// In ar, this message translates to:
  /// **'لسه ({count})'**
  String shoppingModeRemaining2(int count);

  /// No description provided for @shoppingModeDoneSection.
  ///
  /// In ar, this message translates to:
  /// **'في العربية ({count})'**
  String shoppingModeDoneSection(int count);

  /// No description provided for @shoppingModeNoSession.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ جولة تسوق عشان تشتري بتركيز: شاشة بسيطة، مربعات كبيرة، ومجموع مباشر.'**
  String get shoppingModeNoSession;

  /// No description provided for @shoppingModeFinalizeFailed.
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت. هنكمل الإنهاء أول ما يرجع.'**
  String get shoppingModeFinalizeFailed;

  /// No description provided for @inventory.
  ///
  /// In ar, this message translates to:
  /// **'المخزون'**
  String get inventory;

  /// No description provided for @inventorySetup.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول وانضم لبيت علشان تستخدم المخزون المشترك.'**
  String get inventorySetup;

  /// No description provided for @inventoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'المخزون فاضي. ضيف صنف وبعدين سجّل أول دفعة.'**
  String get inventoryEmpty;

  /// No description provided for @inventoryAddItem.
  ///
  /// In ar, this message translates to:
  /// **'إضافة صنف'**
  String get inventoryAddItem;

  /// No description provided for @inventoryItemName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الصنف'**
  String get inventoryItemName;

  /// No description provided for @inventoryUnit.
  ///
  /// In ar, this message translates to:
  /// **'الوحدة'**
  String get inventoryUnit;

  /// No description provided for @inventoryPieces.
  ///
  /// In ar, this message translates to:
  /// **'قطع'**
  String get inventoryPieces;

  /// No description provided for @inventoryKg.
  ///
  /// In ar, this message translates to:
  /// **'كجم'**
  String get inventoryKg;

  /// No description provided for @inventoryL.
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get inventoryL;

  /// No description provided for @inventoryAddBatch.
  ///
  /// In ar, this message translates to:
  /// **'إضافة دفعة'**
  String get inventoryAddBatch;

  /// No description provided for @inventoryQuantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get inventoryQuantity;

  /// No description provided for @inventoryExpiry.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الصلاحية'**
  String get inventoryExpiry;

  /// No description provided for @inventoryNoExpiry.
  ///
  /// In ar, this message translates to:
  /// **'من غير تاريخ صلاحية'**
  String get inventoryNoExpiry;

  /// No description provided for @inventoryExpired.
  ///
  /// In ar, this message translates to:
  /// **'عدّى تاريخ الصلاحية'**
  String get inventoryExpired;

  /// No description provided for @inventoryToday.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي الصلاحية النهارده'**
  String get inventoryToday;

  /// No description provided for @inventorySoon.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية تنتهي خلال ٧ أيام'**
  String get inventorySoon;

  /// No description provided for @inventoryHave.
  ///
  /// In ar, this message translates to:
  /// **'موجود'**
  String get inventoryHave;

  /// No description provided for @inventoryLow.
  ///
  /// In ar, this message translates to:
  /// **'قرب يخلص'**
  String get inventoryLow;

  /// No description provided for @inventoryOut.
  ///
  /// In ar, this message translates to:
  /// **'خلص'**
  String get inventoryOut;

  /// No description provided for @inventoryUse.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل استخدام'**
  String get inventoryUse;

  /// No description provided for @inventoryCorrect.
  ///
  /// In ar, this message translates to:
  /// **'تصحيح الدفعة'**
  String get inventoryCorrect;

  /// No description provided for @inventoryDiscard.
  ///
  /// In ar, this message translates to:
  /// **'التخلص من الدفعة'**
  String get inventoryDiscard;

  /// No description provided for @inventoryDiscardPrompt.
  ///
  /// In ar, this message translates to:
  /// **'أكد إنك تخلّصت من الكمية الباقية في الدفعة دي.'**
  String get inventoryDiscardPrompt;

  /// No description provided for @inventoryPending.
  ///
  /// In ar, this message translates to:
  /// **'اتحفظ على الجهاز ومستني المزامنة.'**
  String get inventoryPending;

  /// No description provided for @inventoryRejected.
  ///
  /// In ar, this message translates to:
  /// **'التغيير ما اتحفظش. راجع المخزون الحالي وجرّب تاني.'**
  String get inventoryRejected;

  /// No description provided for @inventoryStale.
  ///
  /// In ar, this message translates to:
  /// **'في حد غيّر الدفعة دي. راجع المخزون الحالي قبل ما تحاول تاني.'**
  String get inventoryStale;

  /// No description provided for @inventoryDuplicate.
  ///
  /// In ar, this message translates to:
  /// **'الصنف ده ممكن يكون موجود. راجع القائمة قبل ما تضيفه تاني.'**
  String get inventoryDuplicate;

  /// No description provided for @inventoryRemoveDraft.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء المسودة المرفوضة'**
  String get inventoryRemoveDraft;

  /// No description provided for @inventoryRetry.
  ///
  /// In ar, this message translates to:
  /// **'زامن دلوقتي'**
  String get inventoryRetry;

  /// No description provided for @inventoryInvalid.
  ///
  /// In ar, this message translates to:
  /// **'راجع الاسم أو الكمية وجرّب تاني.'**
  String get inventoryInvalid;

  /// No description provided for @inventoryLastKnown.
  ///
  /// In ar, this message translates to:
  /// **'ده آخر مخزون متزامن. التغييرات بتظهر بعد المزامنة.'**
  String get inventoryLastKnown;

  /// No description provided for @inventoryClearExpiry.
  ///
  /// In ar, this message translates to:
  /// **'مسح تاريخ الصلاحية'**
  String get inventoryClearExpiry;

  /// No description provided for @inventoryDetails.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكميات'**
  String get inventoryDetails;

  /// No description provided for @inventorySummary.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء الكميات'**
  String get inventorySummary;

  /// No description provided for @inventoryNoBatches.
  ///
  /// In ar, this message translates to:
  /// **'مفيش دفعات متبقية.'**
  String get inventoryNoBatches;

  /// No description provided for @inventoryStockNeeded.
  ///
  /// In ar, this message translates to:
  /// **'المخزون المتاح ما بيحسبش الدفعات اللي عدّى تاريخ صلاحيتها.'**
  String get inventoryStockNeeded;

  /// No description provided for @inventoryUtcDates.
  ///
  /// In ar, this message translates to:
  /// **'تواريخ الصلاحية معروضة بتوقيت UTC لأن توقيت البيت مش متاح.'**
  String get inventoryUtcDates;

  /// No description provided for @inventoryExpiryDateValue.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية: {date}'**
  String inventoryExpiryDateValue(String date);

  /// No description provided for @inventoryBatchQuantity.
  ///
  /// In ar, this message translates to:
  /// **'{quantity} {unit}'**
  String inventoryBatchQuantity(String quantity, String unit);

  /// No description provided for @inventoryFirstSync.
  ///
  /// In ar, this message translates to:
  /// **'المخزون مستني أول مزامنة.'**
  String get inventoryFirstSync;

  /// No description provided for @priceHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل الأسعار'**
  String get priceHistory;

  /// No description provided for @priceHistoricalOnly.
  ///
  /// In ar, this message translates to:
  /// **'ده سجل مشتريات البيت بس، مش أسعار المحلات الحالية.'**
  String get priceHistoricalOnly;

  /// No description provided for @pricePickProduct.
  ///
  /// In ar, this message translates to:
  /// **'اختار صنف'**
  String get pricePickProduct;

  /// No description provided for @priceNoProducts.
  ///
  /// In ar, this message translates to:
  /// **'ضيف صنف في السوق الأول.'**
  String get priceNoProducts;

  /// No description provided for @priceNoHistory.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مشتريات مسجلة للصنف ده بالعملة والوحدة دي.'**
  String get priceNoHistory;

  /// No description provided for @priceMostRecent.
  ///
  /// In ar, this message translates to:
  /// **'ظاهر أحدث ٥٠ سعر بحد أقصى.'**
  String get priceMostRecent;

  /// No description provided for @priceUnknownStore.
  ///
  /// In ar, this message translates to:
  /// **'المحل مش متسجل'**
  String get priceUnknownStore;

  /// No description provided for @priceNormalized.
  ///
  /// In ar, this message translates to:
  /// **'{amount} {currency} لكل {unit}'**
  String priceNormalized(String amount, String currency, String unit);

  /// No description provided for @priceLinkLine.
  ///
  /// In ar, this message translates to:
  /// **'سجّل في سجل الأسعار'**
  String get priceLinkLine;

  /// No description provided for @pricePackageHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب حجم العبوة الواحدة. لو الوحدة قطع، اكتب عدد القطع في العبوة، مش عدد العبوات اللي اشتريتها.'**
  String get pricePackageHint;

  /// No description provided for @pricePackageSize.
  ///
  /// In ar, this message translates to:
  /// **'حجم العبوة الواحدة'**
  String get pricePackageSize;

  /// No description provided for @priceGrams.
  ///
  /// In ar, this message translates to:
  /// **'جم'**
  String get priceGrams;

  /// No description provided for @priceMilliliters.
  ///
  /// In ar, this message translates to:
  /// **'مل'**
  String get priceMilliliters;

  /// No description provided for @priceDraftQueued.
  ///
  /// In ar, this message translates to:
  /// **'السعر اتحفظ على الجهاز ومستني المزامنة.'**
  String get priceDraftQueued;

  /// No description provided for @priceDraftConflict.
  ///
  /// In ar, this message translates to:
  /// **'السطر ده مربوط بصنف أو حجم عبوة مختلف.'**
  String get priceDraftConflict;

  /// No description provided for @priceRefresh.
  ///
  /// In ar, this message translates to:
  /// **'حدّث السجل'**
  String get priceRefresh;

  /// No description provided for @priceLinePaid.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع في السطر ده: {amount}'**
  String priceLinePaid(String amount);

  /// No description provided for @priceOnePiece.
  ///
  /// In ar, this message translates to:
  /// **'قطعة'**
  String get priceOnePiece;

  /// No description provided for @offersTitle.
  ///
  /// In ar, this message translates to:
  /// **'العروض المحفوظة'**
  String get offersTitle;

  /// No description provided for @offersManualOnly.
  ///
  /// In ar, this message translates to:
  /// **'دي عروض أهل البيت حفظوها. السعر والتوفر مش متأكدين منهم.'**
  String get offersManualOnly;

  /// No description provided for @offersAdd.
  ///
  /// In ar, this message translates to:
  /// **'احفظ عرض'**
  String get offersAdd;

  /// No description provided for @offersQueued.
  ///
  /// In ar, this message translates to:
  /// **'العرض اتحفظ على الجهاز ومستني المزامنة.'**
  String get offersQueued;

  /// No description provided for @offersNoList.
  ///
  /// In ar, this message translates to:
  /// **'اعمل قائمة تسوّق الأول.'**
  String get offersNoList;

  /// No description provided for @offersChooseList.
  ///
  /// In ar, this message translates to:
  /// **'اختار قائمة تسوّق'**
  String get offersChooseList;

  /// No description provided for @offersListSaved.
  ///
  /// In ar, this message translates to:
  /// **'الصنف اتضاف لقائمة التسوّق.'**
  String get offersListSaved;

  /// No description provided for @offersCurrent.
  ///
  /// In ar, this message translates to:
  /// **'المحفوظة والقادمة'**
  String get offersCurrent;

  /// No description provided for @offersArchive.
  ///
  /// In ar, this message translates to:
  /// **'العروض المنتهية'**
  String get offersArchive;

  /// No description provided for @offersRefresh.
  ///
  /// In ar, this message translates to:
  /// **'حدّث العروض'**
  String get offersRefresh;

  /// No description provided for @offersNoArchive.
  ///
  /// In ar, this message translates to:
  /// **'مفيش عروض منتهية.'**
  String get offersNoArchive;

  /// No description provided for @offersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش عروض محفوظة.'**
  String get offersEmpty;

  /// No description provided for @offersLatest.
  ///
  /// In ar, this message translates to:
  /// **'ظاهر أحدث ١٠٠ عرض في القائمة دي.'**
  String get offersLatest;

  /// No description provided for @offersPriceLabel.
  ///
  /// In ar, this message translates to:
  /// **'سعر العرض: {amount}'**
  String offersPriceLabel(String amount);

  /// No description provided for @offersOriginalLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعر الأصلي: {amount}'**
  String offersOriginalLabel(String amount);

  /// No description provided for @offersSavings.
  ///
  /// In ar, this message translates to:
  /// **'التوفير المتوقع: {amount}'**
  String offersSavings(String amount);

  /// No description provided for @offersStartsLabel.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ: {date}'**
  String offersStartsLabel(String date);

  /// No description provided for @offersEndsLabel.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي: {date}'**
  String offersEndsLabel(String date);

  /// No description provided for @offersNotStarted.
  ///
  /// In ar, this message translates to:
  /// **'لسه ما بدأش'**
  String get offersNotStarted;

  /// No description provided for @offersExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهى'**
  String get offersExpired;

  /// No description provided for @offersUnverifiedSource.
  ///
  /// In ar, this message translates to:
  /// **'رابط ضافه حد من البيت، مش متحقق منه'**
  String get offersUnverifiedSource;

  /// No description provided for @offersToList.
  ///
  /// In ar, this message translates to:
  /// **'ضيف لقائمة التسوّق'**
  String get offersToList;

  /// No description provided for @offersStore.
  ///
  /// In ar, this message translates to:
  /// **'المحل'**
  String get offersStore;

  /// No description provided for @offersStarts.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ البداية (اختياري)'**
  String get offersStarts;

  /// No description provided for @offersEnds.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ النهاية (اختياري)'**
  String get offersEnds;

  /// No description provided for @offersSource.
  ///
  /// In ar, this message translates to:
  /// **'رابط المصدر (اختياري)'**
  String get offersSource;

  /// No description provided for @offersNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات (اختياري)'**
  String get offersNotes;

  /// No description provided for @offersInvalid.
  ///
  /// In ar, this message translates to:
  /// **'راجع الصنف والمحل والأسعار والتواريخ ورابط المصدر.'**
  String get offersInvalid;

  /// No description provided for @offersDraftRejected.
  ///
  /// In ar, this message translates to:
  /// **'في عرض ما اتحفظش. راجع المسودة المرفوضة أو الغيها من الميزانية.'**
  String get offersDraftRejected;

  /// No description provided for @offersPending.
  ///
  /// In ar, this message translates to:
  /// **'في عرض مستني المزامنة، لسه مش ظاهر في القائمة المشتركة.'**
  String get offersPending;

  /// No description provided for @priceComparison.
  ///
  /// In ar, this message translates to:
  /// **'مقارنة الأسعار المسجلة'**
  String get priceComparison;

  /// No description provided for @priceComparisonSample.
  ///
  /// In ar, this message translates to:
  /// **'الحساب من أحدث سطور الفواتير الظاهرة تحت ({count}).'**
  String priceComparisonSample(String count);

  /// No description provided for @priceComparisonLatest.
  ///
  /// In ar, this message translates to:
  /// **'أحدث سعر: {rate}'**
  String priceComparisonLatest(String rate);

  /// No description provided for @priceComparisonLowest.
  ///
  /// In ar, this message translates to:
  /// **'أقل سعر: {rate}'**
  String priceComparisonLowest(String rate);

  /// No description provided for @priceComparisonHighest.
  ///
  /// In ar, this message translates to:
  /// **'أعلى سعر: {rate}'**
  String priceComparisonHighest(String rate);

  /// No description provided for @priceComparisonAverage.
  ///
  /// In ar, this message translates to:
  /// **'متوسط السعر لكل سطر مسجّل: {rate}'**
  String priceComparisonAverage(String rate);

  /// No description provided for @priceComparisonLowStore.
  ///
  /// In ar, this message translates to:
  /// **'المحل اللي اتسجّل فيه أقل سعر: {store}'**
  String priceComparisonLowStore(String store);

  /// No description provided for @priceTrendTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر الأسعار المسجّلة'**
  String get priceTrendTitle;

  /// No description provided for @priceTrendBasis.
  ///
  /// In ar, this message translates to:
  /// **'كل نقطة هي سعر وحدة مسجّل في تاريخ الشراء. الأسعار بالتفصيل تحت.'**
  String get priceTrendBasis;

  /// No description provided for @priceTrendOneDay.
  ///
  /// In ar, this message translates to:
  /// **'المشتريات دي كلها في نفس اليوم.'**
  String get priceTrendOneDay;

  /// No description provided for @offersCompare.
  ///
  /// In ar, this message translates to:
  /// **'قارن بسجل المشتريات'**
  String get offersCompare;

  /// No description provided for @offersCompareHint.
  ///
  /// In ar, this message translates to:
  /// **'اختار نفس الصنف واكتب إجمالي الكمية اللي سعر العرض بيغطيها. المقارنة مش هتغيّر العرض المحفوظ.'**
  String get offersCompareHint;

  /// No description provided for @offersCompareBasis.
  ///
  /// In ar, this message translates to:
  /// **'نفس الصنف والعملة والوحدة. العرض مش متحقق منه، والسعر التاني من مشتريات سابقة.'**
  String get offersCompareBasis;

  /// No description provided for @offersLastRecorded.
  ///
  /// In ar, this message translates to:
  /// **'أحدث شراء مسجّل: {rate}'**
  String offersLastRecorded(String rate);

  /// No description provided for @receiptStockAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف للمخزون'**
  String get receiptStockAdd;

  /// No description provided for @receiptStockConfirm.
  ///
  /// In ar, this message translates to:
  /// **'اختار صنف من المخزون واكتب الكمية الفعلية بوحدته. الفاتورة والمصروف مش هيتغيروا. كل سطر يتضاف مرة واحدة.'**
  String get receiptStockConfirm;

  /// No description provided for @receiptStockNoItems.
  ///
  /// In ar, this message translates to:
  /// **'ضيف الصنف المناسب في المخزون الأول.'**
  String get receiptStockNoItems;

  /// No description provided for @receiptStockChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختار صنف من المخزون'**
  String get receiptStockChoose;

  /// No description provided for @receiptStockDuplicate.
  ///
  /// In ar, this message translates to:
  /// **'السطر ده اتضاف للمخزون قبل كده. مفيش كمية جديدة اتضافت.'**
  String get receiptStockDuplicate;

  /// No description provided for @receiptStockQueued.
  ///
  /// In ar, this message translates to:
  /// **'الإضافة اتحفظت على الجهاز ومستنية مزامنة المخزون.'**
  String get receiptStockQueued;

  /// No description provided for @receiptStockReference.
  ///
  /// In ar, this message translates to:
  /// **'الكمية المكتوبة في الفاتورة: {quantity}'**
  String receiptStockReference(String quantity);

  /// No description provided for @inventoryEditItem.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الصنف'**
  String get inventoryEditItem;

  /// No description provided for @inventoryMovements.
  ///
  /// In ar, this message translates to:
  /// **'سجل الحركة'**
  String get inventoryMovements;

  /// No description provided for @inventoryNoMovements.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش حركة.'**
  String get inventoryNoMovements;

  /// No description provided for @inventoryMovementsOffline.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نحمّل سجل الحركة.'**
  String get inventoryMovementsOffline;

  /// No description provided for @inventoryLowStockThreshold.
  ///
  /// In ar, this message translates to:
  /// **'حد المخزون المنخفض ({unit})، اختياري'**
  String inventoryLowStockThreshold(String unit);

  /// No description provided for @inventoryRecentMovements.
  ///
  /// In ar, this message translates to:
  /// **'آخر ٥٠ حركة'**
  String get inventoryRecentMovements;

  /// No description provided for @inventoryExpiryChanged.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية: {before} ← {after}'**
  String inventoryExpiryChanged(String before, String after);

  /// No description provided for @inventoryStorageLocation.
  ///
  /// In ar, this message translates to:
  /// **'مكان التخزين'**
  String get inventoryStorageLocation;

  /// No description provided for @inventoryFridge.
  ///
  /// In ar, this message translates to:
  /// **'التلاجة'**
  String get inventoryFridge;

  /// No description provided for @inventoryFreezer.
  ///
  /// In ar, this message translates to:
  /// **'الفريزر'**
  String get inventoryFreezer;

  /// No description provided for @inventoryKitchen.
  ///
  /// In ar, this message translates to:
  /// **'المطبخ'**
  String get inventoryKitchen;

  /// No description provided for @inventoryPantry.
  ///
  /// In ar, this message translates to:
  /// **'خزانة الأكل'**
  String get inventoryPantry;

  /// No description provided for @inventoryBathroom.
  ///
  /// In ar, this message translates to:
  /// **'الحمّام'**
  String get inventoryBathroom;

  /// No description provided for @inventoryCleaning.
  ///
  /// In ar, this message translates to:
  /// **'أدوات التنظيف'**
  String get inventoryCleaning;

  /// No description provided for @inventoryCustomLocation.
  ///
  /// In ar, this message translates to:
  /// **'مكان تاني'**
  String get inventoryCustomLocation;

  /// No description provided for @inventoryCustomLocationName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المكان'**
  String get inventoryCustomLocationName;

  /// No description provided for @inventoryCustomLocationRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم المكان.'**
  String get inventoryCustomLocationRequired;

  /// No description provided for @inventoryNoLocation.
  ///
  /// In ar, this message translates to:
  /// **'من غير مكان'**
  String get inventoryNoLocation;

  /// No description provided for @inventoryStockNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات المخزون'**
  String get inventoryStockNote;

  /// No description provided for @priceSaveWithReceipt.
  ///
  /// In ar, this message translates to:
  /// **'هيسجّل السعر مع حفظ الفاتورة'**
  String get priceSaveWithReceipt;

  /// No description provided for @priceSavedWithReceipt.
  ///
  /// In ar, this message translates to:
  /// **'متسجّل في سجل الأسعار'**
  String get priceSavedWithReceipt;

  /// No description provided for @priceRemoveFromReceipt.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء ربط السعر'**
  String get priceRemoveFromReceipt;

  /// No description provided for @pricePaidLineRequired.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع للبند (مطلوب)'**
  String get pricePaidLineRequired;

  /// No description provided for @inventoryRestockShopping.
  ///
  /// In ar, this message translates to:
  /// **'ضيف لقائمة التسوّق'**
  String get inventoryRestockShopping;

  /// No description provided for @inventoryShoppingListsUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نحمّل قوائم التسوّق. جرّب تاني.'**
  String get inventoryShoppingListsUnavailable;

  /// No description provided for @inventoryRestockHint.
  ///
  /// In ar, this message translates to:
  /// **'ضيف {item} كبند جديد. تقدر تحدد كمية الشرا من القائمة.'**
  String inventoryRestockHint(String item);

  /// No description provided for @tasksHome.
  ///
  /// In ar, this message translates to:
  /// **'مهام البيت'**
  String get tasksHome;

  /// No description provided for @tasksAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف مهمة'**
  String get tasksAdd;

  /// No description provided for @tasksTitle.
  ///
  /// In ar, this message translates to:
  /// **'عنوان المهمة'**
  String get tasksTitle;

  /// No description provided for @tasksTitleRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عنوان لحد ١٢٠ حرف.'**
  String get tasksTitleRequired;

  /// No description provided for @tasksSetup.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك وانضم لبيت عشان تستخدم المهام المشتركة.'**
  String get tasksSetup;

  /// No description provided for @tasksSyncNote.
  ///
  /// In ar, this message translates to:
  /// **'دي آخر مهام اتزامنت. التغييرات بتظهر بعد المزامنة.'**
  String get tasksSyncNote;

  /// No description provided for @tasksSync.
  ///
  /// In ar, this message translates to:
  /// **'زامن المهام'**
  String get tasksSync;

  /// No description provided for @tasksChange.
  ///
  /// In ar, this message translates to:
  /// **'تغيير في مهمة'**
  String get tasksChange;

  /// No description provided for @tasksPending.
  ///
  /// In ar, this message translates to:
  /// **'مستني المزامنة'**
  String get tasksPending;

  /// No description provided for @tasksStale.
  ///
  /// In ar, this message translates to:
  /// **'المهمة اتغيّرت. راجع حالتها الحالية.'**
  String get tasksStale;

  /// No description provided for @tasksRejected.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نحفظ التغيير ده.'**
  String get tasksRejected;

  /// No description provided for @tasksEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش مهام.'**
  String get tasksEmpty;

  /// No description provided for @tasksFirstSync.
  ///
  /// In ar, this message translates to:
  /// **'مستني أول مزامنة.'**
  String get tasksFirstSync;

  /// No description provided for @tasksCompleted.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get tasksCompleted;

  /// No description provided for @tasksOpen.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفتوحة'**
  String get tasksOpen;

  /// No description provided for @tasksEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المهمة'**
  String get tasksEdit;

  /// No description provided for @tasksDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف (اختياري)'**
  String get tasksDescription;

  /// No description provided for @tasksNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات (اختياري)'**
  String get tasksNotes;

  /// No description provided for @tasksCategory.
  ///
  /// In ar, this message translates to:
  /// **'الفئة (اختياري)'**
  String get tasksCategory;

  /// No description provided for @tasksPriority.
  ///
  /// In ar, this message translates to:
  /// **'الأولوية'**
  String get tasksPriority;

  /// No description provided for @tasksNoPriority.
  ///
  /// In ar, this message translates to:
  /// **'من غير أولوية'**
  String get tasksNoPriority;

  /// No description provided for @tasksNormalPriority.
  ///
  /// In ar, this message translates to:
  /// **'عادية'**
  String get tasksNormalPriority;

  /// No description provided for @tasksHighPriority.
  ///
  /// In ar, this message translates to:
  /// **'أولوية عالية'**
  String get tasksHighPriority;

  /// No description provided for @tasksAssignees.
  ///
  /// In ar, this message translates to:
  /// **'الأعضاء المكلّفين (اختياري)'**
  String get tasksAssignees;

  /// No description provided for @tasksMembersUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نحمّل قائمة الأعضاء.'**
  String get tasksMembersUnavailable;

  /// No description provided for @tasksRemoveUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'شيل الأعضاء اللي خرجوا من البيت من المهمة'**
  String get tasksRemoveUnavailable;

  /// No description provided for @tasksAssignedCount.
  ///
  /// In ar, this message translates to:
  /// **'المكلّفين: {count}'**
  String tasksAssignedCount(int count);

  /// No description provided for @tasksDueHeading.
  ///
  /// In ar, this message translates to:
  /// **'الموعد (اختياري)'**
  String get tasksDueHeading;

  /// No description provided for @tasksDueHouseholdTime.
  ///
  /// In ar, this message translates to:
  /// **'المواعيد بتوقيت البيت: {zone}'**
  String tasksDueHouseholdTime(String zone);

  /// No description provided for @tasksDueDate.
  ///
  /// In ar, this message translates to:
  /// **'يوم التسليم'**
  String get tasksDueDate;

  /// No description provided for @tasksDueTime.
  ///
  /// In ar, this message translates to:
  /// **'وقت التسليم (اختياري)'**
  String get tasksDueTime;

  /// No description provided for @tasksClearDueDate.
  ///
  /// In ar, this message translates to:
  /// **'شيل يوم ووقت التسليم'**
  String get tasksClearDueDate;

  /// No description provided for @tasksClearDueTime.
  ///
  /// In ar, this message translates to:
  /// **'شيل وقت التسليم'**
  String get tasksClearDueTime;

  /// No description provided for @tasksScheduled.
  ///
  /// In ar, this message translates to:
  /// **'المهام المفتوحة بمواعيد'**
  String get tasksScheduled;

  /// No description provided for @tasksNoScheduled.
  ///
  /// In ar, this message translates to:
  /// **'مفيش مهام مفتوحة ليها موعد.'**
  String get tasksNoScheduled;

  /// No description provided for @tasksMoreActions.
  ///
  /// In ar, this message translates to:
  /// **'خيارات المهمة'**
  String get tasksMoreActions;

  /// No description provided for @tasksHistory.
  ///
  /// In ar, this message translates to:
  /// **'سجل إكمال المهمة'**
  String get tasksHistory;

  /// No description provided for @tasksHistoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش إكمال أو إعادة فتح مسجّلة.'**
  String get tasksHistoryEmpty;

  /// No description provided for @tasksHistoryUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نحمّل سجل إكمال المهمة.'**
  String get tasksHistoryUnavailable;

  /// No description provided for @tasksHistoryLimit.
  ///
  /// In ar, this message translates to:
  /// **'آخر ٥٠ تغيير · بتوقيت الجهاز ده'**
  String get tasksHistoryLimit;

  /// No description provided for @tasksReopened.
  ///
  /// In ar, this message translates to:
  /// **'اتفتحت تاني'**
  String get tasksReopened;

  /// No description provided for @tasksMemberUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'اسم العضو مش متاح'**
  String get tasksMemberUnavailable;

  /// No description provided for @tasksRepeat.
  ///
  /// In ar, this message translates to:
  /// **'التكرار (اختياري)'**
  String get tasksRepeat;

  /// No description provided for @tasksRepeatDaily.
  ///
  /// In ar, this message translates to:
  /// **'يومي'**
  String get tasksRepeatDaily;

  /// No description provided for @tasksRepeatWeekly.
  ///
  /// In ar, this message translates to:
  /// **'أسبوعي'**
  String get tasksRepeatWeekly;

  /// No description provided for @tasksRepeatMonthly.
  ///
  /// In ar, this message translates to:
  /// **'شهري'**
  String get tasksRepeatMonthly;

  /// No description provided for @tasksRepeatCustom.
  ///
  /// In ar, this message translates to:
  /// **'فترة تكرار مخصّصة'**
  String get tasksRepeatCustom;

  /// No description provided for @tasksRepeatNone.
  ///
  /// In ar, this message translates to:
  /// **'من غير تكرار'**
  String get tasksRepeatNone;

  /// No description provided for @tasksRepeatDays.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأيام بين كل مرة'**
  String get tasksRepeatDays;

  /// No description provided for @tasksRepeatDaysError.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عدد صحيح من ١ لحد ٣٦٥.'**
  String get tasksRepeatDaysError;

  /// No description provided for @tasksRepeatHint.
  ///
  /// In ar, this message translates to:
  /// **'لما تكمّل المهمة، المرة الجاية بتتحسب من موعدها الحالي.'**
  String get tasksRepeatHint;

  /// No description provided for @tasksRepeatEveryDays.
  ///
  /// In ar, this message translates to:
  /// **'كل {count} يوم'**
  String tasksRepeatEveryDays(int count);

  /// No description provided for @monthReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'التقرير المالي الشهري'**
  String get monthReportTitle;

  /// No description provided for @monthReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تقرير هذا البيت غير متاح.'**
  String get monthReportUnavailable;

  /// No description provided for @reportRangeTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإنفاق حسب الفترة'**
  String get reportRangeTitle;

  /// No description provided for @reportRangeTotal.
  ///
  /// In ar, this message translates to:
  /// **'الإنفاق المؤكد في هذه الفترة'**
  String get reportRangeTotal;

  /// No description provided for @reportRangePick.
  ///
  /// In ar, this message translates to:
  /// **'اختار التواريخ'**
  String get reportRangePick;

  /// No description provided for @reportRangeScope.
  ///
  /// In ar, this message translates to:
  /// **'صافي المصاريف المؤكدة بالعملة المحددة حسب تاريخ الشراء الأصلي. قد تكون المزامنة غير مكتملة. لا يغيّر هذا التقرير الميزانيات الشهرية أو ملفات التصدير.'**
  String get reportRangeScope;

  /// No description provided for @reportRangeDates.
  ///
  /// In ar, this message translates to:
  /// **'من {start} إلى {end}، شامل اليومين'**
  String reportRangeDates(String start, String end);

  /// No description provided for @reportRangeNoData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مصاريف مؤكدة في هذه الفترة على الجهاز.'**
  String get reportRangeNoData;

  /// No description provided for @reportRangeChart.
  ///
  /// In ar, this message translates to:
  /// **'الإنفاق المسجّل حسب اليوم'**
  String get reportRangeChart;

  /// No description provided for @reportRangeChartScope.
  ///
  /// In ar, this message translates to:
  /// **'تظهر الأيام التي فيها سجلات فقط. الأشرطة لها نفس نقطة الصفر والمقياس. مرّر الرسم لعرض أيام أكثر، أو اضغط على يوم لإبراز مبلغه.'**
  String get reportRangeChartScope;

  /// No description provided for @reportRangeSelected.
  ///
  /// In ar, this message translates to:
  /// **'المحدد: {day}، {amount}'**
  String reportRangeSelected(String day, String amount);

  /// No description provided for @monthReportCache.
  ///
  /// In ar, this message translates to:
  /// **'يعتمد على السجلات المؤكدة التي تمت مزامنتها مع هذا الجهاز. قد تكون بيانات الشهر غير مكتملة. المسودات غير مشمولة.'**
  String get monthReportCache;

  /// No description provided for @reportDailySpendTitle.
  ///
  /// In ar, this message translates to:
  /// **'متوسط الإنفاق اليومي المسجّل'**
  String get reportDailySpendTitle;

  /// No description provided for @reportDailySpendValue.
  ///
  /// In ar, this message translates to:
  /// **'{amount} يوميًا على مدى {days} يومًا تقويميًا'**
  String reportDailySpendValue(String amount, String days);

  /// No description provided for @monthReportEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مصاريف مؤكدة لهذا الشهر على هذا الجهاز.'**
  String get monthReportEmpty;

  /// No description provided for @monthReportPrevious.
  ///
  /// In ar, this message translates to:
  /// **'مصاريف الشهر السابق'**
  String get monthReportPrevious;

  /// No description provided for @monthReportChange.
  ///
  /// In ar, this message translates to:
  /// **'الفرق عن الشهر السابق'**
  String get monthReportChange;

  /// No description provided for @monthReportCategories.
  ///
  /// In ar, this message translates to:
  /// **'المصاريف حسب الفئة'**
  String get monthReportCategories;

  /// No description provided for @monthReportUncategorized.
  ///
  /// In ar, this message translates to:
  /// **'بدون فئة'**
  String get monthReportUncategorized;

  /// No description provided for @monthReportLimitUse.
  ///
  /// In ar, this message translates to:
  /// **'نسبة استخدام الميزانية (مقرّبة)'**
  String get monthReportLimitUse;

  /// No description provided for @monthReportPercent.
  ///
  /// In ar, this message translates to:
  /// **'{number}٪'**
  String monthReportPercent(String number);

  /// No description provided for @monthReportStores.
  ///
  /// In ar, this message translates to:
  /// **'المصاريف حسب متجر الفاتورة'**
  String get monthReportStores;

  /// No description provided for @monthReportUnknownStore.
  ///
  /// In ar, this message translates to:
  /// **'المتجر غير مسجل في الفاتورة'**
  String get monthReportUnknownStore;

  /// No description provided for @annualComparisonTitle.
  ///
  /// In ar, this message translates to:
  /// **'نفس الشهور من السنة السابقة'**
  String get annualComparisonTitle;

  /// No description provided for @annualComparisonScope.
  ///
  /// In ar, this message translates to:
  /// **'من يناير حتى الشهر المحدد في كل سنة. الأرقام من سجلات هذا الجهاز، وقد لا يكون الشهر المحدد انتهى بعد.'**
  String get annualComparisonScope;

  /// No description provided for @annualComparisonNoData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد سجلات'**
  String get annualComparisonNoData;

  /// No description provided for @annualComparisonYearAmount.
  ///
  /// In ar, this message translates to:
  /// **'{year}: {amount}'**
  String annualComparisonYearAmount(String year, String amount);

  /// No description provided for @reportCsvShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة CSV'**
  String get reportCsvShare;

  /// No description provided for @reportCsvShareWarning.
  ///
  /// In ar, this message translates to:
  /// **'الملف يحتوي على إجمالي مصاريف البيت والميزانية والفئات وأسماء متاجر الفواتير. اختر التطبيق والمستلم بنفسك. اختر تطبيقًا تثق به لحفظ هذا الملف أو إرساله.'**
  String get reportCsvShareWarning;

  /// No description provided for @reportCsvChooseApp.
  ///
  /// In ar, this message translates to:
  /// **'اختيار التطبيق'**
  String get reportCsvChooseApp;

  /// No description provided for @reportXlsxShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة Excel'**
  String get reportXlsxShare;

  /// No description provided for @reportPdfShare.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة PDF'**
  String get reportPdfShare;

  /// No description provided for @receiptReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفواتير المسجلة'**
  String get receiptReportTitle;

  /// No description provided for @receiptReportScope.
  ///
  /// In ar, this message translates to:
  /// **'يُحسب عدد الفواتير المتزامنة حسب التاريخ والعملة. يُحسب الاسم المطابق مرة واحدة في الشهر. البنود والأسماء لا تمثّل كميات أو هويات منتجات مؤكدة.'**
  String get receiptReportScope;

  /// No description provided for @receiptReportEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فواتير متزامنة لهذا الشهر وهذه العملة.'**
  String get receiptReportEmpty;

  /// No description provided for @receiptReportCount.
  ///
  /// In ar, this message translates to:
  /// **'الفواتير'**
  String get receiptReportCount;

  /// No description provided for @receiptReportLineCount.
  ///
  /// In ar, this message translates to:
  /// **'البنود المسجلة في الفواتير'**
  String get receiptReportLineCount;

  /// No description provided for @receiptReportDistinctNames.
  ///
  /// In ar, this message translates to:
  /// **'أسماء المنتجات المختلفة في الفواتير'**
  String get receiptReportDistinctNames;

  /// No description provided for @pantrySuggestionTitle.
  ///
  /// In ar, this message translates to:
  /// **'وصفات تناسب المخزون'**
  String get pantrySuggestionTitle;

  /// No description provided for @pantrySuggestionScope.
  ///
  /// In ar, this message translates to:
  /// **'يُطابق أسماء المكونات والوحدات والكميات مع المخزون المتزامن. لا يشمل الدفعات التي تجاوزت تاريخ الصلاحية المسجل. تأكد من الموجود قبل الطبخ.'**
  String get pantrySuggestionScope;

  /// No description provided for @pantrySuggestionEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد وصفات محفوظة مطابقة في هذه القائمة.'**
  String get pantrySuggestionEmpty;

  /// No description provided for @pantrySuggestionUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'المخزون أو تاريخ البيت غير متاح.'**
  String get pantrySuggestionUnavailable;

  /// No description provided for @mealFavoritesReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفضلاتي في خطة هذا الشهر'**
  String get mealFavoritesReportTitle;

  /// No description provided for @mealFavoritesReportScope.
  ///
  /// In ar, this message translates to:
  /// **'حتى عشر أكلات من خطة هذا الشهر ضمن مفضلاتك الحالية. لا يعرض هذا القسم تفضيلات الأعضاء الآخرين.'**
  String get mealFavoritesReportScope;

  /// No description provided for @mealFavoritesReportEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مفضلات متزامنة ضمن الأكلات المخططة.'**
  String get mealFavoritesReportEmpty;

  /// No description provided for @mealFavoritesReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'بعض تفاصيل الأكلات المفضلة غير متاحة على هذا الجهاز.'**
  String get mealFavoritesReportUnavailable;

  /// No description provided for @mealEstimateTitle.
  ///
  /// In ar, this message translates to:
  /// **'قدّر تكلفة المكونات الناقصة'**
  String get mealEstimateTitle;

  /// No description provided for @mealEstimateScope.
  ///
  /// In ar, this message translates to:
  /// **'يعتمد على الوصفة والمخزون المتزامنين. اختار الصنف المطابق لكل مكوّن ناقص. التقدير يستخدم آخر سعر مدفوع مؤكّد للكمية المطلوبة، مش سعر شراء العبوة الكاملة حاليًا.'**
  String get mealEstimateScope;

  /// No description provided for @mealEstimateNeeded.
  ///
  /// In ar, this message translates to:
  /// **'المطلوب: {amount}'**
  String mealEstimateNeeded(String amount);

  /// No description provided for @mealEstimateMissing.
  ///
  /// In ar, this message translates to:
  /// **'الناقص: {amount}'**
  String mealEstimateMissing(String amount);

  /// No description provided for @mealEstimateStockUnknown.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن تأكيد الكمية الصالحة من المخزون.'**
  String get mealEstimateStockUnknown;

  /// No description provided for @mealEstimatePickProduct.
  ///
  /// In ar, this message translates to:
  /// **'اختار الصنف المطابق'**
  String get mealEstimatePickProduct;

  /// No description provided for @mealEstimateSource.
  ///
  /// In ar, this message translates to:
  /// **'التقدير {amount}، حسب فاتورة بتاريخ {date}.'**
  String mealEstimateSource(String amount, String date);

  /// No description provided for @mealEstimateNoPrice.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد سعر مؤكد مطابق محدد.'**
  String get mealEstimateNoPrice;

  /// No description provided for @mealEstimateTotal.
  ///
  /// In ar, this message translates to:
  /// **'التكلفة التقديرية للكميات الناقصة: {amount}'**
  String mealEstimateTotal(String amount);

  /// No description provided for @mealEstimateNoTotal.
  ///
  /// In ar, this message translates to:
  /// **'مفيش إجمالي لحد ما تتحدد تكلفة كل المكونات الناقصة.'**
  String get mealEstimateNoTotal;

  /// No description provided for @mealEstimateUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تحتاج وصفة متزامنة وبيانات مخزون موثوقة.'**
  String get mealEstimateUnavailable;

  /// No description provided for @mealReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات المسجلة'**
  String get mealReportTitle;

  /// No description provided for @mealReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'سجلات الوجبات غير متاحة.'**
  String get mealReportUnavailable;

  /// No description provided for @mealReportScope.
  ///
  /// In ar, this message translates to:
  /// **'يعرض الوجبات المتزامنة حسب يومها في الخطة. يشمل عدد الوجبات المطبوخة ما سُجّل كمطبوخ حتى إذا كان الطبخ في يوم آخر. العملة لا تؤثر على العدد.'**
  String get mealReportScope;

  /// No description provided for @mealReportEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد وجبات مخططة متزامنة لهذا الشهر على هذا الجهاز.'**
  String get mealReportEmpty;

  /// No description provided for @mealReportPlanned.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات المخططة'**
  String get mealReportPlanned;

  /// No description provided for @mealReportCooked.
  ///
  /// In ar, this message translates to:
  /// **'سُجّلت كمطبوخة'**
  String get mealReportCooked;

  /// No description provided for @taskReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'المهام المستحقة في هذا الشهر'**
  String get taskReportTitle;

  /// No description provided for @taskReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'سجلات المهام المتزامنة غير متاحة.'**
  String get taskReportUnavailable;

  /// No description provided for @taskReportScope.
  ///
  /// In ar, this message translates to:
  /// **'يعرض آخر حالة متزامنة للمهام المستحقة في الشهر المحدد. يشمل التكرار المهام المفتوحة أو المكتملة. المهام بلا موعد والتغييرات المعلّقة غير مشمولة.'**
  String get taskReportScope;

  /// No description provided for @taskReportEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام متزامنة مستحقة في هذا الشهر.'**
  String get taskReportEmpty;

  /// No description provided for @taskReportRepeating.
  ///
  /// In ar, this message translates to:
  /// **'متكررة'**
  String get taskReportRepeating;

  /// No description provided for @monthPriceChangesTitle.
  ///
  /// In ar, this message translates to:
  /// **'أكبر تغيّرات الأسعار المسجّلة'**
  String get monthPriceChangesTitle;

  /// No description provided for @monthPriceChangesScope.
  ///
  /// In ar, this message translates to:
  /// **'حتى خمسة تغيّرات بنسبة 10٪ أو أكثر عن الشهر السابق. يقارن متوسط السعر المدفوع للعبوة من الفواتير المؤكدة لنفس الصنف والمتجر وحجم العبوة. لا يقيس الخصومات أو التوفير.'**
  String get monthPriceChangesScope;

  /// No description provided for @monthPriceChangesUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'مقارنات الأسعار غير متاحة.'**
  String get monthPriceChangesUnavailable;

  /// No description provided for @monthPriceChangesNoComparable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أسعار مؤكدة قابلة للمقارنة بين الشهرين.'**
  String get monthPriceChangesNoComparable;

  /// No description provided for @monthPriceChangesNone.
  ///
  /// In ar, this message translates to:
  /// **'لم تتغيّر الأسعار المسجّلة القابلة للمقارنة بنسبة 10٪ أو أكثر.'**
  String get monthPriceChangesNone;

  /// No description provided for @monthPriceChangesPack.
  ///
  /// In ar, this message translates to:
  /// **'{store} · {size} {unit} لكل عبوة'**
  String monthPriceChangesPack(String store, String size, String unit);

  /// No description provided for @monthPriceChangesRates.
  ///
  /// In ar, this message translates to:
  /// **'السابق: {before}. المحدد: {after}.'**
  String monthPriceChangesRates(String before, String after);

  /// No description provided for @monthPriceChangesUp.
  ///
  /// In ar, this message translates to:
  /// **'ارتفاع {rate}'**
  String monthPriceChangesUp(String rate);

  /// No description provided for @monthPriceChangesDown.
  ///
  /// In ar, this message translates to:
  /// **'انخفاض {rate}'**
  String monthPriceChangesDown(String rate);

  /// No description provided for @monthPriceChangesSample.
  ///
  /// In ar, this message translates to:
  /// **'بنود الفواتير: {before} في السابق، و{after} في المحدد.'**
  String monthPriceChangesSample(String before, String after);

  /// No description provided for @tripReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'جولات التسوق'**
  String get tripReportTitle;

  /// No description provided for @tripReportAverage.
  ///
  /// In ar, this message translates to:
  /// **'متوسط تكلفة الجولة المسجّلة'**
  String get tripReportAverage;

  /// No description provided for @tripReportAverageBasis.
  ///
  /// In ar, this message translates to:
  /// **'{amount}، محسوب من {priced} من أصل {completed} جولات مكتملة'**
  String tripReportAverageBasis(String amount, String priced, String completed);

  /// No description provided for @tripReportNoCost.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تكاليف مؤكدة للجولات بعملة {currency}.'**
  String tripReportNoCost(String currency);

  /// No description provided for @tripReportStores.
  ///
  /// In ar, this message translates to:
  /// **'المتاجر الأكثر زيارة'**
  String get tripReportStores;

  /// No description provided for @tripReportStoreScope.
  ///
  /// In ar, this message translates to:
  /// **'حتى خمسة أسماء متاجر مسجّلة في جولات مكتملة. يُحسب كل اسم كما كُتب.'**
  String get tripReportStoreScope;

  /// No description provided for @tripReportUnnamed.
  ///
  /// In ar, this message translates to:
  /// **'جولات دون متجر مسجّل'**
  String get tripReportUnnamed;

  /// No description provided for @tripReportScope.
  ///
  /// In ar, this message translates to:
  /// **'عدد جولات التسوق المؤكدة التي انتهت خلال الشهر المحدد بتوقيت البيت، بغض النظر عن العملة. لا يشمل التسوق خارج التطبيق.'**
  String get tripReportScope;

  /// No description provided for @tripReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'عدد الجولات غير متاح. اتصل بالإنترنت وحاول مرة أخرى.'**
  String get tripReportUnavailable;

  /// No description provided for @tripReportCompleted.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت في التطبيق'**
  String get tripReportCompleted;

  /// No description provided for @inventoryReportActivity.
  ///
  /// In ar, this message translates to:
  /// **'حركة المخزون هذا الشهر'**
  String get inventoryReportActivity;

  /// No description provided for @inventoryReportActivityScope.
  ///
  /// In ar, this message translates to:
  /// **'عدد حركات دفعات المخزون المؤكدة خلال الشهر بتوقيت البيت. التخلص بعد تاريخ الصلاحية المسجّل لا يحدد سبب التخلص.'**
  String get inventoryReportActivityScope;

  /// No description provided for @inventoryReportActivityAdded.
  ///
  /// In ar, this message translates to:
  /// **'إضافات الدفعات'**
  String get inventoryReportActivityAdded;

  /// No description provided for @inventoryReportActivityUsed.
  ///
  /// In ar, this message translates to:
  /// **'عمليات استخدام الدفعات'**
  String get inventoryReportActivityUsed;

  /// No description provided for @inventoryReportActivityCorrected.
  ///
  /// In ar, this message translates to:
  /// **'تصحيحات الدفعات'**
  String get inventoryReportActivityCorrected;

  /// No description provided for @inventoryReportActivityDiscarded.
  ///
  /// In ar, this message translates to:
  /// **'عمليات التخلص من الدفعات'**
  String get inventoryReportActivityDiscarded;

  /// No description provided for @inventoryReportActivityProducts.
  ///
  /// In ar, this message translates to:
  /// **'أصناف مختلفة تم التخلص منها'**
  String get inventoryReportActivityProducts;

  /// No description provided for @inventoryReportActivityPast.
  ///
  /// In ar, this message translates to:
  /// **'عمليات التخلص بعد تاريخ الصلاحية المسجّل'**
  String get inventoryReportActivityPast;

  /// No description provided for @inventoryReportActivityUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'بيانات حركة المخزون غير متاحة.'**
  String get inventoryReportActivityUnavailable;

  /// No description provided for @stockReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية المخزون الحالي'**
  String get stockReportTitle;

  /// No description provided for @stockReportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'المخزون المتزامن غير متاح.'**
  String get stockReportUnavailable;

  /// No description provided for @stockReportScope.
  ///
  /// In ar, this message translates to:
  /// **'يحسب الدفعات الموجودة في المخزون المتزامن على الجهاز حسب تاريخ اليوم بتوقيت البيت، بغض النظر عن شهر التقرير المحدد. هذه تواريخ مسجلة وليست تقديرًا لسلامة الطعام أو الهدر.'**
  String get stockReportScope;

  /// No description provided for @stockReportSoon.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية تنتهي اليوم أو خلال ٧ أيام'**
  String get stockReportSoon;

  /// No description provided for @stockReportPast.
  ///
  /// In ar, this message translates to:
  /// **'تجاوزت الصلاحية المسجلة'**
  String get stockReportPast;

  /// No description provided for @stockReportUnknown.
  ///
  /// In ar, this message translates to:
  /// **'بلا تاريخ صلاحية مسجل'**
  String get stockReportUnknown;

  /// No description provided for @taskBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المهام واسترجاعها'**
  String get taskBackupTitle;

  /// No description provided for @taskBackupScopeLabel.
  ///
  /// In ar, this message translates to:
  /// **'لمالك هذا البيت. تشمل النسخة المهام المؤكدة فقط، وليس المصاريف أو المخزون أو سجل المهام. يمكن إضافة المهام الناقصة لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.'**
  String get taskBackupScopeLabel;

  /// No description provided for @taskBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة المهام'**
  String get taskBackupExport;

  /// No description provided for @taskBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي الملف على عناوين المهام وملاحظاتها ومعرّفات الأعضاء. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.'**
  String get taskBackupPrivacy;

  /// No description provided for @taskBackupPick.
  ///
  /// In ar, this message translates to:
  /// **'اختيار نسخة لمعاينة الاسترجاع'**
  String get taskBackupPick;

  /// No description provided for @taskBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع المهام'**
  String get taskBackupPreview;

  /// No description provided for @taskBackupPreviewScope.
  ///
  /// In ar, this message translates to:
  /// **'لم يتغيّر شيء. راجع الأعداد قبل الاسترجاع.'**
  String get taskBackupPreviewScope;

  /// No description provided for @taskBackupPreviewMissing.
  ///
  /// In ar, this message translates to:
  /// **'المهام الناقصة: {count}'**
  String taskBackupPreviewMissing(int count);

  /// No description provided for @taskBackupPreviewUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'المهام المطابقة: {count}'**
  String taskBackupPreviewUnchanged(int count);

  /// No description provided for @taskBackupPreviewConflicts.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت منذ النسخ: {count}'**
  String taskBackupPreviewConflicts(int count);

  /// No description provided for @taskBackupPreviewUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'بيانات مرتبطة غير متاحة: {count}'**
  String taskBackupPreviewUnavailable(int count);

  /// No description provided for @taskBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع أي مهام من هذا الملف ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة.'**
  String get taskBackupBlocked;

  /// No description provided for @taskBackupRestoreConfirm.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع المهام الناقصة'**
  String get taskBackupRestoreConfirm;

  /// No description provided for @taskBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة المهام. تأكد من نوع الملف والبيت.'**
  String get taskBackupInvalid;

  /// No description provided for @taskBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت المهام بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get taskBackupStale;

  /// No description provided for @taskBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المهام غير متاح. تحقق من الاتصال وصلاحيتك في البيت.'**
  String get taskBackupUnavailable;

  /// No description provided for @taskBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'المهام المسترجعة: {count}'**
  String taskBackupRestored(int count);

  /// No description provided for @taskBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ المهام'**
  String get taskBackupOpen;

  /// No description provided for @backupSettingsSection.
  ///
  /// In ar, this message translates to:
  /// **'نسخ البيت الاحتياطية'**
  String get backupSettingsSection;

  /// No description provided for @recipeBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ الوصفات والأفكار'**
  String get recipeBackupOpen;

  /// No description provided for @recipeBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الوصفات والأفكار'**
  String get recipeBackupTitle;

  /// No description provided for @recipeBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'لمالك هذا البيت. تشمل النسخة الوصفات وأفكار الأكل المؤكدة، وليس خطط الوجبات أو المفضلة أو التصويت. يمكن استرجاع الناقص لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.'**
  String get recipeBackupScope;

  /// No description provided for @recipeBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير الوصفات والأفكار'**
  String get recipeBackupExport;

  /// No description provided for @recipeBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي الملف على وصفات وأفكار أكل وملاحظات ومعرّفات أصحابها. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.'**
  String get recipeBackupPrivacy;

  /// No description provided for @recipeBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع الوصفات والأفكار'**
  String get recipeBackupPreview;

  /// No description provided for @recipeBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'الوصفات والأفكار الناقصة: {count}'**
  String recipeBackupMissing(int count);

  /// No description provided for @recipeBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String recipeBackupUnchanged(int count);

  /// No description provided for @recipeBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع أي وصفات أو أفكار ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة.'**
  String get recipeBackupBlocked;

  /// No description provided for @recipeBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع الوصفات والأفكار الناقصة'**
  String get recipeBackupRestore;

  /// No description provided for @recipeBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المسترجعة: {count}'**
  String recipeBackupRestored(int count);

  /// No description provided for @recipeBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الوصفات غير متاح. تحقق من الاتصال وصلاحيتك في البيت.'**
  String get recipeBackupUnavailable;

  /// No description provided for @recipeBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الوصفات أو الأفكار بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get recipeBackupStale;

  /// No description provided for @recipeBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة الوصفات. تأكد من نوع الملف والبيت.'**
  String get recipeBackupInvalid;

  /// No description provided for @mealBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ الوجبات'**
  String get mealBackupOpen;

  /// No description provided for @mealBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الوجبات واسترجاعها'**
  String get mealBackupTitle;

  /// No description provided for @mealBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'لمالك هذا البيت. تشمل النسخة خطط الوجبات المؤكدة وما إذا تم طهيها. الوصفات وأفكار الأكل لها نسخة منفصلة. يمكن استرجاع الوجبات الناقصة لنفس البيت دون استبدال الموجود. يلزم اتصال بالإنترنت.'**
  String get mealBackupScope;

  /// No description provided for @mealBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة الوجبات'**
  String get mealBackupExport;

  /// No description provided for @mealBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي الملف على خطط وجبات وتواريخ ومعرّفات من طهوا الوجبات. الملف غير مشفّر، فاحفظه في مكان تثق به. يمكن استرجاعه لنفس البيت على هذه الخدمة فقط.'**
  String get mealBackupPrivacy;

  /// No description provided for @mealBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع الوجبات'**
  String get mealBackupPreview;

  /// No description provided for @mealBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات الناقصة: {count}'**
  String mealBackupMissing(int count);

  /// No description provided for @mealBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات المطابقة: {count}'**
  String mealBackupUnchanged(int count);

  /// No description provided for @mealBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'وجبات أو مواعيد متعارضة: {count}'**
  String mealBackupConflicts(int count);

  /// No description provided for @mealBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع أي وجبات ما دامت هناك تعارضات أو بيانات مرتبطة ناقصة. استرجع الوصفة أو فكرة الأكل المطلوبة أولًا.'**
  String get mealBackupBlocked;

  /// No description provided for @mealBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع الوجبات الناقصة'**
  String get mealBackupRestore;

  /// No description provided for @mealBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات المسترجعة: {count}'**
  String mealBackupRestored(int count);

  /// No description provided for @mealBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الوجبات غير متاح. تحقق من الاتصال وصلاحيتك في البيت.'**
  String get mealBackupUnavailable;

  /// No description provided for @mealBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الوجبات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get mealBackupStale;

  /// No description provided for @mealBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة الوجبات. تأكد من نوع الملف والبيت.'**
  String get mealBackupInvalid;

  /// No description provided for @inventoryBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ المخزون'**
  String get inventoryBackupOpen;

  /// No description provided for @inventoryBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المخزون واسترجاعه'**
  String get inventoryBackupTitle;

  /// No description provided for @inventoryBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة أصناف المخزون المؤكدة ودفعاتها وسجل حركتها. يمكن للمالك استرجاع السجلات الناقصة لنفس البيت فقط إذا لم تُسجّل تغييرات في المخزون منذ النسخ. يلزم اتصال بالإنترنت.'**
  String get inventoryBackupScope;

  /// No description provided for @inventoryBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة المخزون'**
  String get inventoryBackupExport;

  /// No description provided for @inventoryBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على سجلات مخزون خاصة وروابط لبنود الإيصالات، دون مبالغها أو صورها. احفظه في مكان تثق به.'**
  String get inventoryBackupPrivacy;

  /// No description provided for @inventoryBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع المخزون'**
  String get inventoryBackupPreview;

  /// No description provided for @inventoryBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'الأصناف أو الدفعات الناقصة: {count}'**
  String inventoryBackupMissing(int count);

  /// No description provided for @inventoryBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String inventoryBackupUnchanged(int count);

  /// No description provided for @inventoryBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'الأصناف أو الدفعات المتعارضة: {count}'**
  String inventoryBackupConflicts(int count);

  /// No description provided for @inventoryBackupUnresolved.
  ///
  /// In ar, this message translates to:
  /// **'روابط ناقصة أو حركة مخزون أحدث: {count}'**
  String inventoryBackupUnresolved(int count);

  /// No description provided for @inventoryBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن يُسترجع المخزون من هذا الملف. قد تكون حركة المخزون تغيّرت، أو توجد سجلات مطلوبة ناقصة أو متعارضة.'**
  String get inventoryBackupBlocked;

  /// No description provided for @inventoryBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع سجلات المخزون الناقصة'**
  String get inventoryBackupRestore;

  /// No description provided for @inventoryBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'سجلات المخزون المسترجعة: {count}'**
  String inventoryBackupRestored(int count);

  /// No description provided for @inventoryBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المخزون غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.'**
  String get inventoryBackupUnavailable;

  /// No description provided for @inventoryBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر المخزون بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get inventoryBackupStale;

  /// No description provided for @inventoryBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة المخزون. تأكد من نوع الملف والبيت وحجمه.'**
  String get inventoryBackupInvalid;

  /// No description provided for @budgetBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ حدود الميزانية'**
  String get budgetBackupOpen;

  /// No description provided for @budgetBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ حدود الميزانية واسترجاعها'**
  String get budgetBackupTitle;

  /// No description provided for @budgetBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة حدود الميزانية الشهرية المؤكدة، دون المصروفات أو الإيصالات أو المبالغ المستردة. يمكن للمالك استرجاع الحدود الناقصة لنفس البيت فقط. لن يُسترجع حدّ تغيّر منذ النسخ. يلزم اتصال بالإنترنت.'**
  String get budgetBackupScope;

  /// No description provided for @budgetBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير حدود الميزانية'**
  String get budgetBackupExport;

  /// No description provided for @budgetBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي الملف على حدود ميزانية وفئات ومعرّفات خاصة. الملف غير مشفّر، فاحفظه في مكان تثق به.'**
  String get budgetBackupPrivacy;

  /// No description provided for @budgetBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع حدود الميزانية'**
  String get budgetBackupPreview;

  /// No description provided for @budgetBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'الحدود الناقصة: {count}'**
  String budgetBackupMissing(int count);

  /// No description provided for @budgetBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'الحدود المطابقة: {count}'**
  String budgetBackupUnchanged(int count);

  /// No description provided for @budgetBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'حدود ميزانية متعارضة: {count}'**
  String budgetBackupConflicts(int count);

  /// No description provided for @budgetBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع حدود الميزانية ما دامت هناك تعارضات أو روابط ناقصة أو تعديلات أحدث.'**
  String get budgetBackupBlocked;

  /// No description provided for @budgetBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع الحدود الناقصة'**
  String get budgetBackupRestore;

  /// No description provided for @budgetBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'الحدود المسترجعة: {count}'**
  String budgetBackupRestored(int count);

  /// No description provided for @budgetBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ حدود الميزانية غير متاح. تحقق من الاتصال وصلاحيتك في البيت.'**
  String get budgetBackupUnavailable;

  /// No description provided for @budgetBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت حدود الميزانية بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get budgetBackupStale;

  /// No description provided for @budgetBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة حدود الميزانية. تأكد من نوع الملف والبيت.'**
  String get budgetBackupInvalid;

  /// No description provided for @expenseBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ المصروفات المستقلة'**
  String get expenseBackupOpen;

  /// No description provided for @expenseBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المصروفات المستقلة'**
  String get expenseBackupTitle;

  /// No description provided for @expenseBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة المصروفات المؤكدة غير المرتبطة بإيصال أو مشوار تسوق، مع المبالغ المستردة والتعديلات عليها. يمكن للمالك استرجاع المصروفات الناقصة لنفس البيت فقط. يلزم اتصال بالإنترنت.'**
  String get expenseBackupScope;

  /// No description provided for @expenseBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير المصروفات المستقلة'**
  String get expenseBackupExport;

  /// No description provided for @expenseBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على مبالغ وأسماء مصروفات وملاحظات خاصة. احفظه في مكان تثق به. لا يشمل الإيصالات أو مشاوير التسوق.'**
  String get expenseBackupPrivacy;

  /// No description provided for @expenseBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع المصروفات'**
  String get expenseBackupPreview;

  /// No description provided for @expenseBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'المصروفات الناقصة: {count}'**
  String expenseBackupMissing(int count);

  /// No description provided for @expenseBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String expenseBackupUnchanged(int count);

  /// No description provided for @expenseBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'مشتريات متعارضة: {count}'**
  String expenseBackupConflicts(int count);

  /// No description provided for @expenseBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع مصروفات إذا تعارضت عملية شراء، أو وُجد تعديل أحدث، أو تعذّر التحقق من سجلاتها الأصلية.'**
  String get expenseBackupBlocked;

  /// No description provided for @expenseBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع المصروفات الناقصة'**
  String get expenseBackupRestore;

  /// No description provided for @expenseBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'المصروفات المسترجعة: {count}'**
  String expenseBackupRestored(int count);

  /// No description provided for @expenseBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المصروفات المستقلة غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.'**
  String get expenseBackupUnavailable;

  /// No description provided for @expenseBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت المصروفات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get expenseBackupStale;

  /// No description provided for @expenseBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة المصروفات. تأكد من نوع الملف والبيت.'**
  String get expenseBackupInvalid;

  /// No description provided for @receiptPurchaseBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ المشتريات بإيصالات'**
  String get receiptPurchaseBackupOpen;

  /// No description provided for @receiptPurchaseBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المشتريات بإيصالات'**
  String get receiptPurchaseBackupTitle;

  /// No description provided for @receiptPurchaseBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة المشتريات المؤكدة المرتبطة بإيصالات وبنودها وتعديلاتها المسجلة. لا تشمل الصور أو المشتريات المرتبطة بمشوار تسوق. يمكن استرجاع المشتريات الناقصة لنفس البيت. يلزم اتصال بالإنترنت.'**
  String get receiptPurchaseBackupScope;

  /// No description provided for @receiptPurchaseBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير المشتريات بإيصالات'**
  String get receiptPurchaseBackupExport;

  /// No description provided for @receiptPurchaseBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على تفاصيل الإيصالات والمبالغ والتعديلات ومعرّفات أصحابها. احفظه في مكان تثق به. لا يشمل صور الإيصالات.'**
  String get receiptPurchaseBackupPrivacy;

  /// No description provided for @receiptPurchaseBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع المشتريات بإيصالات'**
  String get receiptPurchaseBackupPreview;

  /// No description provided for @receiptPurchaseBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'المشتريات الناقصة: {count}'**
  String receiptPurchaseBackupMissing(int count);

  /// No description provided for @receiptPurchaseBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String receiptPurchaseBackupUnchanged(int count);

  /// No description provided for @receiptPurchaseBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'مشتريات متعارضة: {count}'**
  String receiptPurchaseBackupConflicts(int count);

  /// No description provided for @receiptPurchaseBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن يتم الاسترجاع إذا تعارضت مشتريات، أو تغيّرت السجلات المالية منذ النسخ، أو ارتبط إيصال بالمخزون أو بمشوار تسوق.'**
  String get receiptPurchaseBackupBlocked;

  /// No description provided for @receiptPurchaseBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع المشتريات الناقصة'**
  String get receiptPurchaseBackupRestore;

  /// No description provided for @receiptPurchaseBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'المشتريات المسترجعة: {count}'**
  String receiptPurchaseBackupRestored(int count);

  /// No description provided for @receiptPurchaseBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المشتريات بإيصالات غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.'**
  String get receiptPurchaseBackupUnavailable;

  /// No description provided for @receiptPurchaseBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت السجلات بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get receiptPurchaseBackupStale;

  /// No description provided for @receiptPurchaseBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة المشتريات بإيصالات. تأكد من نوع الملف والبيت.'**
  String get receiptPurchaseBackupInvalid;

  /// No description provided for @shoppingExportOpen.
  ///
  /// In ar, this message translates to:
  /// **'تصدير بيانات التسوق'**
  String get shoppingExportOpen;

  /// No description provided for @shoppingExportTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصدير بيانات التسوق'**
  String get shoppingExportTitle;

  /// No description provided for @shoppingExportScope.
  ///
  /// In ar, this message translates to:
  /// **'لمالك البيت. يشمل القوائم والمنتجات وعناصر التسوق وجداول الشراء المتكرر والمشاوير المتزامنة. الملف للرجوع إليه فقط، ولا يمكن استرجاع القوائم أو إعادة تشغيل الجداول منه. لا يشمل تفاصيل الإيصالات أو كلمات المرور أو الصور.'**
  String get shoppingExportScope;

  /// No description provided for @shoppingExportAction.
  ///
  /// In ar, this message translates to:
  /// **'اختيار مكان التصدير'**
  String get shoppingExportAction;

  /// No description provided for @shoppingExportPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على تفاصيل التسوق والتكاليف ومعرّفات الأعضاء. احفظه في مكان تثق به. لن يتم إرسال البيانات تلقائيًا.'**
  String get shoppingExportPrivacy;

  /// No description provided for @shoppingExportUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تصدير التسوق غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.'**
  String get shoppingExportUnavailable;

  /// No description provided for @shoppingBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ قوائم التسوق'**
  String get shoppingBackupOpen;

  /// No description provided for @shoppingBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ قوائم التسوق'**
  String get shoppingBackupTitle;

  /// No description provided for @shoppingBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة المنتجات والقوائم المؤكدة والعناصر غير المرتبطة بجدول شراء متكرر. لا تشمل المشاوير أو الإيصالات المرتبطة أو الصور أو الباركود. يمكن استرجاع السجلات الناقصة لنفس البيت دون التراجع عن الحذف. يلزم اتصال بالإنترنت.'**
  String get shoppingBackupScope;

  /// No description provided for @shoppingBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة قوائم التسوق'**
  String get shoppingBackupExport;

  /// No description provided for @shoppingBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على أسماء قوائم وملاحظات وأسعار ومعرّفات أعضاء خاصة. احفظه في مكان تثق به.'**
  String get shoppingBackupPrivacy;

  /// No description provided for @shoppingBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع قوائم التسوق'**
  String get shoppingBackupPreview;

  /// No description provided for @shoppingBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'سجلات التسوق الناقصة: {count}'**
  String shoppingBackupMissing(int count);

  /// No description provided for @shoppingBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String shoppingBackupUnchanged(int count);

  /// No description provided for @shoppingBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'سجلات التسوق المتعارضة: {count}'**
  String shoppingBackupConflicts(int count);

  /// No description provided for @shoppingBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع سجلات ما دامت هناك تعارضات أو سجلات محذوفة أو أحدث أو روابط ناقصة.'**
  String get shoppingBackupBlocked;

  /// No description provided for @shoppingBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع سجلات التسوق الناقصة'**
  String get shoppingBackupRestore;

  /// No description provided for @shoppingBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'سجلات التسوق المسترجعة: {count}'**
  String shoppingBackupRestored(int count);

  /// No description provided for @shoppingBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ التسوق غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.'**
  String get shoppingBackupUnavailable;

  /// No description provided for @shoppingBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت سجلات التسوق بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get shoppingBackupStale;

  /// No description provided for @shoppingBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة التسوق. تأكد من نوع الملف والبيت.'**
  String get shoppingBackupInvalid;

  /// No description provided for @tripBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ مشاوير التسوق المكتملة'**
  String get tripBackupOpen;

  /// No description provided for @tripBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المشاوير المكتملة'**
  String get tripBackupTitle;

  /// No description provided for @tripBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة مشاوير التسوق المكتملة وسجلات الدفع المؤكدة إن وُجدت. لا تشمل المشاوير الجارية أو المتوقفة مؤقتًا أو صور الإيصالات. يسترجع السجل الناقص لنفس البيت دون إعادة الدفع. يلزم اتصال بالإنترنت.'**
  String get tripBackupScope;

  /// No description provided for @tripBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير المشاوير المكتملة'**
  String get tripBackupExport;

  /// No description provided for @tripBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على سجل التسوق وتفاصيل الإيصالات والمبالغ ومعرّفات الأعضاء. احفظه في مكان تثق به.'**
  String get tripBackupPrivacy;

  /// No description provided for @tripBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع المشاوير المكتملة'**
  String get tripBackupPreview;

  /// No description provided for @tripBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'سجلات المشاوير الناقصة: {count}'**
  String tripBackupMissing(int count);

  /// No description provided for @tripBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المطابقة: {count}'**
  String tripBackupUnchanged(int count);

  /// No description provided for @tripBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'سجلات مشاوير متعارضة: {count}'**
  String tripBackupConflicts(int count);

  /// No description provided for @tripBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع المشاوير إذا نقصت سجلات التأكيد، أو استُخدم إيصال للمخزون، أو وُجدت بيانات أحدث أو متعارضة.'**
  String get tripBackupBlocked;

  /// No description provided for @tripBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع سجلات المشاوير الناقصة'**
  String get tripBackupRestore;

  /// No description provided for @tripBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'سجلات المشاوير المسترجعة: {count}'**
  String tripBackupRestored(int count);

  /// No description provided for @tripBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ المشاوير غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم النسخة.'**
  String get tripBackupUnavailable;

  /// No description provided for @tripBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت سجلات المشاوير بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get tripBackupStale;

  /// No description provided for @tripBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة المشاوير. تأكد من نوع الملف والبيت.'**
  String get tripBackupInvalid;

  /// No description provided for @recurringBackupOpen.
  ///
  /// In ar, this message translates to:
  /// **'إدارة نسخ الشراء المتكرر'**
  String get recurringBackupOpen;

  /// No description provided for @recurringBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الشراء المتكرر'**
  String get recurringBackupTitle;

  /// No description provided for @recurringBackupScope.
  ///
  /// In ar, this message translates to:
  /// **'تشمل النسخة قواعد الشراء المتكرر المؤكدة وسجل مرات تشغيلها. تبقى القاعدة متوقفة بعد الاسترجاع ولا تعيد أي مرة سابقة. يمكن للمالك اختيار موعد مستقبلي من الجداول المسترجعة. لنفس البيت فقط.'**
  String get recurringBackupScope;

  /// No description provided for @recurringBackupExport.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة الشراء المتكرر'**
  String get recurringBackupExport;

  /// No description provided for @recurringBackupPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'يحتوي هذا الملف غير المشفّر على جداول شراء وتكاليف ومعرّفات أعضاء خاصة. احفظه في مكان تثق به.'**
  String get recurringBackupPrivacy;

  /// No description provided for @recurringBackupPreview.
  ///
  /// In ar, this message translates to:
  /// **'معاينة استرجاع جداول الشراء'**
  String get recurringBackupPreview;

  /// No description provided for @recurringBackupMissing.
  ///
  /// In ar, this message translates to:
  /// **'الجداول الناقصة: {count}'**
  String recurringBackupMissing(int count);

  /// No description provided for @recurringBackupUnchanged.
  ///
  /// In ar, this message translates to:
  /// **'الجداول المطابقة: {count}'**
  String recurringBackupUnchanged(int count);

  /// No description provided for @recurringBackupConflicts.
  ///
  /// In ar, this message translates to:
  /// **'الجداول المتعارضة: {count}'**
  String recurringBackupConflicts(int count);

  /// No description provided for @recurringBackupBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لن تُسترجع الجداول إذا وُجدت روابط ناقصة أو سجلات أحدث أو تعارضات.'**
  String get recurringBackupBlocked;

  /// No description provided for @recurringBackupRestore.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع الجداول وهي متوقفة'**
  String get recurringBackupRestore;

  /// No description provided for @recurringBackupRestored.
  ///
  /// In ar, this message translates to:
  /// **'الجداول المسترجعة وهي متوقفة: {count}'**
  String recurringBackupRestored(int count);

  /// No description provided for @recurringBackupUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'نسخ جداول الشراء غير متاح. تحقق من الاتصال وصلاحيتك في البيت وحجم الملف.'**
  String get recurringBackupUnavailable;

  /// No description provided for @recurringBackupStale.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الجداول بعد المعاينة. افتح الملف وراجع الأعداد الجديدة.'**
  String get recurringBackupStale;

  /// No description provided for @recurringBackupInvalid.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام نسخة الجداول. تأكد من نوع الملف والبيت.'**
  String get recurringBackupInvalid;

  /// No description provided for @recoveredSchedulesOpen.
  ///
  /// In ar, this message translates to:
  /// **'الجداول المسترجعة'**
  String get recoveredSchedulesOpen;

  /// No description provided for @recoveredSchedulesScope.
  ///
  /// In ar, this message translates to:
  /// **'لن تعمل الجداول المسترجعة حتى تختار وتؤكد موعدًا مستقبليًا بتوقيت البيت. لن تُعاد المواعيد السابقة.'**
  String get recoveredSchedulesScope;

  /// No description provided for @recoveredSchedulesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد جداول مسترجعة نشطة بانتظار تحديد موعد بدء.'**
  String get recoveredSchedulesEmpty;

  /// No description provided for @recoveredSchedulesChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختيار الموعد'**
  String get recoveredSchedulesChoose;

  /// No description provided for @recoveredSchedulesStart.
  ///
  /// In ar, this message translates to:
  /// **'البدء من هذا الموعد'**
  String get recoveredSchedulesStart;

  /// No description provided for @recoveredSchedulesConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد تشغيل هذا الجدول من {stamp} ({timezone})؟ لن تُعاد المواعيد السابقة.'**
  String recoveredSchedulesConfirm(String stamp, String timezone);

  /// No description provided for @recoveredSchedulesInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اختر موعدًا مستقبليًا يطابق القاعدة بتوقيت البيت الحالي، ثم حاول مرة أخرى.'**
  String get recoveredSchedulesInvalid;

  /// No description provided for @shareRecipe.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الوصفة'**
  String get shareRecipe;

  /// No description provided for @shareReceiptSummary.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة ملخص الإيصال'**
  String get shareReceiptSummary;

  /// No description provided for @shareReceiptTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الإيصال'**
  String get shareReceiptTotal;

  /// No description provided for @shareExactTextPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'راجع النص قبل مشاركته. اختر التطبيق والمستلم على جهازك. لن يُرسل شيء تلقائيًا.'**
  String get shareExactTextPrivacy;

  /// No description provided for @monthReportRecorders.
  ///
  /// In ar, this message translates to:
  /// **'المصروفات حسب من سجّلها'**
  String get monthReportRecorders;

  /// No description provided for @monthReportRecordersScope.
  ///
  /// In ar, this message translates to:
  /// **'تُنسب المصروفات لمن سجّلها، وليس بالضرورة لمن دفعها. تُحسب المبالغ المستردة والتصحيحات مع المصروف الأصلي.'**
  String get monthReportRecordersScope;

  /// No description provided for @monthReportRecorderUnknown.
  ///
  /// In ar, this message translates to:
  /// **'عضو غير متاح أو غير مسجل'**
  String get monthReportRecorderUnknown;

  /// No description provided for @monthReportYou.
  ///
  /// In ar, this message translates to:
  /// **'أنت'**
  String get monthReportYou;

  /// No description provided for @receiptFrequencyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر ظهورًا في الإيصالات'**
  String get receiptFrequencyTitle;

  /// No description provided for @receiptFrequencyScope.
  ///
  /// In ar, this message translates to:
  /// **'حتى خمسة أسماء في الشهر والعملة المحددين، حسب عدد الإيصالات. يُحسب الاسم مرة واحدة في كل إيصال. يعتمد العدّ على الاسم المسجل، وليس هوية المنتج أو الكميات أو زيارات المتجر.'**
  String get receiptFrequencyScope;

  /// No description provided for @receiptFrequencyProducts.
  ///
  /// In ar, this message translates to:
  /// **'المنتجات حسب عدد الإيصالات'**
  String get receiptFrequencyProducts;

  /// No description provided for @receiptFrequencyStores.
  ///
  /// In ar, this message translates to:
  /// **'المتاجر حسب عدد الإيصالات'**
  String get receiptFrequencyStores;

  /// No description provided for @mealFrequencyTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر تسجيلًا كمطهو'**
  String get mealFrequencyTitle;

  /// No description provided for @mealFrequencyScope.
  ///
  /// In ar, this message translates to:
  /// **'حتى خمس وجبات محفوظة بحسب عدد مرات تسجيلها كمطهوة في الشهر المخطط لها. الأسماء من الوصفات والأفكار المتزامنة.'**
  String get mealFrequencyScope;

  /// No description provided for @mealFrequencyUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'بعض أسماء الوجبات أو كلها غير متاحة على هذا الجهاز.'**
  String get mealFrequencyUnavailable;

  /// No description provided for @receiptDiscountTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخصم المسجّل'**
  String get receiptDiscountTitle;

  /// No description provided for @receiptDiscountEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الخصم المسجّل'**
  String get receiptDiscountEdit;

  /// No description provided for @receiptDiscountScope.
  ///
  /// In ar, this message translates to:
  /// **'قيمة الخصم كما هي مكتوبة في الإيصال. لا تغيّر الإجمالي المدفوع أو أي مصروف.'**
  String get receiptDiscountScope;

  /// No description provided for @receiptDiscountInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب مبلغًا صحيحًا أو اتركه فارغًا لحذف السجل.'**
  String get receiptDiscountInvalid;

  /// No description provided for @receiptDiscountUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'الخصم المسجّل غير متاح الآن.'**
  String get receiptDiscountUnavailable;

  /// No description provided for @receiptDiscountNotRecorded.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد خصم مسجّل على هذا الإيصال.'**
  String get receiptDiscountNotRecorded;

  /// No description provided for @receiptDiscountCheckSave.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر حفظ الخصم. راجع الإيصال وحاول مرة أخرى.'**
  String get receiptDiscountCheckSave;

  /// No description provided for @receiptDiscountMonthTitle.
  ///
  /// In ar, this message translates to:
  /// **'خصومات الإيصالات المسجّلة'**
  String get receiptDiscountMonthTitle;

  /// No description provided for @receiptDiscountCoverage.
  ///
  /// In ar, this message translates to:
  /// **'{total} مسجّلة على {recorded} من {receipts} إيصالات مؤكدة.'**
  String receiptDiscountCoverage(
    Object total,
    Object recorded,
    Object receipts,
  );

  /// No description provided for @receiptDiscountMonthEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خصومات مسجّلة لهذا الشهر.'**
  String get receiptDiscountMonthEmpty;

  /// No description provided for @mealEstimateHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقديرات الأكلات المحفوظة'**
  String get mealEstimateHistoryTitle;

  /// No description provided for @mealEstimateHistoryScope.
  ///
  /// In ar, this message translates to:
  /// **'تقديرات المكونات الناقصة المحفوظة فقط. لا تمثّل التكلفة الفعلية للوجبات.'**
  String get mealEstimateHistoryScope;

  /// No description provided for @mealEstimateHistoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تقديرات محفوظة لهذا الشهر وهذه العملة.'**
  String get mealEstimateHistoryEmpty;

  /// No description provided for @mealEstimateHistoryUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'التقديرات المحفوظة غير متاحة الآن.'**
  String get mealEstimateHistoryUnavailable;

  /// No description provided for @mealEstimateHistoryUnknown.
  ///
  /// In ar, this message translates to:
  /// **'الوصفة غير متاحة على هذا الجهاز'**
  String get mealEstimateHistoryUnknown;

  /// No description provided for @mealEstimateSavedAt.
  ///
  /// In ar, this message translates to:
  /// **'حُفظ {date} · {ingredients} مكونات تم التحقق منها'**
  String mealEstimateSavedAt(Object date, Object ingredients);

  /// No description provided for @mealEstimatePlanOpen.
  ///
  /// In ar, this message translates to:
  /// **'تقدير هذه الوجبة'**
  String get mealEstimatePlanOpen;

  /// No description provided for @mealEstimateSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ التقدير'**
  String get mealEstimateSave;

  /// No description provided for @mealEstimateSaveDone.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التقدير.'**
  String get mealEstimateSaveDone;

  /// No description provided for @mealEstimateSaveError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تأكيد الحفظ. راجع التقدير الحالي قبل المحاولة مرة أخرى.'**
  String get mealEstimateSaveError;

  /// No description provided for @mealEstimateWeekOpen.
  ///
  /// In ar, this message translates to:
  /// **'تقدير مشتريات الأسبوع'**
  String get mealEstimateWeekOpen;

  /// No description provided for @mealEstimateWeekScope.
  ///
  /// In ar, this message translates to:
  /// **'يجمع مكونات وجبات الأسبوع المتزامنة المقررة من اليوم ولم تُعلّم كمطبوخة. يُحسب المخزون مرة واحدة، ويُستبعد ما تنتهي صلاحيته قبل آخر وجبة. هذا تقدير للكميات الناقصة، وليس مصروفًا فعليًا أو سعر العبوات الكاملة.'**
  String get mealEstimateWeekScope;

  /// No description provided for @mealEstimateWeekIncomplete.
  ///
  /// In ar, this message translates to:
  /// **'بعض الوجبات المخططة ليس لها مكونات متزامنة. لا يوجد تقدير للأسبوع بعد.'**
  String get mealEstimateWeekIncomplete;

  /// No description provided for @mealEstimateWeekEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد وجبات قادمة غير مطبوخة في هذا الأسبوع.'**
  String get mealEstimateWeekEmpty;

  /// No description provided for @mealEstimateWeekUsesThrough.
  ///
  /// In ar, this message translates to:
  /// **'يُحسب المخزون الصالح حتى {date}.'**
  String mealEstimateWeekUsesThrough(Object date);

  /// No description provided for @notificationInboxTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationInboxTitle;

  /// No description provided for @notificationInboxUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول إلى بيتك لعرض الإشعارات.'**
  String get notificationInboxUnavailable;

  /// No description provided for @notificationInboxError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديث الإشعارات. جرّب تحديث القائمة.'**
  String get notificationInboxError;

  /// No description provided for @notificationInboxRefresh.
  ///
  /// In ar, this message translates to:
  /// **'تحديث'**
  String get notificationInboxRefresh;

  /// No description provided for @notificationInboxReadAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get notificationInboxReadAll;

  /// No description provided for @notificationInboxReadOne.
  ///
  /// In ar, this message translates to:
  /// **'تحديد كمقروء'**
  String get notificationInboxReadOne;

  /// No description provided for @notificationInboxEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات بعد.'**
  String get notificationInboxEmpty;

  /// No description provided for @notificationInboxMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض الإشعارات الأقدم'**
  String get notificationInboxMore;

  /// No description provided for @notificationInboxShopping.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد في السوق'**
  String get notificationInboxShopping;

  /// No description provided for @notificationInboxRecurring.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بمشتريات متكررة'**
  String get notificationInboxRecurring;

  /// No description provided for @notificationInboxMeal.
  ///
  /// In ar, this message translates to:
  /// **'تحديث خطة الأكل'**
  String get notificationInboxMeal;

  /// No description provided for @notificationInboxBudget.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الميزانية'**
  String get notificationInboxBudget;

  /// No description provided for @notificationInboxGeneric.
  ///
  /// In ar, this message translates to:
  /// **'تحديث في البيت'**
  String get notificationInboxGeneric;

  /// No description provided for @notificationPrefsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات الإشعارات'**
  String get notificationPrefsTitle;

  /// No description provided for @notificationPrefsScope.
  ///
  /// In ar, this message translates to:
  /// **'اختَر التحديثات التي تريد استقبالها. التغييرات لا تمسح سجل الإشعارات.'**
  String get notificationPrefsScope;

  /// No description provided for @notificationPrefsQuiet.
  ///
  /// In ar, this message translates to:
  /// **'ساعات الهدوء'**
  String get notificationPrefsQuiet;

  /// No description provided for @notificationPrefsZone.
  ///
  /// In ar, this message translates to:
  /// **'يتأجل إرسال الإشعارات في ساعات الهدوء حسب توقيت {zone}.'**
  String notificationPrefsZone(Object zone);

  /// No description provided for @notificationPrefsStart.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ'**
  String get notificationPrefsStart;

  /// No description provided for @notificationPrefsEnd.
  ///
  /// In ar, this message translates to:
  /// **'تنتهي'**
  String get notificationPrefsEnd;

  /// No description provided for @notificationPrefsUnset.
  ///
  /// In ar, this message translates to:
  /// **'غير محدد'**
  String get notificationPrefsUnset;

  /// No description provided for @notificationPrefsClear.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف ساعات الهدوء'**
  String get notificationPrefsClear;

  /// No description provided for @notificationPrefsInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اختر وقتين مختلفين أو أوقف ساعات الهدوء.'**
  String get notificationPrefsInvalid;

  /// No description provided for @notificationPrefsConflict.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تأكيد الحفظ. حدّث الصفحة للتحقق من أي تغييرات من الهاتف الآخر.'**
  String get notificationPrefsConflict;

  /// No description provided for @notificationPrefsGroup.
  ///
  /// In ar, this message translates to:
  /// **'تجميع تحديثات السوق'**
  String get notificationPrefsGroup;

  /// No description provided for @notificationPrefsGroupScope.
  ///
  /// In ar, this message translates to:
  /// **'اجمع إضافات وتعديلات السوق العادية في فترات من خمس دقائق. الطلبات العاجلة مش بتتجمع، وكل تحديث بيفضل في سجل الإشعارات.'**
  String get notificationPrefsGroupScope;

  /// No description provided for @notificationEventIdea.
  ///
  /// In ar, this message translates to:
  /// **'فكرة أكلة جديدة'**
  String get notificationEventIdea;

  /// No description provided for @notificationEventVote.
  ///
  /// In ar, this message translates to:
  /// **'تصويت على وجبة'**
  String get notificationEventVote;

  /// No description provided for @notificationEventReceipt.
  ///
  /// In ar, this message translates to:
  /// **'إيصال جديد'**
  String get notificationEventReceipt;

  /// No description provided for @notificationEventExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف جديد'**
  String get notificationEventExpense;

  /// No description provided for @notificationEventTask.
  ///
  /// In ar, this message translates to:
  /// **'تم تعيين مهمة لك'**
  String get notificationEventTask;

  /// No description provided for @notificationEventTrip.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت جولة السوق'**
  String get notificationEventTrip;

  /// No description provided for @notificationShoppingUrgent.
  ///
  /// In ar, this message translates to:
  /// **'طلب سوق عاجل'**
  String get notificationShoppingUrgent;

  /// No description provided for @notificationShoppingEdit.
  ///
  /// In ar, this message translates to:
  /// **'اتعدل طلب في السوق'**
  String get notificationShoppingEdit;

  /// No description provided for @notificationEventMealUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'وجبة مخططة لبكرة'**
  String get notificationEventMealUpcoming;

  /// No description provided for @notificationEventTaskDue.
  ///
  /// In ar, this message translates to:
  /// **'موعد مهمة قرب'**
  String get notificationEventTaskDue;

  /// No description provided for @notificationEventTaskOverdue.
  ///
  /// In ar, this message translates to:
  /// **'مهمة فات موعدها'**
  String get notificationEventTaskOverdue;

  /// No description provided for @notificationEventStockLow.
  ///
  /// In ar, this message translates to:
  /// **'مخزون البيت قرب يخلص'**
  String get notificationEventStockLow;

  /// No description provided for @notificationEventStockExpiring.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بصلاحية منتجات المخزون'**
  String get notificationEventStockExpiring;

  /// No description provided for @notificationEventOfferExpiring.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بانتهاء عروض محفوظة'**
  String get notificationEventOfferExpiring;

  /// No description provided for @notificationEventMonthReport.
  ///
  /// In ar, this message translates to:
  /// **'التقرير الشهري متاح'**
  String get notificationEventMonthReport;

  /// No description provided for @notificationEventInvitation.
  ///
  /// In ar, this message translates to:
  /// **'تم قبول دعوة البيت'**
  String get notificationEventInvitation;

  /// No description provided for @homeAttention.
  ///
  /// In ar, this message translates to:
  /// **'محتاج انتباه'**
  String get homeAttention;

  /// No description provided for @homeAllGood.
  ///
  /// In ar, this message translates to:
  /// **'كل حاجة تمام النهارده'**
  String get homeAllGood;

  /// No description provided for @homeTasksOverdue.
  ///
  /// In ar, this message translates to:
  /// **'{count} مهام متأخرة'**
  String homeTasksOverdue(String count);

  /// No description provided for @homeTasksToday.
  ///
  /// In ar, this message translates to:
  /// **'{count} مهام النهارده'**
  String homeTasksToday(String count);

  /// No description provided for @homeStockOut.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف خلصت من المخزون'**
  String homeStockOut(String count);

  /// No description provided for @homeStockLow.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف قرب تخلص'**
  String homeStockLow(String count);

  /// No description provided for @homeStockExpiring.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف صلاحيتها قربت تنتهي'**
  String homeStockExpiring(String count);

  /// No description provided for @homeStockExpired.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف منتهية الصلاحية'**
  String homeStockExpired(String count);

  /// No description provided for @homeShoppingPending.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف مستنية في قوائم التسوق'**
  String homeShoppingPending(String count);

  /// No description provided for @homeShoppingUrgent.
  ///
  /// In ar, this message translates to:
  /// **'{count} منهم عاجل'**
  String homeShoppingUrgent(String count);

  /// No description provided for @homeMealsTitle.
  ///
  /// In ar, this message translates to:
  /// **'وجبات النهارده'**
  String get homeMealsTitle;

  /// No description provided for @homeNoMeals.
  ///
  /// In ar, this message translates to:
  /// **'مفيش وجبة متخططة النهارده'**
  String get homeNoMeals;

  /// No description provided for @homePlanMeal.
  ///
  /// In ar, this message translates to:
  /// **'خطط وجبة'**
  String get homePlanMeal;

  /// No description provided for @homeMealCooked.
  ///
  /// In ar, this message translates to:
  /// **'اتطبخت'**
  String get homeMealCooked;

  /// No description provided for @homeBudgetTitle.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية الشهر'**
  String get homeBudgetTitle;

  /// No description provided for @homeBudgetSpent.
  ///
  /// In ar, this message translates to:
  /// **'صرفتوا {amount}'**
  String homeBudgetSpent(String amount);

  /// No description provided for @homeBudgetOfLimit.
  ///
  /// In ar, this message translates to:
  /// **'من حد {limit}'**
  String homeBudgetOfLimit(String limit);

  /// No description provided for @homeBudgetNoSpend.
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش مصروفات الشهر ده'**
  String get homeBudgetNoSpend;

  /// No description provided for @homeBudgetOver.
  ///
  /// In ar, this message translates to:
  /// **'عدّيتوا الحد بـ {amount}'**
  String homeBudgetOver(String amount);

  /// No description provided for @homeManageHousehold.
  ///
  /// In ar, this message translates to:
  /// **'إدارة البيت'**
  String get homeManageHousehold;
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
