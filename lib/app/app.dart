import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/database/scoped_database.dart';
import '../core/env/app_env.dart';
import '../core/notifications/notification_service.dart';
import '../core/notifications/notification_hint.dart';
import '../features/notifications/notification_inbox.dart';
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

  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<NotificationHint>? _hintSub;
  NotificationHint? _pendingOpen;
  int _scopeEpoch = 0;
  Future<void> _route(NotificationHint hint, InboxScope scope) async {
    final epoch = _scopeEpoch;
    final api = ref.read(notificationInboxApiProvider);
    final String? kind;
    try {
      kind = await api.kindFor(scope.household, hint.id);
    } catch (_) {
      return;
    }
    if (!mounted ||
        kind == null ||
        _scopeEpoch != epoch ||
        ref.read(inboxScopeProvider) != scope) {
      return;
    }
    ref.invalidate(inboxUnreadProvider(scope));
    ref.invalidate(inboxPageProvider((scope: scope, cursor: null)));
    if (!hint.open) {
      final target = _messenger.currentContext;
      if (target == null || !target.mounted) return;
      final l = AppLocalizations.of(target);
      _messenger.currentState?.clearSnackBars();
      _messenger.currentState?.showSnackBar(
        SnackBar(
          content: Text(l.notificationInboxGeneric),
          action: SnackBarAction(
            label: l.notificationInboxTitle,
            onPressed: () {
              if (mounted &&
                  _scopeEpoch == epoch &&
                  ref.read(inboxScopeProvider) == scope) {
                unawaited(_router.push('/notifications'));
              }
            },
          ),
        ),
      );
      return;
    }
    try {
      await api.markRead(scope.household, hint.id);
    } catch (_) {
      /* Leave it unread for retry. */
    }
    if (!mounted ||
        _scopeEpoch != epoch ||
        ref.read(inboxScopeProvider) != scope) {
      return;
    }
    ref.invalidate(inboxUnreadProvider(scope));
    ref.invalidate(inboxPageProvider((scope: scope, cursor: null)));
    _router.go(notificationDestination(kind));
  }

  void _onHint(NotificationHint hint) {
    if (!mounted) return;
    final scope = ref.read(inboxScopeProvider);
    if (scope == null) {
      if (hint.open) _pendingOpen = hint;
      return;
    }
    unawaited(_route(hint, scope));
  }

  @override
  void initState() {
    super.initState();
    _hintSub = ref.read(notificationHintsProvider).listen(_onHint);
    if (AppEnv.firebaseEnabled) {
      final service = ref.read(notificationServiceProvider);
      final initial = service.takeColdStart();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _onHint(initial));
      }
    }
  }

  @override
  void dispose() {
    unawaited(_hintSub?.cancel());
    if (widget.router == null) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(inboxScopeProvider, (previous, next) {
      if (previous != next) _scopeEpoch++;
      if (previous != null && previous != next) {
        _pendingOpen = null;
        _messenger.currentState?.clearSnackBars();
      }
      final hint = _pendingOpen;
      if (next != null && hint != null) {
        _pendingOpen = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ref.read(inboxScopeProvider) == next) {
            unawaited(_route(hint, next));
          }
        });
      }
    });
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
      scaffoldMessengerKey: _messenger,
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
