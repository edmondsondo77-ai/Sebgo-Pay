import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/services/checkout_launcher.dart';

class FakeEscrowRepository implements EscrowRepository {
  static const token = '123e4567-e89b-12d3-a456-426614174000';

  int initiatePaymentCalls = 0;
  int getPublicEscrowCalls = 0;

  final List<String> loadedTokens = [];
  Object? loadError;
  Object? initiateError;

  String? submittedToken;
  String? submittedPhone;
  String? submittedCountry;
  String? submittedMethod;

  PaymentAttemptEntity attempt = const PaymentAttemptEntity(
    status: PaymentAttemptStatus.pending,
    reference: 'REF-ESCROW-001',
    paymentMethod: 'WAVE_SN',
    country: 'SN',
    message: 'Demande reçue, confirmation attendue.',
  );

  @override
  Future<PublicEscrowEntity> getPublicEscrow(String paymentToken) async {
    getPublicEscrowCalls++;
    loadedTokens.add(paymentToken);

    if (loadError != null) {
      throw loadError!;
    }

    return PublicEscrowEntity(
      id: 'escrow-1',
      paymentToken: paymentToken,
      amount: 12500,
      currency: 'XOF',
      status: EscrowStatus.pending,
      actionType: 'PAYMENT_LINK',
    );
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    initiatePaymentCalls++;
    submittedToken = paymentToken;
    submittedPhone = buyerPhone;
    submittedCountry = countryCode;
    submittedMethod = paymentMethod;

    if (initiateError != null) {
      throw initiateError!;
    }

    return attempt;
  }
}

EscrowPaymentController createController(FakeEscrowRepository repository) {
  return EscrowPaymentController(
    getPublicEscrow: GetPublicEscrow(repository),
    initiateEscrowPayment: InitiateEscrowPayment(repository),
  );
}

Future<void> pumpPaymentScreen(
  WidgetTester tester, {
  required EscrowPaymentController controller,
  CheckoutLauncher? checkoutLauncher,
  String token = FakeEscrowRepository.token,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: EscrowPaymentScreen(
        paymentToken: token,
        controller: controller,
        checkoutLauncher: checkoutLauncher,
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> selectSenegalAndWave(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButton<String>));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Sénégal').last);
  await tester.pumpAndSettle();

  expect(find.text('Wave Sénégal'), findsOneWidget);

  await tester.tap(find.text('Wave Sénégal'));
  await tester.pumpAndSettle();
}

Future<void> fillBuyerPhone(
  WidgetTester tester, [
  String phone = '+221770000000',
]) async {
  await tester.enterText(find.byType(TextField), phone);
  await tester.pump();
}

Future<void> tapSubmitPayment(WidgetTester tester) async {
  final buttonFinder = find.widgetWithText(
    ElevatedButton,
    'Valider le paiement (12500 XOF)',
  );

  await tester.ensureVisible(buttonFinder);
  await tester.pumpAndSettle();
  await tester.tap(buttonFinder);
  await tester.pumpAndSettle();
}

void main() {
  group('EscrowPaymentScreen', () {
    testWidgets('affiche la facture chargée et le moyen disponible',
        (tester) async {
      final repository = FakeEscrowRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);

      await pumpPaymentScreen(
        tester,
        controller: controller,
      );

      expect(find.text('12500'), findsOneWidget);
      expect(find.text('XOF'), findsOneWidget);
      expect(find.text('Orange Money Burkina Faso'), findsOneWidget);
      expect(find.text('Moov Money Burkina Faso'), findsOneWidget);
      expect(find.text('Telecel Money Burkina Faso'), findsOneWidget);
      expect(find.text('Wave Sénégal'), findsNothing);
    });

    testWidgets('propose les moyens burkinabè et transmet ORANGE_BF',
        (tester) async {
      final repository = FakeEscrowRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);

      await pumpPaymentScreen(
        tester,
        controller: controller,
      );

      expect(find.text('Orange Money Burkina Faso'), findsOneWidget);
      expect(find.text('Moov Money Burkina Faso'), findsOneWidget);
      expect(find.text('Telecel Money Burkina Faso'), findsOneWidget);

      await tester.tap(find.text('Orange Money Burkina Faso'));
      await tester.pumpAndSettle();

      await fillBuyerPhone(tester, '+22670000000');
      await tapSubmitPayment(tester);

      expect(repository.initiatePaymentCalls, 1);
      expect(repository.submittedCountry, 'BF');
      expect(repository.submittedMethod, 'ORANGE_BF');
      expect(repository.submittedPhone, '+22670000000');
    });
    testWidgets('affiche le statut pending après une initiation acceptée',
        (tester) async {
      final repository = FakeEscrowRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);

      await pumpPaymentScreen(
        tester,
        controller: controller,
      );

      await controller.submitPayment(
        paymentToken: FakeEscrowRepository.token,
        buyerPhone: '+221770000000',
        countryCode: 'SN',
        paymentMethod: 'WAVE_SN',
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Paiement en attente de confirmation'),
        findsOneWidget,
      );
      expect(find.text('Paiement confirmé'), findsNothing);
      expect(find.textContaining('REF-ESCROW-001'), findsOneWidget);
    });

    testWidgets(
        'désactive le bouton tant qu aucun moyen de paiement '
        'n est sélectionné', (tester) async {
      final repository = FakeEscrowRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);

      await pumpPaymentScreen(
        tester,
        controller: controller,
      );

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(
          ElevatedButton,
          'Valider le paiement (12500 XOF)',
        ),
      );

      expect(button.onPressed, isNull);
      expect(repository.initiatePaymentCalls, 0);
    });

    testWidgets('refuse la soumission si le téléphone est vide',
        (tester) async {
      final repository = FakeEscrowRepository();
      final controller = createController(repository);
      addTearDown(controller.dispose);

      await pumpPaymentScreen(
        tester,
        controller: controller,
      );

      await selectSenegalAndWave(tester);

      await tapSubmitPayment(tester);
      await tester.pump();

      expect(
        find.text('Veuillez saisir votre numéro de téléphone.'),
        findsOneWidget,
      );
      expect(repository.initiatePaymentCalls, 0);
    });

    testWidgets('transmet les informations saisies et ouvre le checkout',
        (tester) async {
      final repository = FakeEscrowRepository()
        ..attempt = const PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          reference: 'REF-REDIRECT-001',
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          redirectUrl: 'https://checkout-v2.paxity.io/pay/session123',
        );

      final controller = createController(repository);
      addTearDown(controller.dispose);

      var launchCalls = 0;
      Uri? openedUri;
      LaunchMode? openedMode;

      final launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          launchCalls++;
          openedUri = uri;
          openedMode = mode;
          return true;
        },
      );

      await pumpPaymentScreen(
        tester,
        controller: controller,
        checkoutLauncher: launcher,
      );

      await selectSenegalAndWave(tester);
      await fillBuyerPhone(tester, ' +221770000000 ');

      await tapSubmitPayment(tester);
      await tester.pumpAndSettle();

      expect(repository.initiatePaymentCalls, 1);
      expect(repository.submittedToken, FakeEscrowRepository.token);
      expect(repository.submittedPhone, '+221770000000');
      expect(repository.submittedCountry, 'SN');
      expect(repository.submittedMethod, 'WAVE_SN');

      expect(launchCalls, 1);
      expect(openedUri?.host, 'checkout-v2.paxity.io');
      expect(openedMode, LaunchMode.externalApplication);

      expect(
        find.textContaining('La page sécurisée est ouverte'),
        findsOneWidget,
      );
    });

    testWidgets(
        'affiche le message serveur sans ouvrir le navigateur '
        'si aucun lien de paiement n est fourni', (tester) async {
      final repository = FakeEscrowRepository()
        ..attempt = const PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          reference: 'REF-NO-URL',
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          message: 'Paiement transmis au prestataire.',
        );

      final controller = createController(repository);
      addTearDown(controller.dispose);

      var launchCalls = 0;

      final launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          launchCalls++;
          return true;
        },
      );

      await pumpPaymentScreen(
        tester,
        controller: controller,
        checkoutLauncher: launcher,
      );

      await selectSenegalAndWave(tester);
      await fillBuyerPhone(tester);

      await tapSubmitPayment(tester);
      await tester.pumpAndSettle();

      expect(repository.initiatePaymentCalls, 1);
      expect(launchCalls, 0);
      expect(
        find.text('Paiement transmis au prestataire.'),
        findsNWidgets(2),
      );
    });

    testWidgets('signale un lien invalide sans ouvrir le navigateur',
        (tester) async {
      final repository = FakeEscrowRepository()
        ..attempt = const PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          redirectUrl: 'https://evil.example/payment',
        );

      final controller = createController(repository);
      addTearDown(controller.dispose);

      var launchCalls = 0;

      final launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          launchCalls++;
          return true;
        },
      );

      await pumpPaymentScreen(
        tester,
        controller: controller,
        checkoutLauncher: launcher,
      );

      await selectSenegalAndWave(tester);
      await fillBuyerPhone(tester);

      await tapSubmitPayment(tester);
      await tester.pumpAndSettle();

      expect(repository.initiatePaymentCalls, 1);
      expect(launchCalls, 0);
      expect(
        find.textContaining('lien sécurisé reçu est invalide'),
        findsOneWidget,
      );
    });

    testWidgets('signale un échec d ouverture du checkout', (tester) async {
      final repository = FakeEscrowRepository()
        ..attempt = const PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          redirectUrl: 'https://checkout-v2.paxity.io/pay/session123',
        );

      final controller = createController(repository);
      addTearDown(controller.dispose);

      var launchCalls = 0;

      final launcher = CheckoutLauncher(
        urlLauncher: (
          Uri uri, {
          LaunchMode mode = LaunchMode.platformDefault,
        }) async {
          launchCalls++;
          return false;
        },
      );

      await pumpPaymentScreen(
        tester,
        controller: controller,
        checkoutLauncher: launcher,
      );

      await selectSenegalAndWave(tester);
      await fillBuyerPhone(tester);

      await tapSubmitPayment(tester);
      await tester.pumpAndSettle();

      expect(repository.initiatePaymentCalls, 1);
      expect(launchCalls, 1);
      expect(
        find.textContaining('la page de paiement n’a pas pu être ouverte'),
        findsOneWidget,
      );
    });

    testWidgets(
      'affiche une erreur de chargement puis recharge la facture',
      (tester) async {
        final repository = FakeEscrowRepository()
          ..loadError = Exception('Facture temporairement indisponible');

        final controller = createController(repository);
        addTearDown(controller.dispose);

        await pumpPaymentScreen(
          tester,
          controller: controller,
        );

        expect(
          find.textContaining('Facture temporairement indisponible'),
          findsOneWidget,
        );
        expect(find.text('Réessayer'), findsOneWidget);
        expect(repository.getPublicEscrowCalls, 1);

        repository.loadError = null;

        await tester.tap(find.text('Réessayer'));
        await tester.pumpAndSettle();

        expect(find.text('12500'), findsOneWidget);
        expect(repository.getPublicEscrowCalls, 2);
      },
    );

    testWidgets(
      'réinitialise le formulaire lorsque le contrôleur et le jeton changent',
      (tester) async {
        const newToken = '0123456789abcdef0123456789abcdef';

        final firstRepository = FakeEscrowRepository();
        final firstController = createController(firstRepository);

        final secondRepository = FakeEscrowRepository();
        final secondController = createController(secondRepository);
        addTearDown(secondController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              key: const ValueKey('escrow-screen'),
              paymentToken: FakeEscrowRepository.token,
              controller: firstController,
              ownsController: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await selectSenegalAndWave(tester);
        await fillBuyerPhone(tester);

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              key: const ValueKey('escrow-screen'),
              paymentToken: newToken,
              controller: secondController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(firstRepository.getPublicEscrowCalls, 1);
        expect(secondRepository.getPublicEscrowCalls, 1);
        expect(secondRepository.loadedTokens, [newToken]);

        final phoneField = tester.widget<TextField>(
          find.byType(TextField),
        );
        expect(phoneField.controller!.text, isEmpty);

        expect(
          find.text('Orange Money Burkina Faso'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'utilise le nouveau CheckoutLauncher après mise à jour du widget',
      (tester) async {
        final repository = FakeEscrowRepository()
          ..attempt = const PaymentAttemptEntity(
            status: PaymentAttemptStatus.pending,
            paymentMethod: 'WAVE_SN',
            country: 'SN',
            redirectUrl: 'https://checkout-v2.paxity.io/pay/session123',
          );

        final controller = createController(repository);
        addTearDown(controller.dispose);

        var firstLauncherCalls = 0;
        var secondLauncherCalls = 0;

        final firstLauncher = CheckoutLauncher(
          urlLauncher: (
            Uri uri, {
            LaunchMode mode = LaunchMode.platformDefault,
          }) async {
            firstLauncherCalls++;
            return true;
          },
        );

        final secondLauncher = CheckoutLauncher(
          urlLauncher: (
            Uri uri, {
            LaunchMode mode = LaunchMode.platformDefault,
          }) async {
            secondLauncherCalls++;
            return true;
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              key: const ValueKey('launcher-screen'),
              paymentToken: FakeEscrowRepository.token,
              controller: controller,
              checkoutLauncher: firstLauncher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              key: const ValueKey('launcher-screen'),
              paymentToken: FakeEscrowRepository.token,
              controller: controller,
              checkoutLauncher: secondLauncher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await selectSenegalAndWave(tester);
        await fillBuyerPhone(tester);
        await tapSubmitPayment(tester);

        expect(repository.initiatePaymentCalls, 1);
        expect(firstLauncherCalls, 0);
        expect(secondLauncherCalls, 1);
      },
    );

    testWidgets(
      'libère le contrôleur lorsque l écran en est propriétaire',
      (tester) async {
        final repository = FakeEscrowRepository();
        final controller = createController(repository);

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              paymentToken: FakeEscrowRepository.token,
              controller: controller,
              ownsController: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());

        expect(
          () => controller.addListener(() {}),
          throwsFlutterError,
        );
      },
    );

    testWidgets(
      'affiche une erreur lorsque l initiation du paiement échoue',
      (tester) async {
        final repository = FakeEscrowRepository()
          ..initiateError = Exception('Erreur de paiement simulée');

        final controller = createController(repository);
        addTearDown(controller.dispose);

        await pumpPaymentScreen(
          tester,
          controller: controller,
        );

        await selectSenegalAndWave(tester);
        await fillBuyerPhone(tester);
        await tapSubmitPayment(tester);

        expect(repository.initiatePaymentCalls, 1);

        expect(
          find.textContaining('Erreur de paiement simulée'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ne libère pas le contrôleur appartenant au parent',
      (tester) async {
        final repository = FakeEscrowRepository();
        final controller = createController(repository);

        await tester.pumpWidget(
          MaterialApp(
            home: EscrowPaymentScreen(
              paymentToken: FakeEscrowRepository.token,
              controller: controller,
              ownsController: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());

        void listener() {}

        // Le contrôleur doit encore accepter des listeners.
        controller.addListener(listener);
        controller.removeListener(listener);

        // Le test reste responsable de son nettoyage.
        controller.dispose();
      },
    );
  });
}
