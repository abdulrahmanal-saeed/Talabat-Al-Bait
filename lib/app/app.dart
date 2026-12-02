import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/database/scoped_database.dart';
import '../core/env/app_env.dart';
import '../core/notifications/notification_service.dart';
import '../core/settings/settings_controller.dart';
import '../features/household/data/household_providers.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class TalabatApp extends ConsumerStatefulWidget {
  const TalabatApp({super.key, this.router, this.offlineBanner = false});
  final GoRouter? router;

  /// True when the build has backend credentials but the user chose to
  /// continue offline on the startup error screen. Shows a banner above the
  /// app, which keeps running in local (offline-first) mode.
  final bool offlineBanner;

  @override
  ConsumerState<TalabatApp> createState() => _TalabatAppState();
}

class _TalabatAppState extends ConsumerState<TalabatApp> {
  late final GoRouter _router = widget.router ?? buildRouter();

  @override
  Widget build(BuildContext context) {
    // Mirror the membership into the scoped-database layer: the local DB file
    // swaps on login/logout (one file per userId_householdId).
    ref.listen(membershipProvider, (prev, next) {
      final id = next.value?.id;
      if (ref.read(activeHouseholdIdProvider) != id) {
        ref.read(activeHouseholdIdProvider.notifier).set(id);
      }
      final service = ref.read(notificationServiceProvider);
      if (id != null && AppEnv.firebaseEnabled) {
        // Register/refresh this device's FCM token against the household.
        Future<void> register(String token) async {
          try {
            await ref
                .read(householdApiProvider)
                ?.registerDeviceToken(token, 'android');
          } catch (_) {
            // Token registration retries on next launch/refresh.
          }
        }

        service.onTokenAvailable = register;
        final current = service.currentToken;
        if (current != null) register(current);
      } else {
        service.onTokenAvailable = null;
      }
    });

    final s = ref.watch(settingsProvider);
    return MaterialApp.router(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appName,
      routerConfig: _router,
      locale: s.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: s.themeMode,
      builder: (context, child) {
        if (!widget.offlineBanner) return child ?? const SizedBox.shrink();
        final l = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        return Column(
          children: [
            Material(
              color: scheme.tertiaryContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.offlineBanner,
                          style: TextStyle(color: scheme.onTertiaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
