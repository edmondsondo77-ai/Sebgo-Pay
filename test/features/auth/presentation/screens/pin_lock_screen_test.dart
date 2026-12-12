import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

  late MockMerchantOnboardingController controller;

  bool biometricSupported = false;
  bool deviceSupported = false;
  bool biometricResult = false;
  bool biometricThrows = false;

  setUp(() {
    controller = MockMerchantOnboardingController();

    biometricSupported = false;
    deviceSupported = false;
    biometricResult = false;
    biometricThrows = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, (call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          return biometricSupported ? <String>['fingerprint'] : <String>[];

        case 'isDeviceSupported':
          return deviceSupported;

        case 'authenticate':
          if (biometricThrows) {
            throw PlatformException(
              code: 'biometric_error',
              message: 'Erreur biométrique simulée',
            );
          }
          return biometricResult;

        case 'stopAuthentication':
          return true;

        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, null);
  });

  Widget buildScreen({
    VoidCallback? onUnlocked,
    VoidCallback? onSignedOut,
    bool Function()? isSessionValid,
  }) {
    return MaterialApp(
      home: PinLockScreen(
        onThemeChanged: (_) {},
        currentMode: ThemeMode.light,
        controller: controller,
        onUnlocked: onUnlocked ?? () {},
        onSignedOut: onSignedOut ?? () {},
        isSessionValid: isSessionValid,
      ),
      routes: {
        '/terminal': (_) => const Scaffold(
              body: Center(child: Text('TERMINAL_SCREEN')),
            ),
      },
    );
  }

  Future<void> enterPin(
    WidgetTester tester,
    String pin,
  ) async {
    for (final digit in pin.split('')) {
      await tester.tap(
        find.widgetWithText(ElevatedButton, digit),
      );
      await tester.pump();
    }

    await tester.pumpAndSettle();
  }

  group('PinLockScreen', () {
    testWidgets('affiche le clavier et les quatre indicateurs PIN',
        (tester) async {
      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(find.text('SebGo'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ouvre le terminal après PIN valide et accès autorisé',
        (tester) async {
      var unlocked = false;

      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.authenticated);

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsOneWidget);
      expect(unlocked, isTrue);

      verify(() => controller.verifyAccountPin(pin: '1234')).called(1);
      verify(() => controller.checkMerchantAccess()).called(1);
    });

    testWidgets('refuse le terminal si le compte marchand est inactif',
        (tester) async {
      var unlocked = false;

      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.inactive);

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsNothing);
      expect(unlocked, isFalse);
      expect(find.textContaining('compte marchand'), findsOneWidget);

      verify(() => controller.checkMerchantAccess()).called(1);
    });

    testWidgets('refuse le terminal si le rôle marchand est non autorisé',
        (tester) async {
      var unlocked = false;

      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.unauthorizedRole);

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsNothing);
      expect(unlocked, isFalse);

      verify(() => controller.checkMerchantAccess()).called(1);
    });
    testWidgets('affiche le chargement pendant la verification du PIN',
        (tester) async {
      final completer = Completer<bool>();

      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      for (final digit in '1234'.split('')) {
        await tester.tap(find.widgetWithText(ElevatedButton, digit));
        await tester.pump();
      }

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(false);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ne vérifie pas les droits si le PIN est incorrect',
        (tester) async {
      var unlocked = false;

      when(
        () => controller.verifyAccountPin(pin: '0000'),
      ).thenAnswer((_) async => false);

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      await enterPin(tester, '0000');

      expect(find.text('TERMINAL_SCREEN'), findsNothing);
      expect(unlocked, isFalse);

      verify(() => controller.verifyAccountPin(pin: '0000')).called(1);
      verifyNever(() => controller.checkMerchantAccess());
    });

    testWidgets('gère une erreur de vérification du PIN', (tester) async {
      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async {
        throw Exception('Erreur de vérification');
      });

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsNothing);
      expect(find.textContaining('Vérification'), findsOneWidget);

      verifyNever(() => controller.checkMerchantAccess());
    });

    testWidgets('ouvre le terminal après biométrie et accès autorisé',
        (tester) async {
      biometricSupported = true;
      biometricResult = true;

      var unlocked = false;

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.authenticated);

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      expect(find.text('TERMINAL_SCREEN'), findsOneWidget);
      expect(unlocked, isTrue);

      verify(() => controller.checkMerchantAccess()).called(1);
      verifyNever(
        () => controller.verifyAccountPin(pin: any(named: 'pin')),
      );
    });

    testWidgets('ne vérifie pas les droits si la biométrie est refusée',
        (tester) async {
      biometricSupported = true;
      biometricResult = false;

      var unlocked = false;

      await tester.pumpWidget(
        buildScreen(onUnlocked: () => unlocked = true),
      );
      await tester.pumpAndSettle();

      expect(find.text('TERMINAL_SCREEN'), findsNothing);
      expect(unlocked, isFalse);

      verifyNever(() => controller.checkMerchantAccess());
    });

    testWidgets(
      'ignore une déconnexion terminée après invalidation de session',
      (tester) async {
        final completer = Completer<void>();
        var sessionValid = true;
        var signedOut = false;

        when(() => controller.signOut()).thenAnswer((_) => completer.future);

        await tester.pumpWidget(
          buildScreen(
            onSignedOut: () => signedOut = true,
            isSessionValid: () => sessionValid,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('Changer de compte'));
        await tester.pump();

        sessionValid = false;
        completer.complete();

        await tester.pumpAndSettle();

        expect(signedOut, isFalse);
        verify(() => controller.signOut()).called(1);
      },
    );
    testWidgets('déconnecte le compte après confirmation', (tester) async {
      var signedOut = false;

      when(
        () => controller.signOut(),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildScreen(onSignedOut: () => signedOut = true),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.textContaining('Changer de compte'),
      );
      await tester.pumpAndSettle();

      expect(signedOut, isTrue);

      verify(() => controller.signOut()).called(1);
    });

    testWidgets('conserve l écran si la déconnexion échoue', (tester) async {
      when(
        () => controller.signOut(),
      ).thenAnswer((_) async {
        throw Exception('Erreur de déconnexion');
      });

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      await tester.tap(
        find.textContaining('Changer de compte'),
      );
      await tester.pumpAndSettle();

      expect(find.text('SebGo'), findsOneWidget);
      expect(find.textContaining('Déconnexion impossible'), findsOneWidget);

      verify(() => controller.signOut()).called(1);
    });

    testWidgets(
        'affiche un message lorsque la biometrie declenche une exception',
        (tester) async {
      biometricSupported = true;
      biometricThrows = true;

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Biométrie indisponible ou non validée'),
        findsOneWidget,
      );

      expect(find.text('SebGo'), findsOneWidget);
    });
    testWidgets('efface les chiffres saisis avec le bouton C', (tester) async {
      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.authenticated);

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, '1'));
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, '2'));
      await tester.pump();

      await tester.tap(find.text('C'));
      await tester.pump();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsOneWidget);

      verify(() => controller.verifyAccountPin(pin: '1234')).called(1);
      verify(() => controller.checkMerchantAccess()).called(1);
    });

    testWidgets('permet le PIN lorsque la biometrie est indisponible',
        (tester) async {
      biometricSupported = false;
      deviceSupported = false;

      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async => MerchantAccessState.authenticated);

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Utilisez votre PIN SebGo Pay.'),
        findsOneWidget,
      );

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsOneWidget);

      verify(() => controller.verifyAccountPin(pin: '1234')).called(1);
      verify(() => controller.checkMerchantAccess()).called(1);
    });

    testWidgets('gere une erreur lors du controle des droits marchands',
        (tester) async {
      when(
        () => controller.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      when(
        () => controller.checkMerchantAccess(),
      ).thenAnswer((_) async {
        throw Exception('Erreur de controle des droits');
      });

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      await enterPin(tester, '1234');

      expect(find.text('TERMINAL_SCREEN'), findsNothing);

      expect(
        find.textContaining('connexion'),
        findsOneWidget,
      );

      verify(() => controller.verifyAccountPin(pin: '1234')).called(1);
      verify(() => controller.checkMerchantAccess()).called(1);
    });
  });
}
