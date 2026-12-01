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
  /// **'المرحلة 3'**
  String get phase3;

  /// No description provided for @phase4.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 4'**
  String get phase4;

  /// No description provided for @phase5.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 5'**
  String get phase5;

  /// No description provided for @phase7.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 7'**
  String get phase7;

  /// No description provided for @phase2.
  ///
  /// In ar, this message translates to:
  /// **'المرحلة 2'**
  String get phase2;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'لوحة البيت'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'هتظهر هنا بيانات بيتكم الحقيقية بعد إنشاء البيت وتسجيل الدخول (المرحلة 2).'**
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
