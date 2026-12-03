import 'package:url_launcher/url_launcher.dart';

/// Résultat de la tentative d'ouverture d'une page de paiement.
enum CheckoutLaunchResult {
  launched,
  invalidUrl,
  launchFailed,
}

/// Fonction injectable pour permettre les tests sans ouvrir de navigateur.
typedef ExternalUrlLauncher = Future<bool> Function(
  Uri url, {
  LaunchMode mode,
});

/// Responsable de l'ouverture sécurisée des pages de paiement externes.
///
/// Cette classe ne connaît ni Supabase, ni les factures, ni le contrôleur
/// Escrow. Elle vérifie uniquement la destination et ouvre le navigateur.
class CheckoutLauncher {
  CheckoutLauncher({
    ExternalUrlLauncher? urlLauncher,
  }) : _urlLauncher = urlLauncher ?? launchUrl;

  static const String _allowedHost = 'checkout-v2.paxity.io';

  final ExternalUrlLauncher _urlLauncher;

  /// Vérifie puis ouvre une URL de paiement Paxity.
  ///
  /// Aucun nouvel appel de paiement n'est effectué en cas d'échec.
  Future<CheckoutLaunchResult> open(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());

    if (uri == null || !_isAllowedUri(uri)) {
      return CheckoutLaunchResult.invalidUrl;
    }

    try {
      final launched = await _urlLauncher(
        uri,
        mode: LaunchMode.externalApplication,
      );

      return launched
          ? CheckoutLaunchResult.launched
          : CheckoutLaunchResult.launchFailed;
    } catch (_) {
      return CheckoutLaunchResult.launchFailed;
    }
  }

  bool _isAllowedUri(Uri uri) {
    return uri.isAbsolute &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.toLowerCase() == _allowedHost &&
        uri.userInfo.isEmpty &&
        (!uri.hasPort || uri.port == 443);
  }
}
