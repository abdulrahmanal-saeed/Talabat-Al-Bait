import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/settings/settings_controller.dart';
import '../../auth/data/auth_api.dart';
import '../../notifications/notification_inbox.dart';
import '../../notifications/notification_preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/sync_status_badge.dart';
import '../data/task_backup.dart';
import 'recovered_schedule_page.dart';
import 'task_backup_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);
    final t = Theme.of(context);
    final backendEnabled = ref.watch(backendEnabledProvider);

    Widget section(String title, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 8, top: 16),
          child: Text(title, style: t.textTheme.titleMedium),
        ),
        AppCard(child: child),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Text(l.settings),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        children: [
          section(
            l.language,
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'ar', label: Text(l.languageArabic)),
                ButtonSegment(value: 'en', label: Text(l.languageEnglish)),
              ],
              selected: {s.locale.languageCode},
              onSelectionChanged: (v) => c.setLanguage(v.first),
            ),
          ),
          section(
            l.theme,
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(l.themeSystem),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(l.themeLight),
                ),
                ButtonSegment(value: ThemeMode.dark, label: Text(l.themeDark)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => c.setThemeMode(v.first),
            ),
          ),
          section(
            l.digits,
            SegmentedButton<DigitStyle>(
              segments: [
                ButtonSegment(
                  value: DigitStyle.western,
                  label: Text(l.digitsWestern),
                ),
                ButtonSegment(
                  value: DigitStyle.arabicIndic,
                  label: Text(l.digitsArabicIndic),
                ),
              ],
              selected: {s.digits},
              onSelectionChanged: (v) => c.setDigits(v.first),
            ),
          ),
          if (backendEnabled)
            section(l.accountSection, const _AccountSection()),
          if (ref.watch(inboxScopeProvider) != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.notificationPrefsTitle),
              leading: const Icon(Icons.notifications_outlined),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationPreferencesPage(),
                ),
              ),
            ),
          if (ref.watch(taskBackupScopeProvider) case final scope?)
            section(
              l.backupSettingsSection,
              Column(
                children: [
                  for (final (group, title) in [
                    (BackupGroup.tasks, l.taskBackupOpen),
                    (BackupGroup.recipes, l.recipeBackupOpen),
                    (BackupGroup.meals, l.mealBackupOpen),
                    (BackupGroup.inventory, l.inventoryBackupOpen),
                    (BackupGroup.budgets, l.budgetBackupOpen),
                    (BackupGroup.expenses, l.expenseBackupOpen),
                    (BackupGroup.receiptPurchases, l.receiptPurchaseBackupOpen),
                    (BackupGroup.shoppingBackup, l.shoppingBackupOpen),
                    (BackupGroup.trips, l.tripBackupOpen),
                    (BackupGroup.recurring, l.recurringBackupOpen),
                    (BackupGroup.shopping, l.shoppingExportOpen),
                  ])
                    ListTile(
                      title: Text(title),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TaskBackupPage(scope: scope, group: group),
                        ),
                      ),
                    ),
                  ListTile(
                    title: Text(l.recoveredSchedulesOpen),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecoveredSchedulePage(scope: scope),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          section(
            l.syncStatus,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SyncStatusBadge(),
                if (!backendEnabled) ...[
                  const SizedBox(height: 8),
                  Text(l.syncNotConnected, style: t.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          section(
            l.defaultCurrency,
            Text(
              '${l.defaultCurrencyValue}\n${l.timezone}: ${l.timezoneValue}',
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Account section shown only in builds with backend credentials.
class _AccountSection extends ConsumerWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final api = ref.watch(authApiProvider);
    final email = api?.currentUserEmail;
    if (api == null || email == null) {
      return Text(l.syncNotConnected);
    }
    return Row(
      children: [
        Expanded(child: Text(email)),
        TextButton(
          onPressed: () async {
            try {
              await api.signOut();
              if (context.mounted) context.pop();
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
              }
            }
          },
          child: Text(l.signOutCta),
        ),
      ],
    );
  }
}
