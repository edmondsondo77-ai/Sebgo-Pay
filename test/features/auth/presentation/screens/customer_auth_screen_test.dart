import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/customer_auth_screen.dart';

class MockAuthSessionController extends Mock implements AuthSessionController {}

class MockCustomerController extends Mock implements CustomerController {}

void main() {
  late MockAuthSessionController auth;
  late MockCustomerController customer;
  late int refreshCount;
  late int merchantNavigationCount;

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool initialCustomerPinSetup = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerAuthScreen(
          authSessionController: auth,
          customerController: customer,
          initialCustomerPinSetup: initialCustomerPinSetup,
          onAccessRefreshRequested: () async {
            refreshCount++;
          },
          onMerchantLoginRequested: () {
            merchantNavigationCount++;
          },
        ),
      ),
    );
  }

  Future<void> reachOtp(
    WidgetTester tester, {
    bool signUp = false,
    bool initialCustomerPinSetup = false,
  }) async {
    when(
      () => auth.sendOtp(
        phone: '+22670000000',
        shouldCreateUser: signUp,
      ),
    ).thenAnswer((_) async {});

    await pumpScreen(
      tester,
      initialCustomerPinSetup: initialCustomerPinSetup,
    );

    await tester.enterText(
      find.byType(EditableText).first,
      '70000000',
    );

    if (!signUp && !initialCustomerPinSetup) {
      await tester.tap(find.text('Se connecter'));
      await tester.pump();
    }

    await tester.tap(find.text('Envoyer le code SMS'));
    await tester.pumpAndSettle();
  }

  void stubSuccessfulCustomerOtp({String token = '123456'}) {
    when(
      () => auth.verifyOtp(
        phone: '+22670000000',
        token: token,
      ),
    ).thenAnswer((_) async => true);

    when(
      () => auth.hasActiveSession(),
    ).thenAnswer((_) async => true);

    when(
      () => auth.getCurrentUserRole(),
    ).thenAnswer((_) async => 'customer');
  }

  Future<void> verifyCustomerOtp(
    WidgetTester tester, {
    String token = '123456',
  }) async {
    await tester.enterText(
      find.byType(EditableText).first,
      token,
    );

    await tester.tap(find.text('Valider le code OTP'));
    await tester.pumpAndSettle();
  }

  setUp(() {
    auth = MockAuthSessionController();
    customer = MockCustomerController();
    refreshCount = 0;
    merchantNavigationCount = 0;
  });

  group('CustomerAuthScreen - affichage et téléphone', () {
    testWidgets(
      'affiche le parcours client et le lien marchand',
      (tester) async {
        await pumpScreen(tester);

        expect(find.text('SebGo Pay'), findsOneWidget);
        expect(find.text('Envoyer le code SMS'), findsOneWidget);
        expect(
          find.text('Vous êtes marchand ? Accès marchand'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ne transmet pas un numéro invalide au contrôleur',
      (tester) async {
        await pumpScreen(tester);

        await tester.tap(find.text('Envoyer le code SMS'));
        await tester.pumpAndSettle();

        verifyNever(
          () => auth.sendOtp(
            phone: any(named: 'phone'),
            shouldCreateUser: any(named: 'shouldCreateUser'),
          ),
        );

        expect(
          find.textContaining('Numéro invalide pour Burkina Faso'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ouvre le parcours marchand via le callback',
      (tester) async {
        await pumpScreen(tester);

        await tester.tap(
          find.text('Vous êtes marchand ? Accès marchand'),
        );
        await tester.pump();

        expect(merchantNavigationCount, 1);
      },
    );

    testWidgets(
      'gere une exception pendant l envoi OTP',
      (tester) async {
        await pumpScreen(tester);

        await tester.tap(find.text('Se connecter'));
        await tester.pump();

        when(
          () => auth.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).thenThrow(Exception('Erreur envoi OTP'));

        await tester.enterText(
          find.byType(EditableText).first,
          '70000000',
        );

        await tester.tap(find.text('Envoyer le code SMS'));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text('Envoyer le code SMS'), findsOneWidget);
        expect(find.text('Valider le code OTP'), findsNothing);

        verify(
          () => auth.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).called(1);

        expect(refreshCount, 0);
      },
    );
    testWidgets(
      'envoie un OTP en mode création de compte',
      (tester) async {
        await reachOtp(tester, signUp: true);

        verify(
          () => auth.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: true,
          ),
        ).called(1);

        expect(find.text('Valider le code OTP'), findsOneWidget);
      },
    );
  });

  group('CustomerAuthScreen - vérification OTP', () {
    testWidgets(
      'gere une exception pendant la verification OTP',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenThrow(Exception('Erreur verification OTP'));

        await verifyCustomerOtp(tester);

        expect(find.byType(SnackBar), findsOneWidget);

        verifyNever(() => auth.hasActiveSession());
        verifyNever(() => auth.getCurrentUserRole());
        verifyNever(() => auth.hasAccountPinConfigured());

        expect(refreshCount, 0);
      },
    );
    testWidgets(
      'refuse un OTP vérifié lorsque la session est inactive',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(
          () => auth.hasActiveSession(),
        ).thenAnswer((_) async => false);

        await verifyCustomerOtp(tester);

        expect(
          find.textContaining('session est invalide'),
          findsOneWidget,
        );

        verifyNever(() => auth.getCurrentUserRole());

        verifyNever(
          () => auth.hasAccountPinConfigured(),
        );

        expect(refreshCount, 0);
      },
    );

    testWidgets(
      'refuse un utilisateur dont le rôle est absent',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(
          () => auth.hasActiveSession(),
        ).thenAnswer((_) async => true);

        when(
          () => auth.getCurrentUserRole(),
        ).thenAnswer((_) async => null);

        await verifyCustomerOtp(tester);

        expect(
          find.textContaining('Profil client introuvable'),
          findsOneWidget,
        );

        verifyNever(
          () => auth.hasAccountPinConfigured(),
        );

        expect(refreshCount, 0);
      },
    );
    testWidgets(
      'refuse un OTP qui ne contient pas six chiffres',
      (tester) async {
        await reachOtp(tester);

        await tester.enterText(
          find.byType(EditableText).first,
          '123',
        );

        await tester.tap(find.text('Valider le code OTP'));
        await tester.pump();

        verifyNever(
          () => auth.verifyOtp(
            phone: any(named: 'phone'),
            token: any(named: 'token'),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.textContaining('6 chiffres'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'refuse un OTP invalide',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '000000',
          ),
        ).thenAnswer((_) async => false);

        await verifyCustomerOtp(tester, token: '000000');

        expect(find.textContaining('incorrect'), findsOneWidget);
        verifyNever(() => auth.hasActiveSession());
      },
    );

    testWidgets(
      'refuse un compte marchand dans le parcours client et ferme sa session',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(
          () => auth.hasActiveSession(),
        ).thenAnswer((_) async => true);

        when(
          () => auth.getCurrentUserRole(),
        ).thenAnswer((_) async => 'merchant');

        when(
          () => auth.signOut(),
        ).thenAnswer((_) async {});

        await verifyCustomerOtp(tester);

        expect(
          find.textContaining('compte marchand'),
          findsOneWidget,
        );
        expect(refreshCount, 0);

        verify(() => auth.signOut()).called(1);
        verifyNever(() => auth.hasAccountPinConfigured());
        verifyNever(() => customer.getCurrentCustomerProfile());
      },
    );

    testWidgets(
      'refuse un compte marchand lorsque la déconnexion échoue',
      (tester) async {
        await reachOtp(tester);

        when(
          () => auth.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(
          () => auth.hasActiveSession(),
        ).thenAnswer((_) async => true);

        when(
          () => auth.getCurrentUserRole(),
        ).thenAnswer((_) async => 'merchant');

        when(
          () => auth.signOut(),
        ).thenThrow(Exception('Erreur de déconnexion simulée'));

        await verifyCustomerOtp(tester);

        expect(
          find.textContaining('compte marchand'),
          findsOneWidget,
        );
        expect(refreshCount, 0);
        expect(merchantNavigationCount, 0);

        verify(() => auth.signOut()).called(1);
        verifyNever(() => auth.hasAccountPinConfigured());
        verifyNever(() => customer.getCurrentCustomerProfile());
      },
    );
    testWidgets(
      'un client déjà muni de PIN actualise les accès',
      (tester) async {
        await reachOtp(tester);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => true);

        await verifyCustomerOtp(tester);

        expect(refreshCount, 1);
        expect(merchantNavigationCount, 0);

        verify(
          () => auth.hasAccountPinConfigured(),
        ).called(1);

        verifyNever(
          () => customer.getCurrentCustomerProfile(),
        );
      },
    );

    testWidgets(
      'un client existant sans PIN conserve son profil',
      (tester) async {
        await reachOtp(tester);

        const profile = CustomerProfile(
          fullName: 'Awa Traoré',
          countryCode: 'BF',
          currency: 'XOF',
        );

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        await verifyCustomerOtp(tester);

        expect(
          find.text('Configurer mon PIN client'),
          findsOneWidget,
        );

        verify(
          () => customer.getCurrentCustomerProfile(),
        ).called(1);

        expect(refreshCount, 0);
      },
    );
  });

  group('CustomerAuthScreen - configuration du PIN', () {
    testWidgets(
      'un client existant configure son PIN sans modifier son profil',
      (tester) async {
        await reachOtp(tester);

        const profile = CustomerProfile(
          fullName: 'Awa Traoré',
          countryCode: 'BF',
          currency: 'XOF',
        );

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        when(
          () => customer.completeCustomerRegistration(
            fullName: 'Awa Traoré',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '4826',
          ),
        ).thenAnswer((_) async {});

        await verifyCustomerOtp(tester);

        await tester.enterText(
          find.byType(EditableText).last,
          '4826',
        );

        await tester.tap(find.text('Configurer mon PIN'));
        await tester.pumpAndSettle();

        verify(
          () => auth.hasActiveSession(),
        ).called(2);

        verify(
          () => customer.completeCustomerRegistration(
            fullName: 'Awa Traoré',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '4826',
          ),
        ).called(1);

        expect(refreshCount, 1);
      },
    );

    testWidgets(
      'un nouveau client complète son identité et crée son compte',
      (tester) async {
        await reachOtp(tester, signUp: true);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => null);

        when(
          () => customer.completeCustomerRegistration(
            fullName: 'SONDO Edmond',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '1234',
          ),
        ).thenAnswer((_) async {});

        await verifyCustomerOtp(tester);

        expect(find.text('Nom'), findsOneWidget);
        expect(find.text('Prénom(s)'), findsOneWidget);

        await tester.enterText(
          find.byType(EditableText).first,
          'Sondo',
        );

        await tester.enterText(
          find.byType(EditableText).last,
          'Edmond',
        );

        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();

        expect(
          find.text('Créer mon PIN SebGo Pay'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byType(EditableText).last,
          '1234',
        );

        await tester.tap(find.text('Créer mon compte'));
        await tester.pumpAndSettle();

        verify(
          () => customer.completeCustomerRegistration(
            fullName: 'SONDO Edmond',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '1234',
          ),
        ).called(1);

        expect(refreshCount, 1);
      },
    );

    testWidgets(
      'refuse un PIN qui ne contient pas quatre chiffres',
      (tester) async {
        await reachOtp(tester);

        const profile = CustomerProfile(
          fullName: 'Awa Traoré',
          countryCode: 'BF',
          currency: 'XOF',
        );

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        await verifyCustomerOtp(tester);

        await tester.enterText(
          find.byType(EditableText).last,
          '123',
        );

        await tester.tap(find.text('Configurer mon PIN'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('exactement 4 chiffres'),
          findsOneWidget,
        );

        verifyNever(
          () => customer.completeCustomerRegistration(
            fullName: any(named: 'fullName'),
            countryCode: any(named: 'countryCode'),
            currency: any(named: 'currency'),
            pin: any(named: 'pin'),
          ),
        );

        expect(refreshCount, 0);
      },
    );

    testWidgets(
      'gere un echec de configuration du PIN',
      (tester) async {
        await reachOtp(tester);

        const profile = CustomerProfile(
          fullName: 'Awa Traore',
          countryCode: 'BF',
          currency: 'XOF',
        );

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        when(
          () => customer.completeCustomerRegistration(
            fullName: 'Awa Traore',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '4826',
          ),
        ).thenThrow(Exception('Erreur configuration PIN'));

        await verifyCustomerOtp(tester);

        await tester.enterText(
          find.byType(EditableText).last,
          '4826',
        );

        await tester.tap(find.text('Configurer mon PIN'));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text('Configurer mon PIN'), findsOneWidget);

        verify(
          () => customer.completeCustomerRegistration(
            fullName: 'Awa Traore',
            countryCode: 'BF',
            currency: 'XOF',
            pin: '4826',
          ),
        ).called(1);

        expect(refreshCount, 0);
      },
    );
    testWidgets(
      'revient au telephone lorsque la session expire pendant la configuration PIN',
      (tester) async {
        await reachOtp(tester);

        const profile = CustomerProfile(
          fullName: 'Awa Traore',
          countryCode: 'BF',
          currency: 'XOF',
        );

        stubSuccessfulCustomerOtp();

        var sessionChecks = 0;

        when(
          () => auth.hasActiveSession(),
        ).thenAnswer((_) async {
          sessionChecks++;
          return sessionChecks == 1;
        });

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        await verifyCustomerOtp(tester);

        await tester.enterText(
          find.byType(EditableText).last,
          '4826',
        );

        await tester.tap(find.text('Configurer mon PIN'));
        await tester.pumpAndSettle();

        expect(sessionChecks, 2);
        expect(find.text('Envoyer le code SMS'), findsOneWidget);
        expect(find.text('Configurer mon PIN'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);

        verifyNever(
          () => customer.completeCustomerRegistration(
            fullName: any(named: 'fullName'),
            countryCode: any(named: 'countryCode'),
            currency: any(named: 'currency'),
            pin: any(named: 'pin'),
          ),
        );

        expect(refreshCount, 0);
      },
    );
    testWidgets(
      'le mode initial PIN vérifie le numéro par OTP',
      (tester) async {
        await reachOtp(
          tester,
          initialCustomerPinSetup: true,
        );

        expect(
          find.text('Valider le code OTP'),
          findsOneWidget,
        );

        verify(
          () => auth.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).called(1);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => const CustomerProfile(
              fullName: 'Awa Traoré',
              countryCode: 'BF',
              currency: 'XOF',
            ));

        await verifyCustomerOtp(tester);

        expect(
          find.text('Configurer mon PIN client'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'le changement de pays met a jour indicatif et numero',
      (tester) async {
        await pumpScreen(tester);

        await tester.enterText(
          find.byType(EditableText).first,
          '70000000',
        );

        await tester.tap(find.text('+226'));
        await tester.pumpAndSettle();

        expect(find.text('Sélectionnez votre pays'), findsOneWidget);

        await tester.tap(find.text('+225'));
        await tester.pumpAndSettle();

        expect(find.text('+225'), findsOneWidget);

        final phoneField = tester.widget<TextField>(
          find.byType(TextField).first,
        );

        expect(phoneField.controller!.text, isEmpty);
        expect(phoneField.maxLength, 10);
      },
    );

    testWidgets(
      'revient du OTP vers le telephone',
      (tester) async {
        await reachOtp(tester);

        await tester.enterText(
          find.byType(EditableText).first,
          '123456',
        );

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        expect(find.text('Envoyer le code SMS'), findsOneWidget);
        expect(find.text('Valider le code OTP'), findsNothing);

        final phoneField = tester.widget<TextField>(
          find.byType(TextField).first,
        );

        expect(phoneField.controller!.text, '70000000');
      },
    );

    testWidgets(
      'revient de identite vers OTP',
      (tester) async {
        await reachOtp(tester, signUp: true);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => null);

        await verifyCustomerOtp(tester);

        expect(find.text('Votre identité'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        expect(find.text('Valider le code OTP'), findsOneWidget);
      },
    );

    testWidgets(
      'un client existant revient du PIN vers OTP',
      (tester) async {
        await reachOtp(tester);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer(
          (_) async => const CustomerProfile(
            fullName: 'Awa Traore',
            countryCode: 'BF',
            currency: 'XOF',
          ),
        );

        await verifyCustomerOtp(tester);

        expect(find.text('Configurer mon PIN client'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        expect(find.text('Valider le code OTP'), findsOneWidget);
      },
    );

    testWidgets(
      'un nouveau client revient du PIN vers identite',
      (tester) async {
        await reachOtp(tester, signUp: true);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => null);

        await verifyCustomerOtp(tester);

        await tester.enterText(
          find.byType(EditableText).first,
          'Sondo',
        );

        await tester.enterText(
          find.byType(EditableText).last,
          'Edmond',
        );

        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();

        expect(find.text('Créer mon PIN SebGo Pay'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pumpAndSettle();

        expect(find.text('Votre identité'), findsOneWidget);
      },
    );

    testWidgets(
      'refuse de continuer sans nom ou prenom',
      (tester) async {
        await reachOtp(tester, signUp: true);

        stubSuccessfulCustomerOtp();

        when(
          () => auth.hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        when(
          () => customer.getCurrentCustomerProfile(),
        ).thenAnswer((_) async => null);

        await verifyCustomerOtp(tester);

        expect(find.text('Votre identité'), findsOneWidget);

        // Premier cas : les deux champs sont vides.
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text('Votre identité'), findsOneWidget);

        // Deuxième cas : nom renseigné, prénom absent.
        await tester.enterText(
          find.byType(EditableText).first,
          'Sondo',
        );

        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();

        expect(find.text('Votre identité'), findsOneWidget);

        verifyNever(
          () => customer.completeCustomerRegistration(
            fullName: any(named: 'fullName'),
            countryCode: any(named: 'countryCode'),
            currency: any(named: 'currency'),
            pin: any(named: 'pin'),
          ),
        );
      },
    );
  });
}
