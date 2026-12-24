/// Public backend settings supplied at build time.
///
/// Pass them with `--dart-define-from-file=config/voxora.json`. Both values are
/// safe to ship: access is controlled by sign-in and row-level security. Never
/// add a service-role or AI key here.
abstract final class BackendConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Without a backend the app runs in clearly labelled demo mode.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// Opens the Android app from emailed account links.
  static const String mobileRedirectUrl = 'com.voxora.app://auth-callback';
}
