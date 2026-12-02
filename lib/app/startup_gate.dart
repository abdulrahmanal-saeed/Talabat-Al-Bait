import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/logging/app_logger.dart';
import '../core/notifications/notification_service.dart';
import '../core/startup/startup_controller.dart';
import '../l10n/app_localizations.dart';
import 'app.dart';
import 'theme/app_theme.dart';

/// Root widget: renders immediately, then drives startup stage by stage.
/// The loading screen mirrors the native splash (same background and logo)
/// so the handover is seamless; failures show a clear error with retry, and
/// offline mode is only ever the user's explicit choice.
class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(startupProvider);
    return switch (state) {
      StartupLoading(:final stage) => _StartupLoadingApp(stage: stage),
      StartupFailed(:final stage, :final message) => _StartupErrorApp(
        stage: stage,
        message: message,
        onRetry: () => ref.read(startupProvider.notifier).retry(),
        onContinueOffline: () =>
            ref.read(startupProvider.notifier).continueOffline(),
      ),
      StartupReady(:final client) => _PostFrameFcmInit(
        child: TalabatApp(
          offlineBanner: client == null && ref.read(backendConfiguredProvider),
        ),
      ),
    };
  }
}

/// FCM init waits on Google Play services / network and can hang, so it runs
/// only after the first frame of the real app; failures are logged, never
/// fatal.
class _PostFrameFcmInit extends ConsumerStatefulWidget {
  const _PostFrameFcmInit({required this.child});

  final Widget child;

  @override
  ConsumerState<_PostFrameFcmInit> createState() => _PostFrameFcmInitState();
}

class _PostFrameFcmInitState extends ConsumerState<_PostFrameFcmInit> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_init()));
  }

  Future<void> _init() async {
    try {
      await ref
          .read(notificationServiceProvider)
          .init()
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      AppLogger().error('fcm init failed', e);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _StartupLoadingApp extends StatelessWidget {
  const _StartupLoadingApp({required this.stage});

  final String stage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        backgroundColor: AppColors.darkGreen,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.home_rounded,
                size: 96,
                color: AppColors.secondary,
              ),
              if (stage == 'server') ...[
                const SizedBox(height: 32),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({
    required this.stage,
    required this.message,
    required this.onRetry,
    required this.onContinueOffline,
  });

  final String stage;
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onContinueOffline;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final l = AppLocalizations.of(context);
          final t = Theme.of(context);
          return Scaffold(
            backgroundColor: AppColors.darkGreen,
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 64,
                        color: AppColors.accent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.startupErrorTitle,
                        style: t.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$stage: $message',
                        style: t.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: Text(l.startupRetry),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: onContinueOffline,
                        child: Text(l.startupContinueOffline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
