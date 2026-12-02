import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ComingSoon(
      icon: Icons.home_outlined,
      title: l.homeEmptyTitle,
      body: l.homeEmptyBody,
    );
  }
}
