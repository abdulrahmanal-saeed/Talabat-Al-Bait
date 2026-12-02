import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/digits.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/sync/sync_providers.dart';
import '../../l10n/app_localizations.dart';

class SyncStatusBadge extends ConsumerWidget {
  const SyncStatusBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final digits = ref.watch(settingsProvider).digits;
    final pending = ref.watch(pendingOpsCountProvider).value ?? 0;
    final text = pending == 0
        ? l.syncAllSynced
        : formatDigits(l.syncPendingCount(pending), digits);
    return Row(
      children: [
        Icon(
          pending == 0
              ? Icons.cloud_done_outlined
              : Icons.cloud_upload_outlined,
          size: 20,
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(text)),
      ],
    );
  }
}
