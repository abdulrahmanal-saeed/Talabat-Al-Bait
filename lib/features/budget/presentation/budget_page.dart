import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class BudgetPage extends StatelessWidget {
  const BudgetPage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ComingSoon(
      icon: Icons.account_balance_wallet_outlined,
      title: l.budgetTitle,
      body: l.comingSoonBody(l.phase5),
    );
  }
}
