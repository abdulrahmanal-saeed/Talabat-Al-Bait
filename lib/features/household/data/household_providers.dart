import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/env/app_env.dart';
import '../../../core/supabase/supabase_providers.dart';
import 'household_api.dart';
import 'supabase_household_api.dart';

/// Null when the build has no backend credentials.
final householdApiProvider = Provider<HouseholdApi?>((ref) {
  if (!AppEnv.backendConfigured) return null;
  return SupabaseHouseholdApi(ref.watch(supabaseClientProvider));
});

/// The signed-in user's household, null when none yet. The app layer mirrors
/// this into activeHouseholdIdProvider for the scoped database swap.
final membershipProvider = FutureProvider<HouseholdInfo?>((ref) async {
  final api = ref.watch(householdApiProvider);
  if (api == null) return null;
  final userId = ref.watch(authUserIdProvider).value;
  if (userId == null) return null;
  return api.fetchMyHousehold();
});

final householdMembersProvider = FutureProvider<List<HouseholdMember>>((
  ref,
) async {
  final membership = ref.watch(membershipProvider).value;
  final api = ref.watch(householdApiProvider);
  if (membership == null || api == null) return const [];
  return api.fetchMembers(membership.id);
});

final householdInvitationsProvider = FutureProvider<List<HouseholdInvitation>>((
  ref,
) async {
  final membership = ref.watch(membershipProvider).value;
  final api = ref.watch(householdApiProvider);
  if (membership == null || api == null) return const [];
  return api.fetchInvitations(membership.id);
});
