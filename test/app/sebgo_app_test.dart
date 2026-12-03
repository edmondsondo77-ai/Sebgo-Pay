import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sebgo_pay/app/sebgo_app.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/access_denied_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/access_error_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/customer_auth_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/merchant_onboarding_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

class MockSebGoAppDependencies extends Mock implements SebGoAppDependencies {}

class MockAuthSessionController extends Mock implements AuthSessionController {}

class MockCustomerController extends Mock implements CustomerController {}

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

class MockCheckCustomerAccessUseCase extends Mock
    implements CheckCustomerAccessUseCase {}

class MockCheckMerchantAccessUseCase extends Mock
    implements CheckMerchantAccessUseCase {}

class MockProcessTerminalActionUsecase extends Mock
    implements ProcessTerminalActionUsecase {}

class MockContactPicker extends Mock implements ContactPicker {}

class MockEscrowPaymentController extends Mock
    implements EscrowPaymentController {}

void main() {
  late MockSebGoAppDependencies dependencies;

  late MockAuthSessionController authSessionController;
  late MockCustomerController customerController;
  late MockMerchantOnboardingController merchantOnboardingController;

  late MockCheckCustomerAccessUseCase customerAccessUseCase;
  late MockCheckMerchantAccessUseCase merchantAccessUseCase;

  late MockProcessTerminalActionUsecase terminalActionUseCase;
  late MockContactPicker contactPicker;
  late MockEscrowPaymentController escrowPaymentController;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dependencies = MockSebGoAppDependencies();

    authSessionController = MockAuthSessionController();
    customerController = MockCustomerController();
    merchantOnboardingController = MockMerchantOnboardingController();

    customerAccessUseCase = MockCheckCustomerAccessUseCase();
    merchantAccessUseCase = MockCheckMerchantAccessUseCase();

    terminalActionUseCase = MockProcessTerminalActionUsecase();
    contactPicker = MockContactPicker();
    escrowPaymentController = MockEscrowPaymentController();

    when(() => dependencies.createAuthSessionController())
        .thenReturn(authSessionController);

    when(() => dependencies.createCustomerController())
        .thenReturn(customerController);

    when(() => dependencies.createMerchantOnboardingController())
        .thenReturn(merchantOnboardingController);

    when(() => dependencies.createCustomerAccessUseCase())
        .thenReturn(customerAccessUseCase);

    when(() => dependencies.createMerchantAccessUseCase())
        .thenReturn(merchantAccessUseCase);

    when(() => dependencies.createTerminalActionUseCase())
        .thenReturn(terminalActionUseCase);

    when(() => dependencies.createContactPicker()).thenReturn(contactPicker);

    when(() => dependencies.createValidateRecipientPhoneUseCase()).thenReturn(
      ValidateRecipientPhoneUseCase(
        router: PhoneNumberRouterImpl(),
      ),
    );

    when(() => dependencies.createEscrowPaymentController())
        .thenReturn(escrowPaymentController);

    when(() => dependencies.getCurrentMerchantId())
        .thenReturn('merchant-test-123');

    when(() => customerAccessUseCase())
        .thenAnswer((_) async => CustomerAccessState.unauthenticated);

    when(() => merchantAccessUseCase())
        .thenAnswer((_) async => MerchantAccessState.unauthenticated);
  });

  Widget buildApp() {
    return SebGoApp(
      initialThemeMode: ThemeMode.light,
      dependencies: dependencies,
    );
  }

  Future<void> pumpAppFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
  }

  group('SebGoApp - navigation selon les droits', () {
    testWidgets(
      'affiche CustomerAuthScreen pour un utilisateur non authentifiÃ©',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.unauthenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(find.byType(CustomerHomeScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);

        final screen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        expect(screen.initialCustomerPinSetup, isFalse);
      },
    );

    testWidgets(
      'propose la configuration initiale du PIN au client concernÃ©',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.pinSetupRequired);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);

        final screen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        expect(screen.initialCustomerPinSetup, isTrue);
      },
    );

    testWidgets(
      'rafraichit les acces apres authentification client sans ouvrir le PIN marchand',
      (tester) async {
        var customerAccessChecks = 0;
        var merchantAccessChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerAccessChecks++;

          return customerAccessChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantAccessChecks++;

          return merchantAccessChecks == 1
              ? MerchantAccessState.unauthenticated
              : MerchantAccessState.unauthorizedRole;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(customerAccessChecks, 1);
        expect(merchantAccessChecks, 1);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        expect(authScreen.onAccessRefreshRequested, isNotNull);

        await authScreen.onAccessRefreshRequested!.call();
        await pumpAppFrames(tester);

        expect(customerAccessChecks, 2);
        expect(merchantAccessChecks, 2);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(CustomerAuthScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
    testWidgets(
      'redirige le client authentifiÃ© vers son espace client',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.unauthorizedRole);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'soumet une demande marchand depuis lâ€™espace client via le contrÃ´leur',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.unauthorizedRole);

        when(
          () => merchantOnboardingController.completeMerchantOnboarding(
            businessName: 'Ma boutique',
            businessType: 'Commerce gÃ©nÃ©ral',
            registrationNumber: 'RC-2026-001',
            businessDescription: 'Vente de produits alimentaires',
          ),
        ).thenAnswer((_) async => 'application-123');

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);

        await tester.tap(find.text('Devenir marchand'));
        await pumpAppFrames(tester);

        await tester.ensureVisible(find.byType(TextField).at(0));
        await tester.enterText(
          find.byType(TextField).at(0),
          'Ma boutique',
        );

        await tester.ensureVisible(find.byType(TextField).at(1));
        await tester.enterText(
          find.byType(TextField).at(1),
          'Commerce gÃ©nÃ©ral',
        );

        await tester.ensureVisible(find.byType(TextField).at(2));
        await tester.enterText(
          find.byType(TextField).at(2),
          'RC-2026-001',
        );

        await tester.ensureVisible(find.byType(TextField).at(3));
        await tester.enterText(
          find.byType(TextField).at(3),
          'Vente de produits alimentaires',
        );

        await tester.ensureVisible(find.text('Soumettre la demande'));
        await tester.tap(find.text('Soumettre la demande'));
        await pumpAppFrames(tester);

        verify(
          () => merchantOnboardingController.completeMerchantOnboarding(
            businessName: 'Ma boutique',
            businessType: 'Commerce gÃ©nÃ©ral',
            registrationNumber: 'RC-2026-001',
            businessDescription: 'Vente de produits alimentaires',
          ),
        ).called(1);

        expect(find.byType(SnackBar), findsOneWidget);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
    testWidgets(
      'affiche le verrouillage PIN pour un marchand autorisÃ©',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());

        // Le premier FutureBuilder valide le client.
        await tester.pump();

        // Le second FutureBuilder valide les droits marchands.
        await tester.pump();

        expect(find.byType(PinLockScreen), findsOneWidget);
        expect(find.byType(CustomerHomeScreen), findsNothing);
      },
    );

    testWidgets(
      'refuse lâ€™accÃ¨s Ã  un profil client inactif',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.inactive);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessDeniedScreen), findsOneWidget);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen en cas dâ€™erreur de contrÃ´le client',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.error);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen si le contrÃ´le marchand Ã©choue',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.error);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'sauvegarde et applique le changement de thème',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);
        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final screen = tester.widget<PinLockScreen>(
          find.byType(PinLockScreen),
        );

        await screen.onThemeChanged(ThemeMode.dark);
        await pumpAppFrames(tester);

        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );

        final preferences = await SharedPreferences.getInstance();
        expect(preferences.getBool('sebgo_dark_mode'), isTrue);
      },
    );

    testWidgets(
      'reçoit le callback de déverrouillage du terminal',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);
        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final screen = tester.widget<PinLockScreen>(
          find.byType(PinLockScreen),
        );

        screen.onUnlocked();
        await tester.pump();

        expect(find.byType(PinLockScreen), findsOneWidget);
      },
    );

    testWidgets(
      'réinitialise les contrôles après le callback de déconnexion marchand',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return MerchantAccessState.authenticated;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final screen = tester.widget<PinLockScreen>(
          find.byType(PinLockScreen),
        );

        screen.onSignedOut();
        await pumpAppFrames(tester);

        expect(customerChecks, 2);
        expect(merchantChecks, 2);
      },
    );

    testWidgets(
      'déconnecte un profil client refusé et actualise ses accès',
      (tester) async {
        var customerChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.inactive
              : CustomerAccessState.unauthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer(
          (_) async => MerchantAccessState.unauthenticated,
        );

        when(() => authSessionController.signOut()).thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final screen = tester.widget<AccessDeniedScreen>(
          find.byType(AccessDeniedScreen),
        );

        await screen.onSignOut();
        await pumpAppFrames(tester);

        verify(() => authSessionController.signOut()).called(1);
        expect(customerChecks, 2);
        expect(find.byType(CustomerAuthScreen), findsOneWidget);
      },
    );

    testWidgets(
      'ouvre le parcours marchand et revient après actualisation des accès',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return merchantChecks == 1
              ? MerchantAccessState.unauthenticated
              : MerchantAccessState.authenticated;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        authScreen.onMerchantLoginRequested!();
        await pumpAppFrames(tester);

        expect(find.byType(MerchantOnboardingScreen), findsOneWidget);

        final onboardingScreen = tester.widget<MerchantOnboardingScreen>(
          find.byType(MerchantOnboardingScreen),
        );

        await onboardingScreen.onAccessRefreshRequested!.call();

        // Attend la fin de la transition de fermeture de la route.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        expect(find.byType(MerchantOnboardingScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsOneWidget);
        expect(customerChecks, 2);
        expect(merchantChecks, 2);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen si le contrôle client lève une exception',
      (tester) async {
        when(() => customerAccessUseCase()).thenAnswer((_) async {
          throw Exception('Erreur technique client');
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen si le contrôle marchand lève une exception',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          throw Exception('Erreur technique marchand');
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'refuse un compte marchand inactif',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.inactive);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessDeniedScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
  });
}
