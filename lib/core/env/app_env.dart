/// Build-time configuration injected with --dart-define. Only PUBLIC client
/// values belong here (Supabase URL and anon key). Never add service-role keys.
class AppEnv {
  const AppEnv._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// CI sets this only when the google-services.json secret exists, because
  /// Firebase.initializeApp needs the config baked at build time.
  static const firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');

  /// The app must run fully when these are empty (offline-first, Phase 1
  /// behaviour): no auth screens, no network calls, everything local.
  static bool get backendConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
