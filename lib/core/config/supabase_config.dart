import 'package:supabase_flutter/supabase_flutter.dart';

/// Environnements disponibles pour SebGo Pay.
///
/// APP_ENV accepte : current, local, staging ou production.
///
/// current conserve temporairement le projet Supabase déjà configuré.
enum AppEnvironment {
  current,
  local,
  staging,
  production,
}

class SupabaseConfig {
  SupabaseConfig._();

  static const String _environmentName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'current',
  );

  static const String _currentUrl = "https://ectruwhkrwnnzmpnyiue.supabase.co";
  static const String _currentPublishableKey =
      "sb_publishable_F1-nihDsVcCYFLfPcjImog_zXldZjew";

  static const String _localUrl = String.fromEnvironment(
    'SUPABASE_LOCAL_URL',
    defaultValue: 'http://127.0.0.1:54321',
  );

  static const String _localKey = String.fromEnvironment(
    'SUPABASE_LOCAL_PUBLISHABLE_KEY',
  );

  static const String _stagingUrl = String.fromEnvironment(
    'SUPABASE_STAGING_URL',
  );

  static const String _stagingKey = String.fromEnvironment(
    'SUPABASE_STAGING_PUBLISHABLE_KEY',
  );

  static const String _productionUrl = String.fromEnvironment(
    'SUPABASE_PRODUCTION_URL',
  );

  static const String _productionKey = String.fromEnvironment(
    'SUPABASE_PRODUCTION_PUBLISHABLE_KEY',
  );

  static AppEnvironment get environment {
    switch (_environmentName.trim().toLowerCase()) {
      case 'current':
        return AppEnvironment.current;
      case 'local':
        return AppEnvironment.local;
      case 'staging':
        return AppEnvironment.staging;
      case 'production':
        return AppEnvironment.production;
      default:
        throw StateError(
          'APP_ENV invalide : $_environmentName. '
          'Valeurs autorisées : current, local, staging, production.',
        );
    }
  }

  static String get url {
    switch (environment) {
      case AppEnvironment.current:
        return _currentUrl;
      case AppEnvironment.local:
        return _requiredValue(_localUrl, 'SUPABASE_LOCAL_URL');
      case AppEnvironment.staging:
        return _requiredValue(_stagingUrl, 'SUPABASE_STAGING_URL');
      case AppEnvironment.production:
        return _requiredValue(_productionUrl, 'SUPABASE_PRODUCTION_URL');
    }
  }

  static String get publishableKey {
    switch (environment) {
      case AppEnvironment.current:
        return _currentPublishableKey;
      case AppEnvironment.local:
        return _requiredValue(
          _localKey,
          'SUPABASE_LOCAL_PUBLISHABLE_KEY',
        );
      case AppEnvironment.staging:
        return _requiredValue(
          _stagingKey,
          'SUPABASE_STAGING_PUBLISHABLE_KEY',
        );
      case AppEnvironment.production:
        return _requiredValue(
          _productionKey,
          'SUPABASE_PRODUCTION_PUBLISHABLE_KEY',
        );
    }
  }

  static String _requiredValue(String value, String variableName) {
    if (value.trim().isEmpty) {
      throw StateError(
        'Configuration manquante : $variableName. '
        'Utilise --dart-define pour la renseigner.',
      );
    }

    return value;
  }

  static Future<void> initialize() async {
    final configuredUrl = url;
    final configuredKey = publishableKey;
    final parsedUrl = Uri.tryParse(configuredUrl);

    if (parsedUrl == null ||
        parsedUrl.host.isEmpty ||
        !['http', 'https'].contains(parsedUrl.scheme)) {
      throw StateError('URL Supabase invalide pour $_environmentName.');
    }

    if (parsedUrl.scheme != 'https' && environment != AppEnvironment.local) {
      throw StateError(
        'Une URL HTTPS est obligatoire hors environnement local.',
      );
    }

    await Supabase.initialize(
      url: configuredUrl,
      publishableKey: configuredKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
