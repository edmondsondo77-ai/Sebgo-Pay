import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sebgo_pay/features/escrow/presentation/services/checkout_launcher.dart';

void main() {
  group('CheckoutLauncher', () {
    late CheckoutLauncher launcher;

    Uri? openedUri;
    LaunchMode? openedMode;
    bool shouldLaunchSucceed = true;
    int launchCalls = 0;

    setUp(() {
      openedUri = null;
      openedMode = null;
      shouldLaunchSucceed = true;
      launchCalls = 0;

      launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          launchCalls++;
          openedUri = uri;
          openedMode = mode;
          return shouldLaunchSucceed;
        },
      );
    });

    test('ouvre une URL HTTPS Paxity autorisée', () async {
      const url = 'https://checkout-v2.paxity.io/pay/session123';

      final result = await launcher.open(url);

      expect(result, CheckoutLaunchResult.launched);
      expect(openedUri?.host, 'checkout-v2.paxity.io');
      expect(openedMode, LaunchMode.externalApplication);
      expect(launchCalls, 1);
    });

    test('refuse une URL HTTP', () async {
      final result = await launcher.open(
        'http://checkout-v2.paxity.io/pay/session123',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse un domaine non autorisé', () async {
      final result = await launcher.open(
        'https://evil.com/payment',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse un sous-domaine non autorisé', () async {
      final result = await launcher.open(
        'https://fake.checkout-v2.paxity.io/payment',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse une URL avec un domaine trompeur', () async {
      final result = await launcher.open(
        'https://checkout-v2.paxity.io.evil.com/payment',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse les identifiants intégrés dans une URL', () async {
      final result = await launcher.open(
        'https://user:password@checkout-v2.paxity.io/payment',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse un port non standard', () async {
      final result = await launcher.open(
        'https://checkout-v2.paxity.io:8443/payment',
      );

      expect(result, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('refuse une URL vide ou invalide', () async {
      final emptyResult = await launcher.open('');
      final invalidResult = await launcher.open('not-a-valid-url');

      expect(emptyResult, CheckoutLaunchResult.invalidUrl);
      expect(invalidResult, CheckoutLaunchResult.invalidUrl);
      expect(launchCalls, 0);
    });

    test('retourne launchFailed si le navigateur refuse ouverture', () async {
      shouldLaunchSucceed = false;

      final result = await launcher.open(
        'https://checkout-v2.paxity.io/pay/session123',
      );

      expect(result, CheckoutLaunchResult.launchFailed);
      expect(launchCalls, 1);
    });

    test('retourne launchFailed si le lanceur déclenche une exception',
        () async {
      launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          throw Exception('Browser unavailable');
        },
      );

      final result = await launcher.open(
        'https://checkout-v2.paxity.io/pay/session123',
      );

      expect(result, CheckoutLaunchResult.launchFailed);
    });
  });
}
