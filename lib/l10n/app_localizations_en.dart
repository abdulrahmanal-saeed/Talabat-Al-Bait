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
  String get budgetAddExpense => 'Add expense';

  @override
  String get budgetMonthlySpend => 'Confirmed spending';

  @override
  String get budgetLimit => 'Monthly limit';

  @override
  String get budgetSetLimit => 'Set budget';

  @override
  String get budgetTotalCategory => 'Household budget';

  @override
  String get budgetRemaining => 'Remaining';

  @override
  String get budgetOver => 'Over budget';

  @override
  String get budgetNear => '80% of the budget used';

  @override
  String get budgetEmpty => 'No confirmed expenses this month.';

  @override
  String get budgetLabel => 'Description';

  @override
  String get budgetAmount => 'Amount';

  @override
  String get budgetCurrency => 'Currency code';

  @override
  String get budgetCategory => 'Category (optional)';

  @override
  String get budgetDate => 'Purchase date';

  @override
  String get budgetReceiptToggle => 'Record a receipt';

  @override
  String get budgetEditReceipt => 'Correct receipt details';

  @override
  String get budgetReceiptMetadataOnly =>
      'Change the store or the date printed on the receipt. The original, confirmed amount, and spending month stay the same.';

  @override
  String get budgetReceiptDate => 'Date on receipt';

  @override
  String get budgetReceiptReasonRequired =>
      'Enter a reason for the correction.';

  @override
  String get budgetReceiptHistory => 'Receipt correction history';

  @override
  String get budgetReceiptOriginal => 'Original receipt';

  @override
  String get budgetReviewIssue => 'Review rejected change';

  @override
  String get budgetReceiptStale =>
      'Someone changed this receipt first. Compare the latest receipt with your draft, then cancel this draft and enter the correction again if needed.';

  @override
  String get budgetConflictAmount =>
      'The paid total differs from what is already recorded. Review the existing expense before trying again; no records were combined.';

  @override
  String get budgetConflictLinks =>
      'The receipt or trip is already linked, or the references point to different expenses. Review the records before trying again; no records were combined.';

  @override
  String get budgetRejectedInvalid =>
      'The server did not accept this change. Review the draft before retrying or cancelling it.';

  @override
  String get budgetRequestedChange => 'Requested change';

  @override
  String get budgetExistingExpenses => 'Existing expenses';

  @override
  String get budgetReceipt => 'Receipt';

  @override
  String get budgetStore => 'Store (optional)';

  @override
  String get budgetLine => 'Add receipt item';

  @override
  String get budgetLineName => 'Item name';

  @override
  String get budgetRemoveLine => 'Remove receipt item';

  @override
  String get budgetLineAmount => 'Line total (optional)';

  @override
  String get budgetInvalid =>
      'Check the description, amount and three-letter currency code.';

  @override
  String get budgetInvalidAdjustment => 'Enter a valid amount and a reason.';

  @override
  String get budgetCancelRejected => 'Cancel rejected change';

  @override
  String get budgetCancelRejectedBody =>
      'The server did not save this change. Cancel it so later changes can sync? The original request stays on this phone and will not count toward your totals.';

  @override
  String get budgetBackendRequired =>
      'Budget needs a connected household. This build cannot save expenses.';

  @override
  String get budgetPending => 'Waiting for confirmation';

  @override
  String get budgetAttention => 'There are saved changes that need attention.';

  @override
  String get budgetAdjust => 'Record adjustment';

  @override
  String get budgetRefund => 'Full refund';

  @override
  String get budgetPartial => 'Partial refund';

  @override
  String get budgetReturn => 'Return';

  @override
  String get budgetCorrection => 'Correction (+/−)';

  @override
  String get budgetReason => 'Reason';

  @override
  String get budgetAdjustmentHistory => 'Adjustments';

  @override
  String get budgetPreviousMonth => 'Previous month';

  @override
  String get budgetNextMonth => 'Next month';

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
  String get foodIdeas => 'Ideas';

  @override
  String get foodRecipes => 'Recipes';

  @override
  String get foodPlanner => 'Week plan';

  @override
  String get foodNewIdea => 'Add an idea';

  @override
  String get foodNewRecipe => 'New recipe';

  @override
  String get foodEdit => 'Edit';

  @override
  String get foodName => 'Meal name';

  @override
  String get foodRecipeName => 'Recipe name';

  @override
  String get foodCategory => 'Category';

  @override
  String get foodOptional => 'More details';

  @override
  String get foodIngredients => 'Ingredients';

  @override
  String get foodIngredientName => 'Ingredient name';

  @override
  String get foodAddIngredient => 'Add ingredient';

  @override
  String get foodRemoveIngredient => 'Remove ingredient';

  @override
  String get foodUnit => 'Unit';

  @override
  String get foodUnitPiece => 'Piece';

  @override
  String get foodUnitGram => 'g';

  @override
  String get foodUnitKilo => 'kg';

  @override
  String get foodUnitMilliliter => 'ml';

  @override
  String get foodUnitLiter => 'L';

  @override
  String get foodSteps => 'Preparation steps';

  @override
  String get foodServings => 'Servings';

  @override
  String get foodPrepMinutes => 'Prep (min)';

  @override
  String get foodCookMinutes => 'Cook (min)';

  @override
  String get foodSearch => 'Search names and categories';

  @override
  String get foodFavorites => 'Favorites';

  @override
  String get foodAllCategories => 'All categories';

  @override
  String get foodRandom => 'Pick a meal';

  @override
  String get foodNoIdeas => 'Add an idea by typing its name.';

  @override
  String get foodNoMatches => 'No meals match these filters.';

  @override
  String get foodNoRecipes => 'Create a recipe or save one from the starters.';

  @override
  String get foodStarterRice => 'Lemon and herb rice';

  @override
  String get foodStarterRiceSteps =>
      'Rinse the rice. Warm the oil in a covered pan, stir in the rice and add the water. Simmer gently until tender. Rest for five minutes, then mix in the herbs and lemon juice.';

  @override
  String get foodStarterPasta => 'Tomato and chickpea pasta';

  @override
  String get foodStarterPastaSteps =>
      'Cook the pasta and save a little cooking water. Soften chopped tomatoes in oil. Add the chickpeas and pasta, loosen with the reserved water and warm through.';

  @override
  String get foodStarterYogurt => 'Cucumber and mint yogurt';

  @override
  String get foodStarterYogurtSteps =>
      'Dice the cucumber and pat it dry. Stir chopped mint and lemon juice into the yogurt, then fold in the cucumber. Chill before serving if you have time.';

  @override
  String get foodRice => 'Rice';

  @override
  String get foodOil => 'Olive oil';

  @override
  String get foodLemon => 'Lemon';

  @override
  String get foodParsley => 'Parsley';

  @override
  String get foodWater => 'Water';

  @override
  String get foodPasta => 'Pasta';

  @override
  String get foodTomato => 'Tomato';

  @override
  String get foodChickpeas => 'Cooked chickpeas';

  @override
  String get foodYogurt => 'Plain yogurt';

  @override
  String get foodCucumber => 'Cucumber';

  @override
  String get foodMint => 'Mint';

  @override
  String get foodVote => 'Vote';

  @override
  String foodVotes(int count) {
    return 'Votes: $count';
  }

  @override
  String get foodStarterRecipes => 'Starter recipes';

  @override
  String get foodSaveStarter => 'Save to recipes';

  @override
  String get foodPlannerEmpty => 'Choose a meal for any day.';

  @override
  String get foodNoMealsToPlan => 'Add an idea or recipe to start planning.';

  @override
  String get foodSchedule => 'Plan a meal';

  @override
  String get foodMeal => 'Meal';

  @override
  String get foodMealSlot => 'Meal slot';

  @override
  String get foodBreakfast => 'Breakfast';

  @override
  String get foodLunch => 'Lunch';

  @override
  String get foodDinner => 'Dinner';

  @override
  String get foodCustomSlot => 'Custom';

  @override
  String get foodSlotName => 'Slot name';

  @override
  String get foodPreviousWeek => 'Previous week';

  @override
  String get foodNextWeek => 'Next week';

  @override
  String get foodReuseWeek => 'Reuse last week';

  @override
  String get foodCooked => 'Cooked';

  @override
  String get foodMarkCooked => 'Mark cooked';

  @override
  String get foodRemoveMeal => 'Remove from plan';

  @override
  String get foodHistory => 'Meal history';

  @override
  String get foodHistoryEmpty => 'Cooked meals will appear here.';

  @override
  String get foodShoppingList => 'Make a shopping list';

  @override
  String get foodShoppingPreview => 'Ingredients for the week';

  @override
  String foodShoppingName(String date) {
    return 'Meals • $date';
  }

  @override
  String get foodShoppingSaved => 'The list is saved in Market.';

  @override
  String get foodShoppingNeedsIngredients =>
      'Add ingredients to a meal in this week first.';

  @override
  String get foodShoppingQuantityLimit =>
      'The total quantity for an ingredient is too large. Split the plan into smaller lists.';

  @override
  String get foodShoppingNeedsHousehold =>
      'Join a household to create a shared shopping list.';

  @override
  String get foodPending => 'Waiting to sync';

  @override
  String get foodDiscardRejected => 'Discard rejected change';

  @override
  String get foodDiscardRejectedBody =>
      'The server did not save this change. Discard it and any unsynced Food changes that depend on it? Other changes will continue syncing.';

  @override
  String get foodSyncFailed =>
      'Food changes are saved on this phone. Tap Retry to sync again.';

  @override
  String get foodBadIngredient =>
      'Enter a name and an amount from 0.01 to 9999.99.';

  @override
  String get foodBadNumbers =>
      'Use 1–100 servings and times between 0 and 1440 minutes.';

  @override
  String foodListRange(String first, String last) {
    return '$first – $last';
  }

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
  String get marketCopyList => 'Copy list';

  @override
  String get marketShareList => 'Share list';

  @override
  String get marketReuseList => 'Reuse list';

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
  String get shoppingCheckoutTitle => 'Finish shopping and record spending';

  @override
  String get shoppingCheckoutConfirmedTotal => 'Confirmed total paid';

  @override
  String get shoppingCheckoutNew => 'New purchase';

  @override
  String get shoppingCheckoutLinkReceipt => 'Use this existing receipt?';

  @override
  String get shoppingCheckoutDescription => 'Shopping trip';

  @override
  String get shoppingCheckoutPending =>
      'Checkout saved on this phone. Waiting for sync.';

  @override
  String get shoppingCheckoutNeedsAttention =>
      'Checkout needs attention. Open Budget to retry or cancel it.';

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
  String get inventory => 'Inventory';

  @override
  String get inventorySetup =>
      'Sign in and join a household to use shared inventory.';

  @override
  String get inventoryEmpty =>
      'No items yet. Add an item, then record its first batch.';

  @override
  String get inventoryAddItem => 'Add item';

  @override
  String get inventoryItemName => 'Item name';

  @override
  String get inventoryUnit => 'Unit';

  @override
  String get inventoryPieces => 'Pieces';

  @override
  String get inventoryKg => 'kg';

  @override
  String get inventoryL => 'L';

  @override
  String get inventoryAddBatch => 'Add batch';

  @override
  String get inventoryQuantity => 'Quantity';

  @override
  String get inventoryExpiry => 'Expiry date';

  @override
  String get inventoryNoExpiry => 'No expiry date';

  @override
  String get inventoryExpired => 'Past expiry date';

  @override
  String get inventoryToday => 'Expires today';

  @override
  String get inventorySoon => 'Expires within 7 days';

  @override
  String get inventoryHave => 'In stock';

  @override
  String get inventoryLow => 'Running low';

  @override
  String get inventoryOut => 'Out of stock';

  @override
  String get inventoryUse => 'Record use';

  @override
  String get inventoryCorrect => 'Correct batch';

  @override
  String get inventoryDiscard => 'Discard batch';

  @override
  String get inventoryDiscardPrompt =>
      'Confirm that you discarded the remaining stock in this batch.';

  @override
  String get inventoryPending => 'Saved on this device. Waiting to sync.';

  @override
  String get inventoryRejected =>
      'Change not saved. Check the current stock and try again.';

  @override
  String get inventoryStale =>
      'Someone already changed this batch. Check the current stock before trying again.';

  @override
  String get inventoryDuplicate =>
      'This item may already exist. Check the list before adding it again.';

  @override
  String get inventoryRemoveDraft => 'Remove rejected draft';

  @override
  String get inventoryRetry => 'Sync now';

  @override
  String get inventoryInvalid => 'Check the name or quantity and try again.';

  @override
  String get inventoryLastKnown =>
      'Showing the last synced stock. Changes appear after sync.';

  @override
  String get inventoryClearExpiry => 'Clear expiry date';

  @override
  String get inventoryDetails => 'Show quantities';

  @override
  String get inventorySummary => 'Hide quantities';

  @override
  String get inventoryNoBatches => 'No remaining batches.';

  @override
  String get inventoryStockNeeded =>
      'Available stock excludes batches past their expiry date.';

  @override
  String get inventoryUtcDates =>
      'Expiry dates are shown using UTC because the household time zone is unavailable.';

  @override
  String inventoryExpiryDateValue(String date) {
    return 'Expiry: $date';
  }

  @override
  String inventoryBatchQuantity(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String get inventoryFirstSync => 'Waiting for the first inventory sync.';

  @override
  String get priceHistory => 'Price history';

  @override
  String get priceHistoricalOnly =>
      'Recorded household purchases only. These are not live store prices.';

  @override
  String get pricePickProduct => 'Choose a product';

  @override
  String get priceNoProducts => 'Add a product in Market first.';

  @override
  String get priceNoHistory =>
      'No recorded purchases for this product, currency and unit.';

  @override
  String get priceMostRecent => 'Showing up to 50 most recent prices.';

  @override
  String get priceUnknownStore => 'Store not recorded';

  @override
  String priceNormalized(String amount, String currency, String unit) {
    return '$amount $currency per $unit';
  }

  @override
  String get priceLinkLine => 'Record in price history';

  @override
  String get pricePackageHint =>
      'Enter the size of one package. Use Pieces for a count, not the number of packs bought.';

  @override
  String get pricePackageSize => 'Size of one package';

  @override
  String get priceGrams => 'g';

  @override
  String get priceMilliliters => 'mL';

  @override
  String get priceDraftQueued =>
      'Price record saved on this device and queued for sync.';

  @override
  String get priceDraftConflict =>
      'This receipt line is already linked to a different product or package size.';

  @override
  String get priceRefresh => 'Refresh history';

  @override
  String priceLinePaid(String amount) {
    return 'Paid for this line: $amount';
  }

  @override
  String get priceOnePiece => 'piece';

  @override
  String get offersTitle => 'Saved offers';

  @override
  String get offersManualOnly =>
      'Offers saved by your household. Prices and availability are not verified.';

  @override
  String get offersAdd => 'Save an offer';

  @override
  String get offersQueued => 'Offer saved on this device and queued for sync.';

  @override
  String get offersNoList => 'Create a shopping list first.';

  @override
  String get offersChooseList => 'Choose a shopping list';

  @override
  String get offersListSaved => 'Item added to your shopping list.';

  @override
  String get offersCurrent => 'Saved and upcoming';

  @override
  String get offersArchive => 'Expired offers';

  @override
  String get offersRefresh => 'Refresh offers';

  @override
  String get offersNoArchive => 'No expired offers.';

  @override
  String get offersEmpty => 'No offers saved yet.';

  @override
  String get offersLatest => 'Showing the most recent 100 offers in this view.';

  @override
  String offersPriceLabel(String amount) {
    return 'Offer price: $amount';
  }

  @override
  String offersOriginalLabel(String amount) {
    return 'Original price: $amount';
  }

  @override
  String offersSavings(String amount) {
    return 'Potential savings: $amount';
  }

  @override
  String offersStartsLabel(String date) {
    return 'Starts: $date';
  }

  @override
  String offersEndsLabel(String date) {
    return 'Ends: $date';
  }

  @override
  String get offersNotStarted => 'Not started yet';

  @override
  String get offersExpired => 'Expired';

  @override
  String get offersUnverifiedSource =>
      'Source link added by a household member, not verified';

  @override
  String get offersToList => 'Add to shopping list';

  @override
  String get offersStore => 'Store';

  @override
  String get offersStarts => 'Start date (optional)';

  @override
  String get offersEnds => 'End date (optional)';

  @override
  String get offersSource => 'Source link (optional)';

  @override
  String get offersNotes => 'Notes (optional)';

  @override
  String get offersInvalid =>
      'Check the product, store, prices, dates and source link.';

  @override
  String get offersDraftRejected =>
      'An offer was not saved. Review or remove the rejected draft in Budget.';

  @override
  String get offersPending =>
      'An offer is waiting to sync. It is not in the shared list yet.';

  @override
  String get priceComparison => 'Historical comparison';

  @override
  String priceComparisonSample(String count) {
    return 'Based on the latest recorded receipt lines shown below ($count).';
  }

  @override
  String priceComparisonLatest(String rate) {
    return 'Most recent: $rate';
  }

  @override
  String priceComparisonLowest(String rate) {
    return 'Lowest: $rate';
  }

  @override
  String priceComparisonHighest(String rate) {
    return 'Highest: $rate';
  }

  @override
  String priceComparisonAverage(String rate) {
    return 'Average per recorded line: $rate';
  }

  @override
  String priceComparisonLowStore(String store) {
    return 'Store with the lowest recorded rate: $store';
  }

  @override
  String get priceTrendTitle => 'Recorded price trend';

  @override
  String get priceTrendBasis =>
      'Each dot is one recorded unit price on its purchase date. Exact prices are listed below.';

  @override
  String get priceTrendOneDay => 'These purchases are all from the same date.';

  @override
  String get offersCompare => 'Compare with purchase history';

  @override
  String get offersCompareHint =>
      'Choose the matching product and enter the total quantity covered by this offer price. This comparison does not change the saved offer.';

  @override
  String get offersCompareBasis =>
      'Same product, currency and unit. The offer is unverified; the purchase below is historical.';

  @override
  String offersLastRecorded(String rate) {
    return 'Most recent recorded purchase: $rate';
  }

  @override
  String get receiptStockAdd => 'Add to inventory';

  @override
  String get receiptStockConfirm =>
      'Choose an inventory item and enter the actual quantity in its unit. The receipt and spending will not change. Each line can be imported once.';

  @override
  String get receiptStockNoItems =>
      'Create the matching item in Inventory first.';

  @override
  String get receiptStockChoose => 'Choose an inventory item';

  @override
  String get receiptStockDuplicate =>
      'This receipt line is already in inventory. No stock was added.';

  @override
  String get receiptStockQueued =>
      'Addition saved on this device and queued for inventory sync.';

  @override
  String receiptStockReference(String quantity) {
    return 'Quantity shown on receipt: $quantity';
  }

  @override
  String get inventoryEditItem => 'Edit item';

  @override
  String get inventoryMovements => 'Movement history';

  @override
  String get inventoryNoMovements => 'No movements yet.';

  @override
  String get inventoryMovementsOffline =>
      'Could not load the movement history.';

  @override
  String inventoryLowStockThreshold(String unit) {
    return 'Low-stock level ($unit), optional';
  }

  @override
  String get inventoryRecentMovements => 'Latest 50 movements';

  @override
  String inventoryExpiryChanged(String before, String after) {
    return 'Expiry: $before → $after';
  }

  @override
  String get inventoryStorageLocation => 'Storage location';

  @override
  String get inventoryFridge => 'Refrigerator';

  @override
  String get inventoryFreezer => 'Freezer';

  @override
  String get inventoryKitchen => 'Kitchen';

  @override
  String get inventoryPantry => 'Pantry';

  @override
  String get inventoryBathroom => 'Bathroom';

  @override
  String get inventoryCleaning => 'Cleaning supplies';

  @override
  String get inventoryCustomLocation => 'Custom location';

  @override
  String get inventoryCustomLocationName => 'Location name';

  @override
  String get inventoryCustomLocationRequired => 'Enter a location name.';

  @override
  String get inventoryNoLocation => 'No location';

  @override
  String get inventoryStockNote => 'Stock notes';

  @override
  String get priceSaveWithReceipt => 'Record price when receipt is saved';

  @override
  String get priceSavedWithReceipt => 'Recorded in price history';

  @override
  String get priceRemoveFromReceipt => 'Remove price match';

  @override
  String get pricePaidLineRequired => 'Paid line total (required)';

  @override
  String get inventoryRestockShopping => 'Add to shopping list';

  @override
  String get inventoryShoppingListsUnavailable =>
      'Could not load the shopping lists. Try again.';

  @override
  String inventoryRestockHint(String item) {
    return 'Add $item as a new shopping item. You can set the amount to buy in the list.';
  }

  @override
  String get tasksHome => 'Household tasks';

  @override
  String get tasksAdd => 'Add task';

  @override
  String get tasksTitle => 'Task title';

  @override
  String get tasksTitleRequired => 'Enter a title (up to 120 characters).';

  @override
  String get tasksSetup => 'Sign in and join a household to use shared tasks.';

  @override
  String get tasksSyncNote =>
      'Showing the last synced tasks. Changes appear after sync.';

  @override
  String get tasksSync => 'Sync tasks';

  @override
  String get tasksChange => 'Task change';

  @override
  String get tasksPending => 'Waiting to sync';

  @override
  String get tasksStale => 'This task changed. Check its latest status.';

  @override
  String get tasksRejected => 'Could not save this change.';

  @override
  String get tasksEmpty => 'No tasks yet.';

  @override
  String get tasksFirstSync => 'Waiting for the first sync.';

  @override
  String get tasksCompleted => 'Completed';

  @override
  String get tasksOpen => 'Open';

  @override
  String get tasksEdit => 'Edit task';

  @override
  String get tasksDescription => 'Description (optional)';

  @override
  String get tasksNotes => 'Notes (optional)';

  @override
  String get tasksCategory => 'Category (optional)';

  @override
  String get tasksPriority => 'Priority';

  @override
  String get tasksNoPriority => 'No priority set';

  @override
  String get tasksNormalPriority => 'Normal';

  @override
  String get tasksHighPriority => 'High priority';

  @override
  String get tasksAssignees => 'Assigned members (optional)';

  @override
  String get tasksMembersUnavailable => 'Could not load the member list.';

  @override
  String get tasksRemoveUnavailable => 'Remove former members from this task';

  @override
  String tasksAssignedCount(int count) {
    return '$count assigned';
  }

  @override
  String get tasksDueHeading => 'Schedule (optional)';

  @override
  String tasksDueHouseholdTime(String zone) {
    return 'Times use the household timezone: $zone';
  }

  @override
  String get tasksDueDate => 'Due date';

  @override
  String get tasksDueTime => 'Due time (optional)';

  @override
  String get tasksClearDueDate => 'Remove due date and time';

  @override
  String get tasksClearDueTime => 'Remove due time';

  @override
  String get tasksScheduled => 'Scheduled open tasks';

  @override
  String get tasksNoScheduled => 'No open tasks with a due date.';

  @override
  String get tasksMoreActions => 'Task actions';

  @override
  String get tasksHistory => 'Completion history';

  @override
  String get tasksHistoryEmpty => 'No completion or reopening recorded.';

  @override
  String get tasksHistoryUnavailable => 'Could not load completion history.';

  @override
  String get tasksHistoryLimit =>
      'Latest 50 changes · times shown on this device';

  @override
  String get tasksReopened => 'Reopened';

  @override
  String get tasksMemberUnavailable => 'Member name unavailable';

  @override
  String get tasksRepeat => 'Repeat (optional)';

  @override
  String get tasksRepeatDaily => 'Daily';

  @override
  String get tasksRepeatWeekly => 'Weekly';

  @override
  String get tasksRepeatMonthly => 'Monthly';

  @override
  String get tasksRepeatCustom => 'Custom interval';

  @override
  String get tasksRepeatNone => 'Does not repeat';

  @override
  String get tasksRepeatDays => 'Days between occurrences';

  @override
  String get tasksRepeatDaysError => 'Enter a whole number from 1 to 365.';

  @override
  String get tasksRepeatHint =>
      'Completing this task creates the next occurrence from its due date.';

  @override
  String tasksRepeatEveryDays(int count) {
    return 'Every $count days';
  }

  @override
  String get monthReportTitle => 'Monthly finance report';

  @override
  String get monthReportUnavailable => 'This household report is unavailable.';

  @override
  String get reportRangeTitle => 'Spending by date range';

  @override
  String get reportRangeTotal => 'Confirmed spending in this range';

  @override
  String get reportRangePick => 'Choose dates';

  @override
  String get reportRangeScope =>
      'Confirmed net expenses in the selected currency, by original purchase date. Sync may be incomplete. This does not change monthly budgets or exports.';

  @override
  String reportRangeDates(String start, String end) {
    return '$start through $end, inclusive';
  }

  @override
  String get reportRangeNoData =>
      'No confirmed expenses in this range on this device.';

  @override
  String get reportRangeChart => 'Recorded spending by day';

  @override
  String get reportRangeChartScope =>
      'Only days with records appear. Bars share a zero point and scale. Scroll the chart to see more days, or tap a day to highlight its amount.';

  @override
  String reportRangeSelected(String day, String amount) {
    return 'Selected: $day, $amount';
  }

  @override
  String get monthReportCache =>
      'Uses confirmed records synced to this device. The month may be incomplete. Drafts are excluded.';

  @override
  String get reportDailySpendTitle => 'Average daily recorded spending';

  @override
  String reportDailySpendValue(String amount, String days) {
    return '$amount per day across $days calendar days';
  }

  @override
  String get monthReportEmpty =>
      'No confirmed expenses for this month on this device.';

  @override
  String get monthReportPrevious => 'Previous month spending';

  @override
  String get monthReportChange => 'Change from previous month';

  @override
  String get monthReportCategories => 'Spending by category';

  @override
  String get monthReportUncategorized => 'Uncategorized';

  @override
  String get monthReportLimitUse => 'Budget used (rounded)';

  @override
  String monthReportPercent(String number) {
    return '$number%';
  }

  @override
  String get monthReportStores => 'Spending by receipt store';

  @override
  String get monthReportUnknownStore => 'No receipt store on record';

  @override
  String get annualComparisonTitle => 'Same months last year';

  @override
  String get annualComparisonScope =>
      'January through the selected month in each year. Figures use the records on this device; the selected month may still be in progress.';

  @override
  String get annualComparisonNoData => 'No records';

  @override
  String annualComparisonYearAmount(String year, String amount) {
    return '$year: $amount';
  }

  @override
  String get reportCsvShare => 'Share CSV';

  @override
  String get reportCsvShareWarning =>
      'This file contains private household spending totals, budget, categories and receipt store names. Choose an app and recipient yourself. Only choose an app you trust with this file.';

  @override
  String get reportCsvChooseApp => 'Choose app';

  @override
  String get reportXlsxShare => 'Share Excel';

  @override
  String get reportPdfShare => 'Share PDF';

  @override
  String get receiptReportTitle => 'Recorded receipts';

  @override
  String get receiptReportScope =>
      'Counts synced receipts by recorded date and currency. Matching names count once across the month. Neither receipt lines nor names are quantities or verified product identities.';

  @override
  String get receiptReportEmpty =>
      'No synced receipts for this month and currency.';

  @override
  String get receiptReportCount => 'Receipts';

  @override
  String get receiptReportLineCount => 'Recorded receipt lines';

  @override
  String get receiptReportDistinctNames => 'Distinct product names on receipts';

  @override
  String get pantrySuggestionTitle => 'Recipes that match your stock';

  @override
  String get pantrySuggestionScope =>
      'Checks exact ingredient names, compatible units and quantities in synced stock. Excludes batches past their recorded expiry date. Check what you have before cooking.';

  @override
  String get pantrySuggestionEmpty => 'No matching saved recipes in this view.';

  @override
  String get pantrySuggestionUnavailable =>
      'Stock or household date is unavailable.';

  @override
  String get mealFavoritesReportTitle => 'My favorites in this month’s plan';

  @override
  String get mealFavoritesReportScope =>
      'Up to ten meals from this plan that you currently marked as favorites. This does not show other members’ preferences.';

  @override
  String get mealFavoritesReportEmpty =>
      'No synced favorites among the planned meals.';

  @override
  String get mealFavoritesReportUnavailable =>
      'Some favorite meal details are unavailable on this device.';

  @override
  String get mealEstimateTitle => 'Estimate missing ingredients';

  @override
  String get mealEstimateScope =>
      'Uses the synced recipe and stock. Pick an exact product for each ingredient that is missing. The estimate prorates its last confirmed paid price, not the current price of whole packages.';

  @override
  String mealEstimateNeeded(String amount) {
    return 'Needed: $amount';
  }

  @override
  String mealEstimateMissing(String amount) {
    return 'Missing: $amount';
  }

  @override
  String get mealEstimateStockUnknown =>
      'The usable stock quantity cannot be confirmed.';

  @override
  String get mealEstimatePickProduct => 'Choose the matching product';

  @override
  String mealEstimateSource(String amount, String date) {
    return 'Estimated $amount, based on a receipt dated $date.';
  }

  @override
  String get mealEstimateNoPrice => 'No matching confirmed price selected.';

  @override
  String mealEstimateTotal(String amount) {
    return 'Estimated cost of missing quantities: $amount';
  }

  @override
  String get mealEstimateNoTotal =>
      'No total until all missing ingredients can be priced.';

  @override
  String get mealEstimateUnavailable =>
      'A synced recipe and reliable stock data are needed.';

  @override
  String get mealReportTitle => 'Recorded meals';

  @override
  String get mealReportUnavailable => 'Meal records are unavailable.';

  @override
  String get mealReportScope =>
      'Uses synced entries by their planned day. The cooked count includes those marked cooked, even if cooked on a different day. Currency does not affect these counts.';

  @override
  String get mealReportEmpty =>
      'No synced planned meals for this month on this device.';

  @override
  String get mealReportPlanned => 'Planned meals';

  @override
  String get mealReportCooked => 'Marked cooked';

  @override
  String get taskReportTitle => 'Tasks due this month';

  @override
  String get taskReportUnavailable => 'Synced task records are unavailable.';

  @override
  String get taskReportScope =>
      'Shows the latest synced status of tasks due in the selected month. The repeating count can include open or completed tasks. Unscheduled tasks and pending changes are excluded.';

  @override
  String get taskReportEmpty =>
      'No synced tasks with a due date in this month.';

  @override
  String get taskReportRepeating => 'Repeating';

  @override
  String get monthPriceChangesTitle => 'Largest recorded price changes';

  @override
  String get monthPriceChangesScope =>
      'Up to five changes of at least 10% from the previous month. Compares average paid price per package from confirmed receipts for the same product, store and package size. This does not measure discounts or savings.';

  @override
  String get monthPriceChangesUnavailable =>
      'Price comparisons are unavailable.';

  @override
  String get monthPriceChangesNoComparable =>
      'No matching confirmed prices across both months.';

  @override
  String get monthPriceChangesNone =>
      'No matching recorded prices changed by at least 10%.';

  @override
  String monthPriceChangesPack(String store, String size, String unit) {
    return '$store · $size $unit per package';
  }

  @override
  String monthPriceChangesRates(String before, String after) {
    return 'Previous: $before. Selected: $after.';
  }

  @override
  String monthPriceChangesUp(String rate) {
    return 'Up $rate';
  }

  @override
  String monthPriceChangesDown(String rate) {
    return 'Down $rate';
  }

  @override
  String monthPriceChangesSample(String before, String after) {
    return 'Receipt lines: $before previous, $after selected.';
  }

  @override
  String get tripReportTitle => 'Shopping trips';

  @override
  String get tripReportAverage => 'Average recorded trip cost';

  @override
  String tripReportAverageBasis(
    String amount,
    String priced,
    String completed,
  ) {
    return '$amount, based on $priced of $completed completed trips';
  }

  @override
  String tripReportNoCost(String currency) {
    return 'No confirmed trip costs in $currency.';
  }

  @override
  String get tripReportStores => 'Most visited stores';

  @override
  String get tripReportStoreScope =>
      'Up to five store names recorded on completed trips. Different spellings are counted separately.';

  @override
  String get tripReportUnnamed => 'Trips without a recorded store';

  @override
  String get tripReportScope =>
      'Online count of confirmed sessions closed during the selected household month, regardless of currency. This does not include shopping outside the app.';

  @override
  String get tripReportUnavailable =>
      'Trip count unavailable. Connect and try again.';

  @override
  String get tripReportCompleted => 'Completed in the app';

  @override
  String get inventoryReportActivity => 'Inventory activity this month';

  @override
  String get inventoryReportActivityScope =>
      'Online counts of confirmed batch movements in the household month. A discard after the recorded expiry date does not establish why it was discarded.';

  @override
  String get inventoryReportActivityAdded => 'Batch additions';

  @override
  String get inventoryReportActivityUsed => 'Batch uses';

  @override
  String get inventoryReportActivityCorrected => 'Batch corrections';

  @override
  String get inventoryReportActivityDiscarded => 'Batch discards';

  @override
  String get inventoryReportActivityProducts => 'Distinct products discarded';

  @override
  String get inventoryReportActivityPast =>
      'Discards after the recorded expiry date';

  @override
  String get inventoryReportActivityUnavailable =>
      'Inventory activity is unavailable.';

  @override
  String get stockReportTitle => 'Current stock expiry';

  @override
  String get stockReportUnavailable => 'Synced inventory is unavailable.';

  @override
  String get stockReportScope =>
      'Counts batches with stock on this device as of today in the household timezone, regardless of the selected report month. These are recorded dates, not food safety or waste estimates.';

  @override
  String get stockReportSoon => 'Expiry today or within 7 days';

  @override
  String get stockReportPast => 'Past recorded expiry';

  @override
  String get stockReportUnknown => 'No expiry date recorded';

  @override
  String get taskBackupTitle => 'Task backup and restore';

  @override
  String get taskBackupScopeLabel =>
      'For the owner of this household. Backs up confirmed tasks only, not finances, inventory, or task history. Restore can add missing tasks to this same household without replacing existing tasks. Internet required.';

  @override
  String get taskBackupExport => 'Export task backup';

  @override
  String get taskBackupPrivacy =>
      'This file includes private task titles, notes and member IDs. It is not encrypted. Only save it somewhere you trust. It can be restored only to this household on this service.';

  @override
  String get taskBackupPick => 'Choose backup to preview';

  @override
  String get taskBackupPreview => 'Task restore preview';

  @override
  String get taskBackupPreviewScope =>
      'Nothing has been changed. Review the counts before restoring.';

  @override
  String taskBackupPreviewMissing(int count) {
    return 'Missing tasks: $count';
  }

  @override
  String taskBackupPreviewUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String taskBackupPreviewConflicts(int count) {
    return 'Changed since backup: $count';
  }

  @override
  String taskBackupPreviewUnavailable(int count) {
    return 'Missing required links: $count';
  }

  @override
  String get taskBackupBlocked =>
      'No tasks will be restored from this file while it has conflicts or missing links.';

  @override
  String get taskBackupRestoreConfirm => 'Restore missing tasks';

  @override
  String get taskBackupInvalid =>
      'The task backup cannot be used. Check its format and household.';

  @override
  String get taskBackupStale =>
      'Tasks changed since the preview. Open the file again and review the updated counts.';

  @override
  String get taskBackupUnavailable =>
      'Task backup is unavailable. Check your connection and household access.';

  @override
  String taskBackupRestored(int count) {
    return 'Tasks restored: $count';
  }

  @override
  String get taskBackupOpen => 'Manage task backups';

  @override
  String get backupSettingsSection => 'Household backups';

  @override
  String get recipeBackupOpen => 'Manage recipe and idea backups';

  @override
  String get recipeBackupTitle => 'Recipe and idea backup';

  @override
  String get recipeBackupScope =>
      'For the owner of this household. Includes confirmed recipes and food ideas, not meal plans, favorites or votes. Restore adds missing entries to this same household without replacing existing entries. Internet required.';

  @override
  String get recipeBackupExport => 'Export recipes and ideas';

  @override
  String get recipeBackupPrivacy =>
      'This file contains private recipes, food ideas, notes and creator IDs. It is not encrypted. Only save it somewhere you trust. It can be restored only to this household on this service.';

  @override
  String get recipeBackupPreview => 'Recipe and idea restore preview';

  @override
  String recipeBackupMissing(int count) {
    return 'Missing entries: $count';
  }

  @override
  String recipeBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String get recipeBackupBlocked =>
      'No recipes or ideas will be restored while this file has conflicts or missing links.';

  @override
  String get recipeBackupRestore => 'Restore missing recipes and ideas';

  @override
  String recipeBackupRestored(int count) {
    return 'Entries restored: $count';
  }

  @override
  String get recipeBackupUnavailable =>
      'Recipe backup is unavailable. Check your connection and household access.';

  @override
  String get recipeBackupStale =>
      'Entries changed since the preview. Open the file again and review the updated counts.';

  @override
  String get recipeBackupInvalid =>
      'The recipe backup cannot be used. Check its format and household.';

  @override
  String get mealBackupOpen => 'Manage meal backups';

  @override
  String get mealBackupTitle => 'Meal backup and restore';

  @override
  String get mealBackupScope =>
      'For the owner of this household. Includes confirmed meal plans and whether each was marked cooked. Recipes and food ideas are separate. Restore adds missing meals to this same household without replacing existing meals. Internet required.';

  @override
  String get mealBackupExport => 'Export meal backup';

  @override
  String get mealBackupPrivacy =>
      'This file contains private meal plans, dates and cook IDs. It is not encrypted. Only save it somewhere you trust. It can be restored only to this household on this service.';

  @override
  String get mealBackupPreview => 'Meal restore preview';

  @override
  String mealBackupMissing(int count) {
    return 'Missing meals: $count';
  }

  @override
  String mealBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String mealBackupConflicts(int count) {
    return 'Conflicting meals or slots: $count';
  }

  @override
  String get mealBackupBlocked =>
      'No meals will be restored while this file has conflicts or missing links. Restore any needed recipe or food idea first.';

  @override
  String get mealBackupRestore => 'Restore missing meals';

  @override
  String mealBackupRestored(int count) {
    return 'Meals restored: $count';
  }

  @override
  String get mealBackupUnavailable =>
      'Meal backup is unavailable. Check your connection and household access.';

  @override
  String get mealBackupStale =>
      'Meals changed since the preview. Open the file again and review the updated counts.';

  @override
  String get mealBackupInvalid =>
      'The meal backup cannot be used. Check its format and household.';

  @override
  String get inventoryBackupOpen => 'Manage stock backups';

  @override
  String get inventoryBackupTitle => 'Stock backup and restore';

  @override
  String get inventoryBackupScope =>
      'Includes confirmed stock items, batches and their movement history. Only the owner can restore missing records in this same household, and only if no stock changes have been recorded since the backup. Internet required.';

  @override
  String get inventoryBackupExport => 'Export stock backup';

  @override
  String get inventoryBackupPrivacy =>
      'This unencrypted file contains private stock records and links to receipt lines, not receipt totals or images. Save it somewhere you trust.';

  @override
  String get inventoryBackupPreview => 'Stock restore preview';

  @override
  String inventoryBackupMissing(int count) {
    return 'Missing items or batches: $count';
  }

  @override
  String inventoryBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String inventoryBackupConflicts(int count) {
    return 'Conflicting items or batches: $count';
  }

  @override
  String inventoryBackupUnresolved(int count) {
    return 'Missing links or newer stock activity: $count';
  }

  @override
  String get inventoryBackupBlocked =>
      'No stock will be restored from this file. Stock activity may have changed, or required records may be missing or in conflict.';

  @override
  String get inventoryBackupRestore => 'Restore missing stock records';

  @override
  String inventoryBackupRestored(int count) {
    return 'Stock records restored: $count';
  }

  @override
  String get inventoryBackupUnavailable =>
      'Stock backup is unavailable. Check your connection, household access, and export size.';

  @override
  String get inventoryBackupStale =>
      'Stock changed since the preview. Open the file again and review the updated counts.';

  @override
  String get inventoryBackupInvalid =>
      'The stock backup cannot be used. Check its format, household, and size.';

  @override
  String get budgetBackupOpen => 'Manage budget backups';

  @override
  String get budgetBackupTitle => 'Budget backup and restore';

  @override
  String get budgetBackupScope =>
      'Includes confirmed monthly limits, not spending, receipts, or refunds. Only the owner can restore missing limits in this same household. A limit changed since backup will not be restored. Internet required.';

  @override
  String get budgetBackupExport => 'Export budget limits';

  @override
  String get budgetBackupPrivacy =>
      'This file contains private budget limits, categories, and creator IDs. It is not encrypted. Only save it somewhere you trust.';

  @override
  String get budgetBackupPreview => 'Budget restore preview';

  @override
  String budgetBackupMissing(int count) {
    return 'Missing budget limits: $count';
  }

  @override
  String budgetBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String budgetBackupConflicts(int count) {
    return 'Conflicting budget limits: $count';
  }

  @override
  String get budgetBackupBlocked =>
      'No limits will be restored while this file has conflicts, missing links, or newer edits.';

  @override
  String get budgetBackupRestore => 'Restore missing limits';

  @override
  String budgetBackupRestored(int count) {
    return 'Budget limits restored: $count';
  }

  @override
  String get budgetBackupUnavailable =>
      'Budget backup is unavailable. Check your connection and household access.';

  @override
  String get budgetBackupStale =>
      'Budget limits changed since the preview. Open the file again and review the updated counts.';

  @override
  String get budgetBackupInvalid =>
      'The budget backup cannot be used. Check its format and household.';

  @override
  String get expenseBackupOpen => 'Manage standalone expense backups';

  @override
  String get expenseBackupTitle => 'Standalone expense backup';

  @override
  String get expenseBackupScope =>
      'Includes confirmed expenses that are not linked to a receipt or shopping trip, plus their refunds and adjustments. Only the owner can add missing expenses to this same household. Internet required.';

  @override
  String get expenseBackupExport => 'Export standalone expenses';

  @override
  String get expenseBackupPrivacy =>
      'This unencrypted file contains private amounts, expense labels and notes. Save it somewhere you trust. It excludes receipts and shopping trips.';

  @override
  String get expenseBackupPreview => 'Expense restore preview';

  @override
  String expenseBackupMissing(int count) {
    return 'Missing expenses: $count';
  }

  @override
  String expenseBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String expenseBackupConflicts(int count) {
    return 'Conflicting purchases: $count';
  }

  @override
  String get expenseBackupBlocked =>
      'No expenses will be restored when a purchase conflicts, has newer changes, or its original records cannot be verified.';

  @override
  String get expenseBackupRestore => 'Restore missing expenses';

  @override
  String expenseBackupRestored(int count) {
    return 'Expenses restored: $count';
  }

  @override
  String get expenseBackupUnavailable =>
      'Standalone expense backup is unavailable. Check your connection, household access, and export size.';

  @override
  String get expenseBackupStale =>
      'Expenses changed since the preview. Open the file again and review the updated counts.';

  @override
  String get expenseBackupInvalid =>
      'This expense backup cannot be used. Check its format and household.';

  @override
  String get receiptPurchaseBackupOpen => 'Manage receipt purchase backups';

  @override
  String get receiptPurchaseBackupTitle => 'Receipt purchase backup';

  @override
  String get receiptPurchaseBackupScope =>
      'Includes confirmed receipt-backed purchases, receipt lines, and recorded changes. It excludes photos and purchases linked to a shopping trip. Restore can add missing purchases to this same household. Internet required.';

  @override
  String get receiptPurchaseBackupExport => 'Export receipt purchases';

  @override
  String get receiptPurchaseBackupPrivacy =>
      'This unencrypted file contains receipt details, amounts, adjustments and creator IDs. Save it somewhere you trust. Receipt photos are not included.';

  @override
  String get receiptPurchaseBackupPreview => 'Receipt purchase restore preview';

  @override
  String receiptPurchaseBackupMissing(int count) {
    return 'Missing purchases: $count';
  }

  @override
  String receiptPurchaseBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String receiptPurchaseBackupConflicts(int count) {
    return 'Conflicting purchases: $count';
  }

  @override
  String get receiptPurchaseBackupBlocked =>
      'Nothing will be restored if a purchase conflicts, finances changed since the backup, or a receipt is linked to stock or a trip.';

  @override
  String get receiptPurchaseBackupRestore => 'Restore missing purchases';

  @override
  String receiptPurchaseBackupRestored(int count) {
    return 'Purchases restored: $count';
  }

  @override
  String get receiptPurchaseBackupUnavailable =>
      'Receipt purchase backup is unavailable. Check your connection, household access and file size.';

  @override
  String get receiptPurchaseBackupStale =>
      'Records changed since the preview. Open the file again and review the updated counts.';

  @override
  String get receiptPurchaseBackupInvalid =>
      'This receipt purchase backup cannot be used. Check its format and household.';

  @override
  String get shoppingExportOpen => 'Export shopping data';

  @override
  String get shoppingExportTitle => 'Shopping data export';

  @override
  String get shoppingExportScope =>
      'For the household owner. Includes synced lists, catalog, shopping items, recurring schedules and trip records. This file is for reference only. It cannot restore lists or restart schedules. Receipt details, passwords and media are not included.';

  @override
  String get shoppingExportAction => 'Choose where to export';

  @override
  String get shoppingExportPrivacy =>
      'This unencrypted file contains private shopping details, costs and member IDs. Save it somewhere you trust. No data is sent automatically.';

  @override
  String get shoppingExportUnavailable =>
      'Shopping export is unavailable. Check your connection, household access and export size.';

  @override
  String get shoppingBackupOpen => 'Manage shopping list backups';

  @override
  String get shoppingBackupTitle => 'Shopping list backup';

  @override
  String get shoppingBackupScope =>
      'Includes confirmed products, lists, and items not linked to a recurring schedule. Does not include trips, linked receipts, photos, or barcodes. Restore can add missing records to this same household, but cannot undo a deletion. Internet required.';

  @override
  String get shoppingBackupExport => 'Export shopping list backup';

  @override
  String get shoppingBackupPrivacy =>
      'This unencrypted file contains private list names, shopping notes, prices and member IDs. Save it somewhere you trust.';

  @override
  String get shoppingBackupPreview => 'Shopping list restore preview';

  @override
  String shoppingBackupMissing(int count) {
    return 'Missing shopping records: $count';
  }

  @override
  String shoppingBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String shoppingBackupConflicts(int count) {
    return 'Conflicting shopping records: $count';
  }

  @override
  String get shoppingBackupBlocked =>
      'No records will be restored while this file has conflicts, deleted or newer records, or missing links.';

  @override
  String get shoppingBackupRestore => 'Restore missing shopping records';

  @override
  String shoppingBackupRestored(int count) {
    return 'Shopping records restored: $count';
  }

  @override
  String get shoppingBackupUnavailable =>
      'Shopping backup is unavailable. Check your connection, household access and file size.';

  @override
  String get shoppingBackupStale =>
      'Shopping records changed after the preview. Open the file again and review the updated counts.';

  @override
  String get shoppingBackupInvalid =>
      'This shopping backup cannot be used. Check its format and household.';

  @override
  String get tripBackupOpen => 'Manage completed trip backups';

  @override
  String get tripBackupTitle => 'Completed trip backup';

  @override
  String get tripBackupScope =>
      'Includes completed shopping trips and their confirmed checkout records, if present. Does not include active or paused trips or receipt photos. Recovery adds missing history to this household without running checkout. Internet required.';

  @override
  String get tripBackupExport => 'Export completed trips';

  @override
  String get tripBackupPrivacy =>
      'This unencrypted file contains shopping history, receipt details, amounts and member IDs. Keep it somewhere you trust.';

  @override
  String get tripBackupPreview => 'Completed trip restore preview';

  @override
  String tripBackupMissing(int count) {
    return 'Missing trip records: $count';
  }

  @override
  String tripBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String tripBackupConflicts(int count) {
    return 'Conflicting trip records: $count';
  }

  @override
  String get tripBackupBlocked =>
      'No trips will be restored if confirmation records are missing, if a receipt was used for stock, or if newer or conflicting data exists.';

  @override
  String get tripBackupRestore => 'Restore missing trip records';

  @override
  String tripBackupRestored(int count) {
    return 'Trip records restored: $count';
  }

  @override
  String get tripBackupUnavailable =>
      'Trip backup is unavailable. Check your connection, household access and export size.';

  @override
  String get tripBackupStale =>
      'Trip records changed after the preview. Open the file again and review the updated counts.';

  @override
  String get tripBackupInvalid =>
      'This trip backup cannot be used. Check its format and household.';

  @override
  String get recurringBackupOpen => 'Manage recurring shopping backups';

  @override
  String get recurringBackupTitle => 'Recurring shopping backup';

  @override
  String get recurringBackupScope =>
      'Includes confirmed recurring shopping rules and their run history. If a rule is restored, it stays paused and will not repeat any past run. An owner can pick a future time in Recovered schedules. Same household only.';

  @override
  String get recurringBackupExport => 'Export recurring shopping backup';

  @override
  String get recurringBackupPrivacy =>
      'This unencrypted file contains private grocery schedules, costs, and member IDs. Keep it somewhere you trust.';

  @override
  String get recurringBackupPreview => 'Recurring schedule restore preview';

  @override
  String recurringBackupMissing(int count) {
    return 'Missing schedules: $count';
  }

  @override
  String recurringBackupUnchanged(int count) {
    return 'Already identical: $count';
  }

  @override
  String recurringBackupConflicts(int count) {
    return 'Conflicting schedules: $count';
  }

  @override
  String get recurringBackupBlocked =>
      'No schedules will be restored when there are missing links, newer records, or conflicts.';

  @override
  String get recurringBackupRestore => 'Restore missing schedules paused';

  @override
  String recurringBackupRestored(int count) {
    return 'Schedules restored paused: $count';
  }

  @override
  String get recurringBackupUnavailable =>
      'Schedule backup is unavailable. Check your connection, household access and file size.';

  @override
  String get recurringBackupStale =>
      'Schedule data changed after the preview. Open the file again and review the updated counts.';

  @override
  String get recurringBackupInvalid =>
      'This schedule backup cannot be used. Check its format and household.';

  @override
  String get recoveredSchedulesOpen => 'Recovered schedules';

  @override
  String get recoveredSchedulesScope =>
      'Recovered rules will not run until you choose and confirm a future household time. Past occurrences are not replayed.';

  @override
  String get recoveredSchedulesEmpty =>
      'There are no active recovered schedules waiting for a start time.';

  @override
  String get recoveredSchedulesChoose => 'Choose time';

  @override
  String get recoveredSchedulesStart => 'Start from this time';

  @override
  String recoveredSchedulesConfirm(String stamp, String timezone) {
    return 'Restart this schedule at $stamp ($timezone)? No past occurrences will run.';
  }

  @override
  String get recoveredSchedulesInvalid =>
      'Choose a future time that matches the rule in the current household timezone, and try again.';

  @override
  String get shareRecipe => 'Share recipe';

  @override
  String get shareReceiptSummary => 'Share receipt summary';

  @override
  String get shareReceiptTotal => 'Total on receipt';

  @override
  String get shareExactTextPrivacy =>
      'Review the exact text before sharing. Choose an app and recipient on your device. Nothing is sent automatically.';

  @override
  String get monthReportRecorders => 'Spending by who recorded it';

  @override
  String get monthReportRecordersScope =>
      'These totals use the member who recorded each expense, not necessarily the person who paid. Refunds and corrections follow the original expense.';

  @override
  String get monthReportRecorderUnknown => 'Member unavailable or not recorded';

  @override
  String get monthReportYou => 'You';

  @override
  String get receiptFrequencyTitle => 'Most recorded on receipts';

  @override
  String get receiptFrequencyScope =>
      'Up to five names in this month and currency, by number of receipts. Each name counts once per receipt. Matching uses the recorded name, not product identity, units bought, or store visits.';

  @override
  String get receiptFrequencyProducts => 'Products by receipt count';

  @override
  String get receiptFrequencyStores => 'Stores by receipt count';

  @override
  String get mealFrequencyTitle => 'Most often marked cooked';

  @override
  String get mealFrequencyScope =>
      'Up to five saved meals, counted by entries marked cooked in this planned month. Names come from synced recipes and ideas.';

  @override
  String get mealFrequencyUnavailable =>
      'Some or all meal names are not available on this device.';

  @override
  String get receiptDiscountTitle => 'Recorded discount';

  @override
  String get receiptDiscountEdit => 'Edit recorded discount';

  @override
  String get receiptDiscountScope =>
      'The discount amount exactly as written on the receipt. It does not change the paid total or any expense.';

  @override
  String get receiptDiscountInvalid =>
      'Enter a valid amount or leave it empty to remove the record.';

  @override
  String get receiptDiscountUnavailable =>
      'The recorded discount is not available right now.';

  @override
  String get receiptDiscountNotRecorded =>
      'No discount recorded on this receipt.';

  @override
  String get receiptDiscountCheckSave =>
      'The discount could not be saved. Check the receipt and try again.';

  @override
  String get receiptDiscountMonthTitle => 'Recorded receipt discounts';

  @override
  String receiptDiscountCoverage(
    Object total,
    Object recorded,
    Object receipts,
  ) {
    return '$total recorded on $recorded of $receipts confirmed receipts.';
  }

  @override
  String get receiptDiscountMonthEmpty =>
      'No discounts recorded for this month.';

  @override
  String get mealEstimateHistoryTitle => 'Saved meal estimates';

  @override
  String get mealEstimateHistoryScope =>
      'Only saved estimates for missing ingredients. These are not the actual costs of the meals.';

  @override
  String get mealEstimateHistoryEmpty =>
      'No saved estimates for this month and currency.';

  @override
  String get mealEstimateHistoryUnavailable =>
      'Saved estimates are not available right now.';

  @override
  String get mealEstimateHistoryUnknown => 'Recipe unavailable on this device';

  @override
  String mealEstimateSavedAt(Object date, Object ingredients) {
    return 'Saved $date · $ingredients ingredients checked';
  }

  @override
  String get mealEstimatePlanOpen => 'Estimate this meal';

  @override
  String get mealEstimateSave => 'Save this estimate';

  @override
  String get mealEstimateSaveDone => 'Estimate saved.';

  @override
  String get mealEstimateSaveError =>
      'Could not confirm the save. Check the current estimate before trying again.';

  @override
  String get mealEstimateWeekOpen => 'Estimate weekly groceries';

  @override
  String get mealEstimateWeekScope =>
      'Combines the ingredients for this week’s synced meals that are still ahead and not marked cooked. Counts pantry stock once. Only stock that keeps through the last planned meal is counted. This is a prorated estimate for what is missing, not actual spending or full-pack prices.';

  @override
  String get mealEstimateWeekIncomplete =>
      'One or more planned meals have no synced ingredients. No weekly estimate yet.';

  @override
  String get mealEstimateWeekEmpty =>
      'No upcoming, uncooked meals in this week.';

  @override
  String mealEstimateWeekUsesThrough(Object date) {
    return 'Stock must keep through $date.';
  }

  @override
  String get notificationInboxTitle => 'Notifications';

  @override
  String get notificationInboxUnavailable =>
      'Sign in to your household to view notifications.';

  @override
  String get notificationInboxError =>
      'Could not update notifications. Try refreshing.';

  @override
  String get notificationInboxRefresh => 'Refresh';

  @override
  String get notificationInboxReadAll => 'Mark all as read';

  @override
  String get notificationInboxReadOne => 'Mark as read';

  @override
  String get notificationInboxEmpty => 'No notifications yet.';

  @override
  String get notificationInboxMore => 'Load older notifications';

  @override
  String get notificationInboxShopping => 'New shopping item';

  @override
  String get notificationInboxRecurring => 'Recurring shopping reminder';

  @override
  String get notificationInboxMeal => 'Meal plan updated';

  @override
  String get notificationInboxBudget => 'Budget update';

  @override
  String get notificationInboxGeneric => 'Household update';

  @override
  String get notificationPrefsTitle => 'Notification settings';

  @override
  String get notificationPrefsScope =>
      'Choose which updates to receive. Changes apply to future delivery and do not erase the inbox.';

  @override
  String get notificationPrefsQuiet => 'Quiet hours';

  @override
  String notificationPrefsZone(Object zone) {
    return 'Push is deferred during quiet hours in $zone.';
  }

  @override
  String get notificationPrefsStart => 'Starts';

  @override
  String get notificationPrefsEnd => 'Ends';

  @override
  String get notificationPrefsUnset => 'Not set';

  @override
  String get notificationPrefsClear => 'Turn off quiet hours';

  @override
  String get notificationPrefsInvalid =>
      'Set two different times, or turn quiet hours off.';

  @override
  String get notificationPrefsConflict =>
      'Could not confirm the save. Refresh to check for changes from another phone.';

  @override
  String get notificationPrefsGroup => 'Group shopping updates';

  @override
  String get notificationPrefsGroupScope =>
      'Combine routine shopping additions and edits in five-minute windows. Urgent requests are not grouped. Each update remains in the inbox.';

  @override
  String get notificationEventIdea => 'New meal idea';

  @override
  String get notificationEventVote => 'Meal vote';

  @override
  String get notificationEventReceipt => 'New receipt';

  @override
  String get notificationEventExpense => 'New expense';

  @override
  String get notificationEventTask => 'Task assigned to you';

  @override
  String get notificationEventTrip => 'Shopping trip completed';

  @override
  String get notificationShoppingUrgent => 'Urgent shopping request';

  @override
  String get notificationShoppingEdit => 'Shopping item updated';

  @override
  String get notificationEventMealUpcoming => 'Meal planned for tomorrow';

  @override
  String get notificationEventTaskDue => 'Task deadline approaching';

  @override
  String get notificationEventTaskOverdue => 'Task overdue';

  @override
  String get notificationEventStockLow => 'Household stock is low';

  @override
  String get notificationEventStockExpiring => 'Pantry expiry reminder';

  @override
  String get notificationEventOfferExpiring => 'Saved offer expiry reminder';

  @override
  String get notificationEventMonthReport => 'Monthly report available';

  @override
  String get notificationEventInvitation => 'Household invitation accepted';

  @override
  String get homeAttention => 'Needs attention';

  @override
  String get homeAllGood => 'Everything is on track today';

  @override
  String homeTasksOverdue(String count) {
    return '$count overdue tasks';
  }

  @override
  String homeTasksToday(String count) {
    return '$count tasks due today';
  }

  @override
  String homeStockOut(String count) {
    return '$count items out of stock';
  }

  @override
  String homeStockLow(String count) {
    return '$count items running low';
  }

  @override
  String homeStockExpiring(String count) {
    return '$count items expiring soon';
  }

  @override
  String homeStockExpired(String count) {
    return '$count expired items';
  }

  @override
  String homeShoppingPending(String count) {
    return '$count items waiting on shopping lists';
  }

  @override
  String homeShoppingUrgent(String count) {
    return '$count urgent';
  }

  @override
  String get homeMealsTitle => 'Today\'s meals';

  @override
  String get homeNoMeals => 'No meal planned for today';

  @override
  String get homePlanMeal => 'Plan a meal';

  @override
  String get homeMealCooked => 'Cooked';

  @override
  String get homeBudgetTitle => 'This month\'s budget';

  @override
  String homeBudgetSpent(String amount) {
    return 'Spent $amount';
  }

  @override
  String homeBudgetOfLimit(String limit) {
    return 'of $limit limit';
  }

  @override
  String get homeBudgetNoSpend => 'No expenses yet this month';

  @override
  String homeBudgetOver(String amount) {
    return 'Over the limit by $amount';
  }

  @override
  String get homeManageHousehold => 'Manage household';
}
