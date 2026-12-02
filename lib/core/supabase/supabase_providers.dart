import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../env/app_env.dart';

/// Whether this build carries public backend credentials (--dart-define).
/// When false the app must behave exactly like the Phase 1 build.
final backendEnabledProvider = Provider<bool>(
  (ref) => AppEnv.backendConfigured,
);

/// Overridden in main() after Supabase.initialize. Watch only when
/// backendEnabledProvider is true.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => throw UnimplementedError('Override in main when configured'),
);

/// Signed-in user id, null when signed out. Supabase emits the current
/// session first (initialSession event).
final authUserIdProvider = StreamProvider<String?>((ref) {
  if (!AppEnv.backendConfigured) return Stream<String?>.value(null);
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange.map((e) => e.session?.user.id);
});
