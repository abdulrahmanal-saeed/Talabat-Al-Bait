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
  String get phase3 => 'المرحلة 3';

  @override
  String get phase4 => 'المرحلة 4';

  @override
  String get phase5 => 'المرحلة 5';

  @override
  String get phase7 => 'المرحلة 7';

  @override
  String get phase2 => 'المرحلة 2';

  @override
  String get homeEmptyTitle => 'لوحة البيت';

  @override
  String get homeEmptyBody =>
      'هتظهر هنا بيانات بيتكم الحقيقية بعد إنشاء البيت وتسجيل الدخول (المرحلة 2).';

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
}
