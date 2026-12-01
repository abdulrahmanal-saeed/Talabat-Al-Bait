// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Talabat Al Beit';

  @override
  String get tabHome => 'Home';

  @override
  String get tabMarket => 'Market';

  @override
  String get tabFood => 'Food';

  @override
  String get tabBudget => 'Budget';

  @override
  String get tabOurHome => 'Our Home';

  @override
  String get quickAdd => 'Quick add';

  @override
  String get quickAddShoppingItem => 'Shopping item';

  @override
  String get quickAddFoodIdea => 'Food idea';

  @override
  String get quickAddTask => 'Household task';

  @override
  String get quickAddReceipt => 'Receipt';

  @override
  String get quickAddExpense => 'Expense';

  @override
  String get quickAddInventory => 'Inventory item';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String comingSoonBody(String phase) {
    return 'This feature is not available yet. It arrives in $phase.';
  }

  @override
  String get phase3 => 'Phase 3';

  @override
  String get phase4 => 'Phase 4';

  @override
  String get phase5 => 'Phase 5';

  @override
  String get phase7 => 'Phase 7';

  @override
  String get phase2 => 'Phase 2';

  @override
  String get homeEmptyTitle => 'Household dashboard';

  @override
  String get homeEmptyBody =>
      'Your real household data will appear here after you create a household and sign in (Phase 2).';

  @override
  String get marketTitle => 'Shopping';

  @override
  String get foodTitle => 'What to eat?';

  @override
  String get budgetTitle => 'Budget';

  @override
  String get ourHomeTitle => 'Our Home';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get digits => 'Number digits';

  @override
  String get digitsWestern => 'Western digits (1 2 3)';

  @override
  String get digitsArabicIndic => 'Arabic-Indic digits (١ ٢ ٣)';

  @override
  String get syncStatus => 'Sync status';

  @override
  String syncPendingCount(int count) {
    return '$count pending operations';
  }

  @override
  String get syncAllSynced => 'Everything is synced';

  @override
  String get syncNotConnected => 'Not connected to the server (no account yet)';

  @override
  String get version => 'Version';

  @override
  String get defaultCurrency => 'Default currency';

  @override
  String get defaultCurrencyValue => 'UAE dirham (AED)';

  @override
  String get timezone => 'Timezone';

  @override
  String get timezoneValue => 'Asia/Dubai';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';
}
