import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class FoodPage extends StatelessWidget {
  const FoodPage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ComingSoon(
      icon: Icons.restaurant_menu_outlined,
      title: l.foodTitle,
      body: l.comingSoonBody(l.phase4),
    );
  }
}
