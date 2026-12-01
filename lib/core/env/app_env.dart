/// Build-time configuration injected with --dart-define. Only PUBLIC client
/// values belong here (Supabase URL and anon key). Never add service-role keys.
class AppEnv {
  const AppEnv._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Phase 1 has no backend: the app must run when these are empty.
  static bool get backendConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
