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
  String get phase3 => 'Phase 3';

  @override
  String get phase4 => 'Phase 4';

  @override
  String get phase5 => 'Phase 5';

  @override
  String get phase7 => 'Phase 7';

  @override
  String get phase2 => 'Phase 2';

  @override
  String get homeEmptyTitle => 'Household dashboard';

  @override
  String get homeEmptyBody =>
      'Your real household data will appear here after you create a household and sign in (Phase 2).';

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

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authDisplayName => 'Your name';

  @override
  String get authSignInCta => 'Sign in';

  @override
  String get authSignUpCta => 'Create account';

  @override
  String get authSwitchToSignUp => 'First time here? Create an account';

  @override
  String get authSwitchToSignIn => 'Already have an account? Sign in';

  @override
  String get authCheckEmail =>
      'We sent a confirmation link to your email. Open it, then sign in.';

  @override
  String get homeSignInTitle => 'Sign in';

  @override
  String get homeSignInBody =>
      'Sign in to create your household or join your family\'s.';

  @override
  String get homeSignInCta => 'Sign in';

  @override
  String get householdCreateTitle => 'Create a household';

  @override
  String get householdNameLabel => 'Household name';

  @override
  String get householdCreateCta => 'Create';

  @override
  String get householdJoinTitle => 'Join a household';

  @override
  String get householdInviteCodeLabel => 'Invitation code';

  @override
  String get householdJoinCta => 'Join';

  @override
  String get householdManageCta => 'Manage household';

  @override
  String get householdMembersTitle => 'Household members';

  @override
  String get householdInvitationsTitle => 'Invitations';

  @override
  String get inviteCreateCta => 'New invitation';

  @override
  String inviteCodeReady(String code) {
    return 'Invitation code: $code\n\nThe code is shown only once. Send it to whoever is joining.';
  }

  @override
  String get inviteShareCta => 'Share';

  @override
  String inviteShareText(String code) {
    return 'Join our household on Talabat Al Beit! Invitation code: $code';
  }

  @override
  String get inviteRevokeCta => 'Revoke';

  @override
  String inviteValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get inviteNoneActive => 'No active invitations';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleMember => 'Member';

  @override
  String get memberMakeAdminCta => 'Make admin';

  @override
  String get memberMakeMemberCta => 'Remove admin';

  @override
  String get memberRemoveCta => 'Remove from household';

  @override
  String get accountSection => 'Account';

  @override
  String get signOutCta => 'Sign out';

  @override
  String get dialogClose => 'Done';

  @override
  String get errorNetwork => 'No internet connection';

  @override
  String get errorInvalidCredentials => 'Wrong email or password';

  @override
  String get errorEmailInUse => 'This email is already registered';

  @override
  String get errorInvalidCode => 'Wrong or expired code';

  @override
  String get errorRateLimited => 'Too many attempts. Wait a bit and try again';

  @override
  String get errorAlreadyInHousehold => 'You are already in a household';

  @override
  String get errorForbidden => 'Not allowed';

  @override
  String get errorOwnerMustRemoveMembers =>
      'The owner must remove the members first';

  @override
  String get startupConnecting => 'Connecting to the server…';

  @override
  String get startupErrorTitle => 'Couldn\'t reach the server';

  @override
  String get startupRetry => 'Retry';

  @override
  String get startupContinueOffline => 'Continue offline';

  @override
  String get offlineBanner => 'Offline mode: your data stays on this device';

  @override
  String get marketQuickAddHint => 'Type an item name...';

  @override
  String get marketEmptyTitle => 'The list is empty';

  @override
  String get marketEmptyBody =>
      'Type the first item in the add field above and it is saved instantly.';

  @override
  String marketPurchasedSection(int count) {
    return 'Purchased ($count)';
  }

  @override
  String get marketUndo => 'Undo';

  @override
  String marketItemDeleted(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get marketUrgent => 'Urgent';

  @override
  String get marketNewList => 'New list';

  @override
  String get marketListActions => 'List actions';

  @override
  String get marketCopyList => 'Copy as text';

  @override
  String get marketShareList => 'Share list';

  @override
  String get marketReuseList => 'Reuse';

  @override
  String get marketArchiveList => 'Archive list';

  @override
  String get marketPreviousLists => 'Previous lists';

  @override
  String get marketListCopied => 'List copied';

  @override
  String get marketListNameHint => 'List name';

  @override
  String get marketCreate => 'Create';

  @override
  String get marketCancel => 'Cancel';

  @override
  String get marketNoListsBody =>
      'No lists yet. Create the first one and start adding items.';

  @override
  String get marketAddFailed =>
      'The item was not saved. We will retry when the connection is back.';

  @override
  String get marketItemEditTitle => 'Edit item';

  @override
  String get marketQuantity => 'Quantity';

  @override
  String get marketUnit => 'Unit';

  @override
  String get marketNotes => 'Notes';

  @override
  String get marketEstimatedPrice => 'Estimated price';

  @override
  String get marketSave => 'Save';

  @override
  String get marketMarkBought => 'Mark as purchased';

  @override
  String get marketRestore => 'Restore to list';

  @override
  String get marketCategoryOther => 'Other';

  @override
  String get recurringTitle => 'Recurring items';

  @override
  String get recurringEmpty =>
      'No recurring items yet. Add the first one from the button below.';

  @override
  String get recurringAdd => 'New recurring item';

  @override
  String get recurringNameHint => 'Product name';

  @override
  String get recurringFrequency => 'Frequency';

  @override
  String get freqDaily => 'Every day';

  @override
  String get freqInterval => 'Every number of days';

  @override
  String get freqWeekly => 'Every week';

  @override
  String get freqWeekdays => 'Specific weekdays';

  @override
  String get freqMonthly => 'Every month';

  @override
  String get freqSpecificDates => 'Specific dates';

  @override
  String get recurringIntervalDays => 'Every how many days?';

  @override
  String get recurringAutoAdd => 'Adds to the list automatically';

  @override
  String get recurringAutoAddOff => 'When off: you get a reminder to confirm';

  @override
  String recurringNext(String date) {
    return 'Next: $date';
  }

  @override
  String get recurringPaused => 'Paused';

  @override
  String get recurringPause => 'Pause';

  @override
  String get recurringResume => 'Resume';

  @override
  String get recurringSkip => 'Skip next';

  @override
  String get recurringCancelRule => 'Cancel recurrence';

  @override
  String get recurringEditTitle => 'Edit recurring item';

  @override
  String get recurringSpecificDatesHint => 'Dates like: 2026-12-05, 2026-12-20';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get shoppingModeTitle => 'Shopping Mode';

  @override
  String get shoppingModeStart => 'Start a shopping trip';

  @override
  String get shoppingModeStoreHint => 'Supermarket name (optional)';

  @override
  String get shoppingModeBudgetHint => 'Trip budget (optional)';

  @override
  String get shoppingModeStartCta => 'Start';

  @override
  String shoppingModeProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String shoppingModeEstimated(String amount) {
    return 'Estimated: $amount';
  }

  @override
  String shoppingModeActual(String amount) {
    return 'Actual: $amount';
  }

  @override
  String shoppingModeRemaining(String amount) {
    return 'Remaining: $amount';
  }

  @override
  String get shoppingModeOverBudget => 'Over budget!';

  @override
  String get shoppingModePause => 'Pause';

  @override
  String get shoppingModeResume => 'Resume';

  @override
  String get shoppingModeFinish => 'Finish trip';

  @override
  String get shoppingModeActualPriceTitle => 'Actual price';

  @override
  String shoppingModeRemaining2(int count) {
    return 'Remaining ($count)';
  }

  @override
  String shoppingModeDoneSection(int count) {
    return 'In the cart ($count)';
  }

  @override
  String get shoppingModeNoSession =>
      'Start a shopping trip for a focused run: a simple screen, big checkboxes and a live total.';

  @override
  String get shoppingModeFinalizeFailed =>
      'No connection. We will finish the trip as soon as it is back.';

  @override
  String marketListReused(String name) {
    return 'New list created from \"$name\"';
  }
}
