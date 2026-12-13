import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

class OurHomePage extends StatelessWidget {
  const OurHomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.kitchen_outlined),
          title: Text(l.inventory),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/inventory'),
        ),
        ListTile(
          leading: const Icon(Icons.checklist_outlined),
          title: Text(l.tasksHome),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/tasks'),
        ),
      ],
    );
  }
}
