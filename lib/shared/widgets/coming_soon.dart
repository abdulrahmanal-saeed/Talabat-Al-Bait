import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'app_card.dart';

/// Honest placeholder for modules that are not built yet. It never shows
/// fake data and has no working-looking controls.
class ComingSoon extends StatelessWidget {
  const ComingSoon({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(24),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: t.colorScheme.secondary),
              const SizedBox(height: 12),
              Text(title, style: t.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                l.comingSoonTitle,
                style: t.textTheme.labelLarge?.copyWith(
                  color: t.colorScheme.tertiary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: t.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
