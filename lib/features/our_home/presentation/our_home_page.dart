import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class OurHomePage extends StatelessWidget {
  const OurHomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ComingSoon(
      icon: Icons.house_outlined,
      title: l.ourHomeTitle,
      body: l.comingSoonBody(l.phase7),
    );
  }
}
