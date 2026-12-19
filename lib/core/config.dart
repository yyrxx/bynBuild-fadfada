/// Build-time configuration.
///
/// Values are injected with `--dart-define` (see .github/workflows/build.yml).
/// Only the *anon* key may ever be shipped inside the app.
/// The service-role key must never appear in this project.
class AppConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasBuildCredentials =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static const String mediaBucket = 'fadfada-media';
  static const String appVersion = '1.0.0';

  /// Kept for users who build the APK without secrets: they can paste their
  /// own project URL + anon key once, and it is stored locally.
  static const String prefUrl = 'fadfada.supabase.url';
  static const String prefKey = 'fadfada.supabase.anonKey';
  static const String prefTheme = 'fadfada.theme';
  static const String prefLocale = 'fadfada.locale';
  static const String prefLastTab = 'fadfada.tab';
}
