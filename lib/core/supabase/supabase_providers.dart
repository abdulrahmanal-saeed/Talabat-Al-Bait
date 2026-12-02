import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../startup/startup_controller.dart';

/// Whether the backend is actually usable right now: the build carries
/// credentials AND startup connected successfully. When false the app must
/// behave exactly like the Phase 1 build.
final backendEnabledProvider = Provider<bool>((ref) {
  final s = ref.watch(startupProvider);
  return s is StartupReady && s.client != null;
});

/// The connected client. Watch only when backendEnabledProvider is true.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  final s = ref.watch(startupProvider);
  if (s is StartupReady && s.client != null) return s.client!;
  throw StateError('supabase client available after startup connects');
});

/// Signed-in user id, null when signed out. Supabase emits the current
/// session first (initialSession event).
final authUserIdProvider = StreamProvider<String?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return Stream<String?>.value(null);
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange.map((e) => e.session?.user.id);
});
