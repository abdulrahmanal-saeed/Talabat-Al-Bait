import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/app_localizations.dart';

final textShareProvider = Provider<Future<void> Function(String)>(
  (_) => (text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  },
);

Future<bool> confirmTextShare(
  BuildContext context,
  String title,
  String text,
) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.shareExactTextPrivacy),
              const SizedBox(height: 12),
              SelectableText(text),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.marketCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.reportCsvChooseApp),
            ),
          ],
        ),
      ) ==
      true;
}
