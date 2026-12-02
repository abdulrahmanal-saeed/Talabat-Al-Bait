import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ComingSoon(
      icon: Icons.shopping_basket_outlined,
      title: l.marketTitle,
      body: l.comingSoonBody(l.phase3),
    );
  }
}
