abstract final class AppEnvironment {
  static const name = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const mapStyleUrl = String.fromEnvironment('MAP_STYLE_URL');
  static const tomTomApiKey = String.fromEnvironment('TOMTOM_API_KEY');

  static bool get hasTomTomApiKey => tomTomApiKey.isNotEmpty;
}
