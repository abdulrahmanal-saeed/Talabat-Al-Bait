import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/backend_error_text.dart';
import '../data/household_providers.dart';

/// Shown on the Home tab when signed in but not yet in a household:
/// create one, or join with an invitation code.
class HouseholdGate extends ConsumerStatefulWidget {
  const HouseholdGate({super.key});

  @override
  ConsumerState<HouseholdGate> createState() => _HouseholdGateState();
}

class _HouseholdGateState extends ConsumerState<HouseholdGate> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(membershipProvider);
    } on AppFailure catch (e) {
      setState(() => _error = backendErrorText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final api = ref.watch(householdApiProvider);
    return ListView(
      padding: const EdgeInsetsDirectional.all(16),
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.householdCreateTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.householdNameLabel),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy || api == null
                      ? null
                      : () => _run(() async {
                          await api.createHousehold(_name.text.trim());
                        }),
                  child: Text(l.householdCreateCta),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.householdJoinTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: l.householdInviteCodeLabel,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy || api == null
                      ? null
                      : () => _run(() async {
                          await api.acceptInvitation(_code.text.trim());
                        }),
                  child: Text(l.householdJoinCta),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
