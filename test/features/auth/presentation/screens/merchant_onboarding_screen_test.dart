import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/merchant_onboarding_screen.dart';

class MockAuthSessionController extends Mock implements AuthSessionController {}

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

void main() {
  late MockAuthSessionController auth;
  late MockMerchantOnboardingController merchant;
  late int refreshCount;

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MerchantOnboardingScreen(
          authSessionController: auth,
          merchantController: merchant,
          onAccessRefreshRequested: () async {
            refreshCount++;
          },
        ),
      ),
    );
  }

  setUp(() {
    auth = MockAuthSessionController();
    merchant = MockMerchantOnboardingController();
    refreshCount = 0;
  });

  group('MerchantOnboardingScreen - accès téléphone', () {
    testWidgets('affiche uniquement le parcours marchand', (tester) async {
      await pumpScreen(tester);

      expect(find.text('Accès marchand'), findsOneWidget);
      expect(find.text('Recevoir mon code SMS'), findsOneWidget);
      expect(find.text('SebGo Pay — Marchand'), findsOneWidget);
      expect(find.text('Créer un compte client'), findsNothing);
    });

    testWidgets('refuse un numéro invalide sans envoyer de OTP',
        (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();

      verifyNever(
        () => auth.sendOtp(
          phone: any(named: 'phone'),
          shouldCreateUser: any(named: 'shouldCreateUser'),
        ),
      );
      expect(find.textContaining('Numéro invalide'), findsOneWidget);
    });
    testWidgets('affiche une erreur si l’envoi du code SMS échoue',
        (tester) async {
      when(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).thenAnswer((_) async => throw Exception('Erreur réseau'));

      await pumpScreen(tester);
      await tester.enterText(find.byType(EditableText).first, '70000000');

      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("Impossible d'envoyer le code SMS"),
        findsOneWidget,
      );

      expect(find.text('Accès marchand'), findsOneWidget);
      expect(find.text('Valider le code OTP'), findsNothing);

      verify(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).called(1);
    });

    testWidgets(
        'le changement de pays efface le téléphone et l’opérateur détecté',
        (tester) async {
      await pumpScreen(tester);

      // Saisir un préfixe Orange BF pour afficher l'opérateur détecté.
      await tester.enterText(find.byType(EditableText).first, '07000000');
      await tester.pump();

      expect(find.text('Opérateur détecté : Orange Money'), findsOneWidget);

      // Ouvrir le sélecteur depuis le drapeau du pays courant.
      await tester.tap(find.text('🇧🇫'));
      await tester.pumpAndSettle();

      expect(find.text("Côte d'Ivoire"), findsOneWidget);
      await tester.tap(find.text("Côte d'Ivoire"));
      await tester.pumpAndSettle();

      // Le numéro et l'opérateur de l'ancien pays ne doivent plus apparaître.
      expect(find.text('Opérateur détecté : Orange Money'), findsNothing);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .controller
            .text,
        isEmpty,
      );
      expect(find.text('+225'), findsOneWidget);
      verifyNever(
        () => auth.sendOtp(
          phone: any(named: 'phone'),
          shouldCreateUser: any(named: 'shouldCreateUser'),
        ),
      );
    });

    testWidgets('envoie toujours le OTP avec createUser false', (tester) async {
      when(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester);
      await tester.enterText(find.byType(EditableText).first, '70000000');
      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();

      verify(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).called(1);
      expect(find.text('Valider le code OTP'), findsOneWidget);
    });

    testWidgets('détecte Orange Money pour un préfixe Orange BF',
        (tester) async {
      await pumpScreen(tester);

      await tester.enterText(find.byType(EditableText).first, '07000000');
      await tester.pump();

      expect(find.text('Opérateur détecté : Orange Money'), findsOneWidget);
    });
  });

  group('MerchantOnboardingScreen - rôle après OTP', () {
    Future<void> reachOtp(WidgetTester tester) async {
      when(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester);
      await tester.enterText(find.byType(EditableText).first, '70000000');
      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();
    }

    testWidgets('revient à la saisie du téléphone et efface le code OTP',
        (tester) async {
      await reachOtp(tester);

      await tester.enterText(find.byType(EditableText).first, '123456');

      await tester.tap(find.byTooltip('Étape précédente'));
      await tester.pumpAndSettle();

      expect(find.text('Accès marchand'), findsOneWidget);
      expect(find.text('Valider le code OTP'), findsNothing);

      verifyNever(() => auth.verifyOtp(
            phone: any(named: 'phone'),
            token: any(named: 'token'),
          ));
    });
    testWidgets('refuse un code OTP incorrect', (tester) async {
      await reachOtp(tester);

      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '000000'),
      ).thenAnswer((_) async => false);

      await tester.enterText(find.byType(EditableText).first, '000000');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      expect(find.textContaining('incorrect'), findsOneWidget);
      verifyNever(() => auth.getCurrentUserRole());
    });

    testWidgets('refuse un OTP qui ne contient pas exactement 6 chiffres',
        (tester) async {
      await reachOtp(tester);

      await tester.enterText(find.byType(EditableText).first, '12345');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      expect(
        find.text('Veuillez saisir le code SMS à 6 chiffres.'),
        findsOneWidget,
      );
      verifyNever(
        () => auth.verifyOtp(
          phone: any(named: 'phone'),
          token: any(named: 'token'),
        ),
      );
      expect(find.text('Valider le code OTP'), findsOneWidget);
    });

    testWidgets('renvoie le code SMS sans quitter la vérification OTP',
        (tester) async {
      await reachOtp(tester);

      await tester.tap(find.text('Renvoyer le code SMS'));
      await tester.pumpAndSettle();

      verify(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).called(2);

      expect(find.text('Valider le code OTP'), findsOneWidget);
      expect(find.text('Accès marchand'), findsNothing);
    });
    testWidgets('ne poursuit pas si la session est inactive après OTP',
        (tester) async {
      await reachOtp(tester);

      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '123456'),
      ).thenAnswer((_) async => true);
      when(() => auth.hasActiveSession()).thenAnswer((_) async => false);

      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      verifyNever(() => auth.getCurrentUserRole());
      expect(find.text('Valider le code OTP'), findsOneWidget);
      expect(find.text('Sécurité de votre compte'), findsNothing);
    });
    testWidgets('déconnecte un client qui tente le parcours marchand',
        (tester) async {
      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '123456'),
      ).thenAnswer((_) async => true);
      when(() => auth.hasActiveSession()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => 'customer');
      when(() => auth.signOut()).thenAnswer((_) async {});

      await reachOtp(tester);
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      expect(find.textContaining('compte client'), findsOneWidget);
      verify(() => auth.signOut()).called(1);
      verifyNever(() => merchant.verifyAccountPin(pin: any(named: 'pin')));
      expect(refreshCount, 0);
    });

    testWidgets('un rôle inconnu est refusé et la session est fermée',
        (tester) async {
      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '123456'),
      ).thenAnswer((_) async => true);
      when(() => auth.hasActiveSession()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => null);
      when(() => auth.signOut()).thenAnswer((_) async {});

      await reachOtp(tester);
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      verify(() => auth.signOut()).called(1);
      expect(find.text('Accès marchand'), findsOneWidget);
    });

    testWidgets('un marchand autorisé passe à la vérification du PIN',
        (tester) async {
      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '123456'),
      ).thenAnswer((_) async => true);
      when(() => auth.hasActiveSession()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => 'merchant');

      await reachOtp(tester);
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Sécurité de votre compte'), findsOneWidget);
      expect(
        find.text('Accéder à mon espace marchand'),
        findsOneWidget,
      );
    });
    testWidgets('gère une exception pendant la vérification OTP',
        (tester) async {
      await reachOtp(tester);

      when(
        () => auth.verifyOtp(
          phone: '+22670000000',
          token: '123456',
        ),
      ).thenAnswer((_) async => throw Exception('Erreur réseau'));

      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Valider le code OTP'), findsOneWidget);
      expect(find.text('Sécurité de votre compte'), findsNothing);

      verifyNever(() => auth.getCurrentUserRole());
    });
    testWidgets('gère une exception lors de la déconnexion d’un compte client',
        (tester) async {
      when(
        () => auth.verifyOtp(
          phone: '+22670000000',
          token: '123456',
        ),
      ).thenAnswer((_) async => true);

      when(() => auth.hasActiveSession()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => 'customer');
      when(() => auth.signOut())
          .thenAnswer((_) async => throw Exception('Erreur de déconnexion'));

      await reachOtp(tester);

      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();

      verify(() => auth.signOut()).called(1);
      verifyNever(() => merchant.verifyAccountPin(pin: any(named: 'pin')));

      expect(find.text('Valider le code OTP'), findsOneWidget);
      expect(find.text('Sécurité de votre compte'), findsNothing);
    });
    testWidgets('efface le code OTP après retour à la saisie du téléphone',
        (tester) async {
      await reachOtp(tester);

      await tester.enterText(find.byType(EditableText).first, '123456');

      await tester.tap(find.byTooltip('Étape précédente'));
      await tester.pumpAndSettle();

      // Le numéro de téléphone doit être conservé.
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .controller
            .text,
        '70000000',
      );

      // On retourne à l'étape OTP pour vérifier que l'ancien code a disparu.
      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();

      expect(find.text('Valider le code OTP'), findsOneWidget);

      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .controller
            .text,
        isEmpty,
      );
    });
  });

  group('MerchantOnboardingScreen - PIN marchand', () {
    Future<void> reachPin(WidgetTester tester) async {
      when(
        () => auth.sendOtp(
          phone: '+22670000000',
          shouldCreateUser: false,
        ),
      ).thenAnswer((_) async {});
      when(
        () => auth.verifyOtp(phone: '+22670000000', token: '123456'),
      ).thenAnswer((_) async => true);
      when(() => auth.hasActiveSession()).thenAnswer((_) async => true);
      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => 'merchant');

      await pumpScreen(tester);
      await tester.enterText(find.byType(EditableText).first, '70000000');
      await tester.tap(find.text('Recevoir mon code SMS'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.tap(find.text('Valider le code OTP'));
      await tester.pumpAndSettle();
    }

    testWidgets('refuse un PIN de moins de quatre chiffres', (tester) async {
      await reachPin(tester);

      await tester.enterText(find.byType(EditableText).first, '123');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pump();

      verifyNever(() => merchant.verifyAccountPin(pin: any(named: 'pin')));
      expect(
        find.text('Votre PIN doit contenir exactement 4 chiffres.'),
        findsOneWidget,
      );
    });

    testWidgets('refuse un PIN marchand incorrect', (tester) async {
      await reachPin(tester);

      when(() => merchant.verifyAccountPin(pin: '0000'))
          .thenAnswer((_) async => false);

      await tester.enterText(find.byType(EditableText).first, '0000');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      expect(find.textContaining('PIN incorrect'), findsOneWidget);
      expect(refreshCount, 0);
    });
    testWidgets('revient à la vérification OTP et efface le PIN',
        (tester) async {
      await reachPin(tester);

      await tester.enterText(find.byType(EditableText).first, '4826');

      await tester.tap(find.byTooltip('Étape précédente'));
      await tester.pumpAndSettle();

      expect(find.text('Valider le code OTP'), findsOneWidget);
      expect(
        find.text('Sécurité de votre compte'),
        findsNothing,
      );

      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .controller
            .text,
        isEmpty,
      );

      verifyNever(() => merchant.verifyAccountPin(pin: '4826'));
    });
    testWidgets('réinitialise le parcours si la session a expiré avant le PIN',
        (tester) async {
      await reachPin(tester);

      when(() => auth.hasActiveSession()).thenAnswer((_) async => false);

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      expect(find.text('Accès marchand'), findsOneWidget);
      verifyNever(() => merchant.verifyAccountPin(pin: any(named: 'pin')));
      expect(refreshCount, 0);
    });

    testWidgets('gère une exception pendant la vérification du PIN',
        (tester) async {
      await reachPin(tester);

      when(() => merchant.verifyAccountPin(pin: '4826'))
          .thenAnswer((_) async => throw Exception('Erreur de vérification'));

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      expect(find.text('Sécurité de votre compte'), findsOneWidget);
      expect(refreshCount, 0);
    });
    testWidgets('réactualise les accès après validation du PIN',
        (tester) async {
      await reachPin(tester);

      when(() => merchant.verifyAccountPin(pin: '4826'))
          .thenAnswer((_) async => true);

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      verify(() => merchant.verifyAccountPin(pin: '4826')).called(1);
      expect(refreshCount, 1);
      expect(find.textContaining('Authentification marchand réussie'),
          findsOneWidget);
    });
    testWidgets(
      'déconnecte et réinitialise le parcours si le rôle marchand est perdu',
      (tester) async {
        await reachPin(tester);

        // Simule un changement de rôle pendant que l'écran PIN est affiché.
        when(() => auth.getCurrentUserRole())
            .thenAnswer((_) async => 'customer');
        when(() => auth.signOut()).thenAnswer((_) async {});

        await tester.enterText(find.byType(EditableText).first, '4826');
        await tester.tap(find.text('Accéder à mon espace marchand'));
        await tester.pumpAndSettle();

        verify(() => auth.signOut()).called(1);
        verifyNever(
          () => merchant.verifyAccountPin(pin: any(named: 'pin')),
        );

        expect(find.text('Accès marchand'), findsOneWidget);
        expect(find.text('Sécurité de votre compte'), findsNothing);
        expect(refreshCount, 0);

        // Le champ PIN ne doit plus être présent après la réinitialisation.
        expect(find.byType(EditableText), findsOneWidget);
        expect(find.byType(EditableText).first, findsOneWidget);
        expect(
            tester
                .widget<EditableText>(find.byType(EditableText).first)
                .controller
                .text,
            isEmpty);
      },
    );
    testWidgets('recontrôle le rôle avant la vérification du PIN',
        (tester) async {
      await reachPin(tester);

      when(() => auth.getCurrentUserRole()).thenAnswer((_) async => 'customer');
      when(() => auth.signOut()).thenAnswer((_) async {});

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      verify(() => auth.signOut()).called(1);
      verifyNever(() => merchant.verifyAccountPin(pin: any(named: 'pin')));
      expect(refreshCount, 0);
    });
    testWidgets('ne vérifie pas le rôle si la session a expiré avant le PIN',
        (tester) async {
      await reachPin(tester);

      // Efface uniquement l'historique des appels précédents.
      clearInteractions(auth);
      clearInteractions(merchant);

      // Simule l'expiration de la session avant la vérification du PIN.
      when(() => auth.hasActiveSession()).thenAnswer((_) async => false);

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      verify(() => auth.hasActiveSession()).called(1);
      verifyNever(() => auth.getCurrentUserRole());

      verifyNever(
        () => merchant.verifyAccountPin(pin: any(named: 'pin')),
      );

      expect(find.text('Accès marchand'), findsOneWidget);
      expect(find.text('Sécurité de votre compte'), findsNothing);
      expect(refreshCount, 0);
    });
    testWidgets(
        'gère une exception lors du contrôle de la session avant le PIN',
        (tester) async {
      await reachPin(tester);

      clearInteractions(auth);
      clearInteractions(merchant);

      when(() => auth.hasActiveSession())
          .thenAnswer((_) async => throw Exception('Erreur de session'));

      await tester.enterText(find.byType(EditableText).first, '4826');
      await tester.tap(find.text('Accéder à mon espace marchand'));
      await tester.pumpAndSettle();

      verify(() => auth.hasActiveSession()).called(1);

      verifyNever(() => auth.getCurrentUserRole());
      verifyNever(
        () => merchant.verifyAccountPin(pin: any(named: 'pin')),
      );

      expect(find.text('Sécurité de votre compte'), findsOneWidget);
      expect(refreshCount, 0);
    });
  });
}
