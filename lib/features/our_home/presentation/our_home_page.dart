import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/coming_soon.dart';

class OurHomePage extends StatelessWidget {
  const OurHomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.kitchen_outlined),
          title: Text(l.inventory),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/inventory'),
        ),
        Expanded(
          child: ComingSoon(
            icon: Icons.house_outlined,
            title: l.ourHomeTitle,
            body: l.comingSoonBody(l.phase7),
          ),
        ),
      ],
    );
  }
}
