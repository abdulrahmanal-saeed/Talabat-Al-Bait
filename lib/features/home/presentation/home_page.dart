import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/backend_error_text.dart';
import '../../../shared/widgets/coming_soon.dart';
import '../../household/data/household_providers.dart';
import '../../household/presentation/household_gate.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // Builds without backend credentials keep the Phase 1 home exactly.
    if (!ref.watch(backendEnabledProvider)) {
      return ComingSoon(
        icon: Icons.home_outlined,
        title: l.homeEmptyTitle,
        body: l.homeEmptyBody,
      );
    }

    final userId = ref.watch(authUserIdProvider).value;
    if (userId == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.homeSignInTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(l.homeSignInBody, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.push('/auth'),
                    child: Text(l.homeSignInCta),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final membership = ref.watch(membershipProvider);
    return membership.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Text(backendErrorText(l, e)),
        ),
      ),
      data: (info) => info == null
          ? const HouseholdGate()
          : Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          info.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(l.homeEmptyBody, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.tonal(
                          onPressed: () => context.push('/household'),
                          child: Text(l.householdManageCta),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
