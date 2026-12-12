import 'dart:async';
import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sebgo_pay/app/sebgo_app.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/presentation/screens/admin_dashboard_screen.dart';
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
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';

class MockSebGoAppDependencies extends Mock implements SebGoAppDependencies {}

class MockAuthSessionController extends Mock implements AuthSessionController {}

class MockCustomerController extends Mock implements CustomerController {}

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

class MockCheckCustomerAccessUseCase extends Mock
    implements CheckCustomerAccessUseCase {}

class MockCheckMerchantAccessUseCase extends Mock
    implements CheckMerchantAccessUseCase {}

class MockCheckAdminAccessUseCase extends Mock
    implements CheckAdminAccessUseCase {}

class MockAdminController extends Mock implements AdminController {}

class MockProcessTerminalActionUsecase extends Mock
    implements ProcessTerminalActionUsecase {}

class MockContactPicker extends Mock implements ContactPicker {}

class MockInvoiceSharer extends Mock implements InvoiceSharer {}

class MockTerminalNavigator extends Mock implements TerminalNavigator {}

class MockEscrowPaymentController extends Mock
    implements EscrowPaymentController {}

void main() {
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');
  late MockSebGoAppDependencies dependencies;

  late MockAuthSessionController authSessionController;
  late MockCustomerController customerController;
  late MockMerchantOnboardingController merchantOnboardingController;

  late MockCheckCustomerAccessUseCase customerAccessUseCase;
  late MockCheckMerchantAccessUseCase merchantAccessUseCase;
  late MockCheckAdminAccessUseCase adminAccessUseCase;
  late MockAdminController adminController;

  late MockProcessTerminalActionUsecase terminalActionUseCase;
  late MockContactPicker contactPicker;
  late MockEscrowPaymentController escrowPaymentController;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dependencies = MockSebGoAppDependencies();

    authSessionController = MockAuthSessionController();
    customerController = MockCustomerController();
    merchantOnboardingController = MockMerchantOnboardingController();
    when(() => merchantOnboardingController.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => null);

    customerAccessUseCase = MockCheckCustomerAccessUseCase();
    merchantAccessUseCase = MockCheckMerchantAccessUseCase();
    adminAccessUseCase = MockCheckAdminAccessUseCase();
    adminController = MockAdminController();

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

    when(() => dependencies.createAdminAccessUseCase())
        .thenReturn(adminAccessUseCase);

    when(() => dependencies.createAdminController())
        .thenReturn(adminController);

    when(() => adminAccessUseCase()).thenAnswer((_) async => false);

    when(() => adminController.loadApplications()).thenAnswer((_) async {});

    when(() => adminController.applications).thenReturn([]);

    when(() => adminController.isLoading).thenReturn(false);

    when(() => adminController.errorMessage).thenReturn(null);

    when(() => dependencies.createMerchantAccessUseCase())
        .thenReturn(merchantAccessUseCase);

    when(() => dependencies.createTerminalActionUseCase())
        .thenReturn(terminalActionUseCase);

    when(() => dependencies.createContactPicker()).thenReturn(contactPicker);

    when(() => dependencies.createInvoiceSharer())
        .thenReturn(MockInvoiceSharer());

    when(() => dependencies.createTerminalNavigator())
        .thenReturn(MockTerminalNavigator());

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

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, (call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          return <String>[];

        case 'isDeviceSupported':
          return false;

        case 'authenticate':
          return false;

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

  Future<void> enterMerchantPin(
    WidgetTester tester,
    String pin,
  ) async {
    for (final digit in pin.split('')) {
      final key = find.widgetWithText(ElevatedButton, digit);
      expect(key, findsOneWidget);

      final button = tester.widget<ElevatedButton>(key);
      expect(
        button.onPressed,
        isNotNull,
        reason:
            'Le bouton PIN $digit est dÃƒÂ©sactivÃƒÂ© au moment de la saisie.',
      );

      // Garantit que le bouton est visible avant le toucher.
      await tester.ensureVisible(key);
      await tester.pump();

      await tester.tap(key);
      await tester.pump();
    }

    // Attente bornÃƒÂ©e : l'ÃƒÂ©cran peut conserver une animation active.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pump();
  }

  group('SebGoApp - navigation selon les droits', () {
    testWidgets(
      'affiche le tableau de bord pour un administrateur actif',
      (tester) async {
        when(() => adminAccessUseCase()).thenAnswer((_) async => true);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AdminDashboardScreen), findsOneWidget);
        expect(find.byType(CustomerHomeScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);

        verify(() => adminController.loadApplications()).called(1);
      },
    );

    testWidgets(
      'poursuit le parcours client si la verification administrateur echoue',
      (tester) async {
        when(() => adminAccessUseCase()).thenAnswer((_) async {
          throw Exception('Erreur verification administrateur');
        });

        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(AdminDashboardScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
    testWidgets(
      'poursuit le parcours client si le controle administrateur echoue pendant le rafraichissement',
      (tester) async {
        var adminChecks = 0;
        var customerChecks = 0;

        when(() => adminAccessUseCase()).thenAnswer((_) async {
          adminChecks++;
          if (adminChecks == 1) return false;
          throw Exception('Erreur administrateur pendant le rafraichissement');
        });

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer(
          (_) async => MerchantAccessState.unauthenticated,
        );

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(find.byType(AdminDashboardScreen), findsNothing);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        await authScreen.onAccessRefreshRequested!.call();
        await pumpAppFrames(tester);

        expect(adminChecks, 2);
        expect(customerChecks, 2);
        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(AdminDashboardScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'conserve le parcours client pour un utilisateur non administrateur',
      (tester) async {
        when(() => adminAccessUseCase()).thenAnswer((_) async => false);

        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(AdminDashboardScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
    testWidgets(
      'affiche CustomerAuthScreen pour un utilisateur non authentifiÃƒÆ’Ã‚Â©',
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
      'propose la configuration initiale du PIN au client concernÃƒÆ’Ã‚Â©',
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
      'redirige le client authentifiÃƒÆ’Ã‚Â© vers son espace client',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.error);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.text('Bienvenue sur SebGo Pay'), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'soumet une demande marchand depuis lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢espace client via le contrÃƒÆ’Ã‚Â´leur',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.authenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.unauthorizedRole);

        when(
          () => merchantOnboardingController.completeMerchantOnboarding(
            businessName: 'Ma boutique',
            businessType: 'Commerce gÃƒÆ’Ã‚Â©nÃƒÆ’Ã‚Â©ral',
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
          'Commerce gÃƒÆ’Ã‚Â©nÃƒÆ’Ã‚Â©ral',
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
            businessType: 'Commerce gÃƒÆ’Ã‚Â©nÃƒÆ’Ã‚Â©ral',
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
      'actualise le dossier APPROVED et ouvre le PIN marchand',
      (tester) async {
        var onboardingCalls = 0;
        var customerAccessCalls = 0;
        var merchantAccessCalls = 0;

        when(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).thenAnswer((_) async => 'merchant');

        when(
          () => merchantOnboardingController.getMyMerchantOnboardingRequest(),
        ).thenAnswer((_) async {
          onboardingCalls++;

          return MerchantOnboardingRequest(
            requestId: 'request-integration-001',
            businessName: 'Ma boutique',
            businessType: 'Commerce',
            requestStatus: onboardingCalls == 1 ? 'PENDING' : 'APPROVED',
            submittedAt: DateTime.utc(2026, 12, 11),
          );
        });

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerAccessCalls++;

          return customerAccessCalls == 1
              ? CustomerAccessState.authenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantAccessCalls++;

          return merchantAccessCalls == 1
              ? MerchantAccessState.unauthenticated
              : MerchantAccessState.authenticated;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.text('Actualiser mon dossier'), findsOneWidget);

        await tester.ensureVisible(find.text('Actualiser mon dossier'));
        await tester.tap(find.text('Actualiser mon dossier'));
        await pumpAppFrames(tester);
        // Attend le rendu du FutureBuilder marchand.
        await tester.pump();
        await tester.pump();

        expect(onboardingCalls, 2);
        expect(find.byType(CustomerHomeScreen), findsNothing);
        expect(find.byType(PinLockScreen), findsOneWidget);
        expect(find.byType(MerchantTerminalController), findsNothing);

        verify(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).called(1);

        expect(customerAccessCalls, 2);
        expect(merchantAccessCalls, 2);
      },
    );

    testWidgets(
      'refuse le rafraichissement marchand si le role reste customer',
      (tester) async {
        var onboardingCalls = 0;
        var customerAccessCalls = 0;
        var merchantAccessCalls = 0;

        when(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).thenAnswer((_) async => 'customer');

        when(
          () => merchantOnboardingController.getMyMerchantOnboardingRequest(),
        ).thenAnswer((_) async {
          onboardingCalls++;

          return MerchantOnboardingRequest(
            requestId: 'request-integration-002',
            businessName: 'Ma boutique',
            businessType: 'Commerce',
            requestStatus: onboardingCalls == 1 ? 'PENDING' : 'APPROVED',
            submittedAt: DateTime.utc(2026, 12, 11),
          );
        });

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerAccessCalls++;
          return CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantAccessCalls++;
          return MerchantAccessState.unauthenticated;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Actualiser mon dossier'));
        await tester.tap(find.text('Actualiser mon dossier'));
        await pumpAppFrames(tester);

        expect(onboardingCalls, 2);
        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);

        expect(customerAccessCalls, 1);
        expect(merchantAccessCalls, 1);

        verify(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).called(1);
      },
    );

    testWidgets(
      'refuse le rafraichissement marchand si le role est absent',
      (tester) async {
        var onboardingCalls = 0;
        var customerAccessCalls = 0;
        var merchantAccessCalls = 0;

        when(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).thenAnswer((_) async => null);

        when(
          () => merchantOnboardingController.getMyMerchantOnboardingRequest(),
        ).thenAnswer((_) async {
          onboardingCalls++;

          return MerchantOnboardingRequest(
            requestId: 'request-integration-003',
            businessName: 'Ma boutique',
            businessType: 'Commerce',
            requestStatus: onboardingCalls == 1 ? 'PENDING' : 'APPROVED',
            submittedAt: DateTime.utc(2026, 12, 11),
          );
        });

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerAccessCalls++;
          return CustomerAccessState.authenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantAccessCalls++;
          return MerchantAccessState.unauthenticated;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);

        await tester.ensureVisible(find.text('Actualiser mon dossier'));
        await tester.tap(find.text('Actualiser mon dossier'));
        await pumpAppFrames(tester);

        expect(onboardingCalls, 2);
        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);

        expect(customerAccessCalls, 1);
        expect(merchantAccessCalls, 1);

        verify(
          () => merchantOnboardingController.getCurrentUserRole(),
        ).called(1);
      },
    );
    testWidgets(
      'affiche le verrouillage PIN pour un marchand autorisÃƒÆ’Ã‚Â©',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());

        // Attend les controles Admin, client et marchand.
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);
        expect(find.byType(CustomerHomeScreen), findsNothing);
      },
    );

    testWidgets(
      'refuse lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢accÃƒÆ’Ã‚Â¨s ÃƒÆ’Ã‚Â  un profil client inactif',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.inactive);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessDeniedScreen), findsOneWidget);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen en cas dÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢erreur de contrÃƒÆ’Ã‚Â´le client',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.error);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
      },
    );

    testWidgets(
      'affiche AccessErrorScreen si le contrÃƒÆ’Ã‚Â´le marchand ÃƒÆ’Ã‚Â©choue',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.error);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessErrorScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );

    testWidgets(
      'sauvegarde et applique le changement de thÃƒÂ¨me',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);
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
      'reÃƒÂ§oit le callback de dÃƒÂ©verrouillage du terminal',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);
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
      'rÃƒÂ©initialise les contrÃƒÂ´les aprÃƒÂ¨s le callback de dÃƒÂ©connexion marchand',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return CustomerAccessState.merchantAuthenticated;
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
      'dÃƒÂ©connecte un profil client refusÃƒÂ© et actualise ses accÃƒÂ¨s',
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
      'ouvre directement le terminal aprÃƒÂ¨s validation du parcours marchand',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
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

        final navigationCompletion =
            onboardingScreen.onAccessRefreshRequested!.call();
        await tester.pump();
        await navigationCompletion;

        // Attend la fin de la transition de fermeture de la route.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await pumpAppFrames(tester);
        expect(find.byType(MerchantOnboardingScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(
          tester
              .widget<MerchantTerminalController>(
                find.byType(MerchantTerminalController),
              )
              .merchantId,
          'merchant-test-123',
        );
        expect(customerChecks, 2);
        expect(merchantChecks, 2);
      },
    );

    testWidgets(
      'parcours marchand complet autorisÃƒÂ© - OTP, rÃƒÂ´le, PIN et terminal',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        // Premier contrÃƒÂ´le : utilisateur non authentifiÃƒÂ©.
        // ContrÃƒÂ´le final : client reconnu comme marchand.
        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        // Premier contrÃƒÂ´le : non authentifiÃƒÂ©.
        // ContrÃƒÂ´le final : marchand autorisÃƒÂ©.
        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return merchantChecks == 1
              ? MerchantAccessState.unauthenticated
              : MerchantAccessState.authenticated;
        });

        // Authentification OTP rÃƒÂ©elle simulÃƒÂ©e au niveau du contrÃƒÂ´leur.
        when(
          () => authSessionController.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).thenAnswer((_) async {});

        when(
          () => authSessionController.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(() => authSessionController.hasActiveSession())
            .thenAnswer((_) async => true);

        when(() => authSessionController.getCurrentUserRole())
            .thenAnswer((_) async => 'merchant');

        // VÃƒÂ©rification du PIN.
        when(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).thenAnswer((_) async => true);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        // Ãƒâ€°TAPE 1 : ouverture du parcours marchand dÃƒÂ©diÃƒÂ©.
        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        authScreen.onMerchantLoginRequested!();
        await pumpAppFrames(tester);

        expect(find.byType(MerchantOnboardingScreen), findsOneWidget);
        expect(find.text('Accès marchand'), findsOneWidget);

        // Ãƒâ€°TAPE 2 : saisie du numÃƒÂ©ro et demande OTP.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '70000000',
        );

        await tester.tap(find.text('Recevoir mon code SMS'));
        await tester.pumpAndSettle();

        expect(find.text('Vérification SMS'), findsOneWidget);
        expect(find.text('Valider le code OTP'), findsOneWidget);

        // Ãƒâ€°TAPE 3 : saisie et validation du code OTP.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '123456',
        );

        await tester.tap(find.text('Valider le code OTP'));
        await tester.pumpAndSettle();

        expect(find.text('Sécurité de votre compte'), findsOneWidget);

        verify(
          () => authSessionController.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).called(1);

        verify(
          () => authSessionController.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).called(1);

        // Le rÃƒÂ´le marchand a ÃƒÂ©tÃƒÂ© vÃƒÂ©rifiÃƒÂ© aprÃƒÂ¨s OTP.
        verify(() => authSessionController.hasActiveSession()).called(1);
        verify(() => authSessionController.getCurrentUserRole()).called(1);

        // Ãƒâ€°TAPE 4 : saisie rÃƒÂ©elle du PIN dans MerchantOnboardingScreen.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '1234',
        );

        await tester.tap(
          find.text('Accéder à mon espace marchand'),
        );

        // Laisse s'exÃƒÂ©cuter le callback et sa synchronisation de frame.
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 10),
        );

        // Ãƒâ€°TAPE 5 : le terminal doit ÃƒÂªtre ouvert directement.
        expect(
          find.byType(MerchantTerminalController),
          findsOneWidget,
        );

        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantOnboardingScreen), findsNothing);

        expect(
          tester
              .widget<MerchantTerminalController>(
                find.byType(MerchantTerminalController),
              )
              .merchantId,
          'merchant-test-123',
        );

        // Le PIN doit ÃƒÂªtre vÃƒÂ©rifiÃƒÂ© exactement une fois.
        verify(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).called(1);

        // Ãƒâ€°TAPE 6 : contrÃƒÂ´le final des droits.
        expect(customerChecks, 2);
        expect(merchantChecks, 2);

        verify(() => customerAccessUseCase()).called(2);
        verify(() => merchantAccessUseCase()).called(2);

        // DeuxiÃƒÂ¨me vÃƒÂ©rification de session et de rÃƒÂ´le avant le PIN.
        verify(() => authSessionController.hasActiveSession()).called(1);
        verify(() => authSessionController.getCurrentUserRole()).called(1);
      },
    );

    testWidgets(
      'parcours marchand complet refusÃƒÂ© si les droits finaux sont insuffisants',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        // Le contrÃƒÂ´le final refuse l'autorisation marchand.
        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return merchantChecks == 1
              ? MerchantAccessState.unauthenticated
              : MerchantAccessState.unauthorizedRole;
        });

        when(
          () => authSessionController.sendOtp(
            phone: '+22670000000',
            shouldCreateUser: false,
          ),
        ).thenAnswer((_) async {});

        when(
          () => authSessionController.verifyOtp(
            phone: '+22670000000',
            token: '123456',
          ),
        ).thenAnswer((_) async => true);

        when(() => authSessionController.hasActiveSession())
            .thenAnswer((_) async => true);

        when(() => authSessionController.getCurrentUserRole())
            .thenAnswer((_) async => 'merchant');

        // Le PIN est correct, mais les droits finaux ne le sont pas.
        when(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).thenAnswer((_) async => true);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        // Ouverture du parcours marchand.
        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        authScreen.onMerchantLoginRequested!();
        await pumpAppFrames(tester);

        expect(find.byType(MerchantOnboardingScreen), findsOneWidget);

        // NumÃƒÂ©ro de tÃƒÂ©lÃƒÂ©phone.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '70000000',
        );

        await tester.tap(find.text('Recevoir mon code SMS'));
        await tester.pumpAndSettle();

        // OTP valide.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '123456',
        );

        await tester.tap(find.text('Valider le code OTP'));
        await tester.pumpAndSettle();

        expect(find.text('Sécurité de votre compte'), findsOneWidget);

        // PIN valide.
        await tester.enterText(
          find
              .descendant(
                of: find.byType(MerchantOnboardingScreen),
                matching: find.byType(EditableText),
              )
              .first,
          '1234',
        );

        await tester.tap(
          find.text('Accéder à mon espace marchand'),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await pumpAppFrames(tester);

        // Le terminal doit rester inaccessible.
        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(find.byType(PinLockScreen), findsNothing);

        // La route de connexion marchand doit avoir ÃƒÂ©tÃƒÂ© fermÃƒÂ©e.
        expect(find.byType(MerchantOnboardingScreen), findsNothing);

        // Le contrÃƒÂ´le final a effectivement refusÃƒÂ© l'accÃƒÂ¨s.
        expect(customerChecks, 2);
        expect(merchantChecks, 2);

        verify(() => customerAccessUseCase()).called(2);
        verify(() => merchantAccessUseCase()).called(2);

        verify(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).called(1);
      },
    );
    testWidgets(
      'affiche AccessErrorScreen si le contrÃƒÂ´le client lÃƒÂ¨ve une exception',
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
      'affiche AccessErrorScreen si le contrÃƒÂ´le marchand lÃƒÂ¨ve une exception',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);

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
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);

        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.inactive);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessDeniedScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
      },
    );
  });

  group('SebGoApp - parcours rÃƒÂ©el du terminal marchand', () {
    testWidgets(
      'ouvre MerchantTerminalController aprÃƒÂ¨s PIN valide et droits authentifiÃƒÂ©s',
      (tester) async {
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);
        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);
        when(() => merchantOnboardingController.verifyAccountPin(pin: '1234'))
            .thenAnswer((_) async => true);
        when(() => merchantOnboardingController.checkMerchantAccess())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);
        await enterMerchantPin(tester, '1234');

        // Diagnostic : verifier que le PIN a bien ete controle.
        verify(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).called(1);

        // Diagnostic : verifier que les droits marchands ont ete controles.
        verify(() => merchantOnboardingController.checkMerchantAccess())
            .called(1);

        expect(find.byType(MerchantTerminalController), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(
          tester
              .widget<MerchantTerminalController>(
                find.byType(MerchantTerminalController),
              )
              .merchantId,
          'merchant-test-123',
        );
      },
    );

    for (final rejectedState in <MerchantAccessState>[
      MerchantAccessState.inactive,
      MerchantAccessState.unauthorizedRole,
    ]) {
      testWidgets(
        'refuse le terminal aprÃƒÂ¨s PIN valide si les droits deviennent $rejectedState',
        (tester) async {
          when(() => customerAccessUseCase()).thenAnswer(
            (_) async => CustomerAccessState.merchantAuthenticated,
          );
          when(() => merchantAccessUseCase()).thenAnswer(
            (_) async => MerchantAccessState.authenticated,
          );
          when(
            () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
          ).thenAnswer((_) async => true);
          when(() => merchantOnboardingController.checkMerchantAccess())
              .thenAnswer((_) async => rejectedState);

          await tester.pumpWidget(buildApp());
          await pumpAppFrames(tester);

          await enterMerchantPin(tester, '1234');

          expect(find.byType(MerchantTerminalController), findsNothing);
          expect(find.byType(PinLockScreen), findsOneWidget);
          expect(find.textContaining('compte marchand'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'refuse le terminal si aucun identifiant marchand valide est disponible',
      (tester) async {
        when(() => dependencies.getCurrentMerchantId()).thenReturn(null);
        when(() => customerAccessUseCase())
            .thenAnswer((_) async => CustomerAccessState.merchantAuthenticated);
        when(() => merchantAccessUseCase())
            .thenAnswer((_) async => MerchantAccessState.authenticated);
        when(() => merchantOnboardingController.verifyAccountPin(pin: '1234'))
            .thenAnswer((_) async => true);
        when(() => merchantOnboardingController.checkMerchantAccess())
            .thenAnswer((_) async => MerchantAccessState.authenticated);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        await enterMerchantPin(tester, '1234');

        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(find.textContaining('Session marchand absente'), findsOneWidget);
      },
    );

    testWidgets(
      'rÃƒÂ©initialise lÃ¢â‚¬â„¢accÃƒÂ¨s aprÃƒÂ¨s dÃƒÂ©connexion et bloque une nouvelle route terminal',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.merchantAuthenticated
              : CustomerAccessState.unauthenticated;
        });
        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return merchantChecks == 1
              ? MerchantAccessState.authenticated
              : MerchantAccessState.unauthenticated;
        });
        when(() => merchantOnboardingController.signOut())
            .thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);
        await tester.tap(find.textContaining('Changer de compte'));
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(customerChecks, 2);
        expect(merchantChecks, 2);

        final navigator =
            tester.state<NavigatorState>(find.byType(Navigator).first);
        navigator.pushNamed('/terminal');
        await pumpAppFrames(tester);

        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(
            find.textContaining('Accès marchand non autorisé'), findsOneWidget);
      },
    );
  });
  group('SebGoApp - protections de concurrence', () {
    testWidgets(
      'ignore une ancienne rÃ©ponse authenticated arrivÃ©e aprÃ¨s dÃ©connexion',
      (tester) async {
        final oldMerchantCheck = Completer<MerchantAccessState>();
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.inactive
              : CustomerAccessState.unauthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) {
          merchantChecks++;
          return merchantChecks == 1
              ? oldMerchantCheck.future
              : Future.value(MerchantAccessState.unauthenticated);
        });

        when(() => authSessionController.signOut()).thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(AccessDeniedScreen), findsOneWidget);

        final deniedScreen = tester.widget<AccessDeniedScreen>(
          find.byType(AccessDeniedScreen),
        );

        await deniedScreen.onSignOut();
        await pumpAppFrames(tester);

        oldMerchantCheck.complete(MerchantAccessState.authenticated);
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(merchantChecks, 2);
      },
    );

    testWidgets(
      'ignore une ancienne rÃ©ponse unauthorized aprÃ¨s une authentification rÃ©cente',
      (tester) async {
        final oldCheck = Completer<MerchantAccessState>();
        final latestCheck = Completer<MerchantAccessState>();
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) {
          merchantChecks++;
          if (merchantChecks == 1) {
            return Future.value(MerchantAccessState.unauthenticated);
          }
          if (merchantChecks == 2) return oldCheck.future;
          return latestCheck.future;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        final firstRefresh = authScreen.onAccessRefreshRequested!.call();
        await tester.pump();

        final secondRefresh = authScreen.onAccessRefreshRequested!.call();
        await tester.pump();

        latestCheck.complete(MerchantAccessState.authenticated);
        await secondRefresh;
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);

        oldCheck.complete(MerchantAccessState.unauthorizedRole);
        await firstRefresh;
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);
        expect(find.byType(MerchantTerminalController), findsNothing);
      },
    );

    testWidgets(
      'deux rafraÃ®chissements terminÃ©s dans le dÃ©sordre conservent le rÃ©sultat rÃ©cent',
      (tester) async {
        final firstCheck = Completer<MerchantAccessState>();
        final secondCheck = Completer<MerchantAccessState>();
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) {
          merchantChecks++;
          if (merchantChecks == 1) {
            return Future.value(MerchantAccessState.unauthenticated);
          }
          if (merchantChecks == 2) return firstCheck.future;
          return secondCheck.future;
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        final firstRefresh = authScreen.onAccessRefreshRequested!.call();
        await tester.pump();

        final secondRefresh = authScreen.onAccessRefreshRequested!.call();
        await tester.pump();

        secondCheck.complete(MerchantAccessState.unauthorizedRole);
        await secondRefresh;
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);

        firstCheck.complete(MerchantAccessState.authenticated);
        await firstRefresh;
        await pumpAppFrames(tester);

        expect(find.byType(CustomerHomeScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);
      },
    );

    testWidgets(
      'bloque une validation PIN terminÃ©e aprÃ¨s un changement de compte',
      (tester) async {
        final pinVerification = Completer<bool>();
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.merchantAuthenticated
              : CustomerAccessState.unauthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          return merchantChecks == 1
              ? MerchantAccessState.authenticated
              : MerchantAccessState.unauthenticated;
        });

        when(
          () => merchantOnboardingController.verifyAccountPin(pin: '1234'),
        ).thenAnswer((_) => pinVerification.future);

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        expect(find.byType(PinLockScreen), findsOneWidget);

        final pinScreen = tester.widget<PinLockScreen>(
          find.byType(PinLockScreen),
        );

        await enterMerchantPin(tester, '1234');

        pinScreen.onSignedOut();
        await pumpAppFrames(tester);

        pinVerification.complete(true);
        await pumpAppFrames(tester);

        expect(find.byType(CustomerAuthScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);
      },
    );

    testWidgets(
      'empÃªche une ancienne connexion marchand de naviguer aprÃ¨s invalidation',
      (tester) async {
        final oldCustomerCheck = Completer<CustomerAccessState>();
        final oldMerchantCheck = Completer<MerchantAccessState>();
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) {
          customerChecks++;
          if (customerChecks == 1 || customerChecks == 3) {
            return Future.value(CustomerAccessState.unauthenticated);
          }
          return oldCustomerCheck.future;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) {
          merchantChecks++;
          if (merchantChecks == 1 || merchantChecks == 3) {
            return Future.value(MerchantAccessState.unauthenticated);
          }
          return oldMerchantCheck.future;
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

        final oldLogin = onboardingScreen.onAccessRefreshRequested!.call();
        await tester.pump();

        final newerRefresh = authScreen.onAccessRefreshRequested!.call();
        await newerRefresh;
        await pumpAppFrames(tester);

        oldCustomerCheck.complete(CustomerAccessState.merchantAuthenticated);
        oldMerchantCheck.complete(MerchantAccessState.authenticated);

        await oldLogin;
        await pumpAppFrames(tester);

        expect(find.byType(MerchantOnboardingScreen), findsOneWidget);
        expect(find.byType(MerchantTerminalController), findsNothing);
      },
    );

    testWidgets(
      'une erreur du dernier contrÃ´le marchand ne donne aucun accÃ¨s protÃ©gÃ©',
      (tester) async {
        var customerChecks = 0;
        var merchantChecks = 0;

        when(() => customerAccessUseCase()).thenAnswer((_) async {
          customerChecks++;
          return customerChecks == 1
              ? CustomerAccessState.unauthenticated
              : CustomerAccessState.merchantAuthenticated;
        });

        when(() => merchantAccessUseCase()).thenAnswer((_) async {
          merchantChecks++;
          if (merchantChecks == 1) {
            return MerchantAccessState.unauthenticated;
          }
          throw Exception('Erreur du dernier contrÃ´le marchand');
        });

        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        final authScreen = tester.widget<CustomerAuthScreen>(
          find.byType(CustomerAuthScreen),
        );

        await authScreen.onAccessRefreshRequested!.call();
        await pumpAppFrames(tester);

        await tester.pump();
        expect(find.byType(AccessErrorScreen), findsOneWidget);
        expect(find.byType(PinLockScreen), findsNothing);
        expect(find.byType(MerchantTerminalController), findsNothing);
        expect(find.byType(AdminDashboardScreen), findsNothing);
      },
    );
  });
  group('SebGoApp - cycle de vie', () {
    testWidgets(
      'libÃƒÂ¨re son contrÃƒÂ´leur Escrow ÃƒÂ  la destruction',
      (tester) async {
        await tester.pumpWidget(buildApp());
        await pumpAppFrames(tester);

        await tester.pumpWidget(const SizedBox.shrink());

        verify(() => escrowPaymentController.dispose()).called(1);
        verify(() => adminController.dispose()).called(1);
      },
    );
  });
}
