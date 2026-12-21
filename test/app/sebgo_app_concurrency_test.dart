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
import 'package:sebgo_pay/core/notifications/presentation/controllers/notification_coordinator.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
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

class MockNotificationCoordinator extends Mock
    implements NotificationCoordinator {}

class MockAuthSessionController extends Mock implements AuthSessionController {}

class MockCustomerController extends Mock implements CustomerController {}

class MockCustomerQrPaymentController extends Mock
    implements CustomerQrPaymentController {
  @override
  bool get isCreating => false;

  @override
  bool get isCreated => false;

  @override
  bool get requiresVerification => false;

  @override
  bool get hasError => false;
}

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
  late MockCustomerQrPaymentController customerQrPaymentController;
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
    when(() => dependencies.createNotificationCoordinator())
        .thenReturn(MockNotificationCoordinator());

    authSessionController = MockAuthSessionController();
    customerController = MockCustomerController();
    customerQrPaymentController = MockCustomerQrPaymentController();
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
    when(() => dependencies.createCustomerQrPaymentController())
        .thenReturn(customerQrPaymentController);

    when(() => dependencies.createMerchantOnboardingController())
        .thenReturn(merchantOnboardingController);

    when(() => dependencies.createCustomerAccessUseCase())
        .thenReturn(customerAccessUseCase);

    when(() => dependencies.createAdminAccessUseCase())
        .thenReturn(adminAccessUseCase);

    when(() => dependencies.createAdminController())
        .thenReturn(adminController);

    when(() => adminAccessUseCase()).thenAnswer((_) async => false);

    when(() => authSessionController.hasActiveSession())
        .thenAnswer((_) async => false);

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
            'Le bouton PIN $digit est dÃƒÆ’Ã‚Â©sactivÃƒÆ’Ã‚Â© au moment de la saisie.',
      );

      // Garantit que le bouton est visible avant le toucher.
      await tester.ensureVisible(key);
      await tester.pump();

      await tester.tap(key);
      await tester.pump();
    }

    // Attente bornÃƒÆ’Ã‚Â©e : l'ÃƒÆ’Ã‚Â©cran peut conserver une animation active.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pump();
  }

  group('SebGoApp - protections de concurrence', () {
    testWidgets(
      'ignore une ancienne rÃƒÂ©ponse authenticated arrivÃƒÂ©e aprÃƒÂ¨s dÃƒÂ©connexion',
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
      'ignore une ancienne rÃƒÂ©ponse unauthorized aprÃƒÂ¨s une authentification rÃƒÂ©cente',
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
      'deux rafraÃƒÂ®chissements terminÃƒÂ©s dans le dÃƒÂ©sordre conservent le rÃƒÂ©sultat rÃƒÂ©cent',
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
      'bloque une validation PIN terminÃƒÂ©e aprÃƒÂ¨s un changement de compte',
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
      'empÃƒÂªche une ancienne connexion marchand de naviguer aprÃƒÂ¨s invalidation',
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
      'une erreur du dernier contrÃƒÂ´le marchand ne donne aucun accÃƒÂ¨s protÃƒÂ©gÃƒÂ©',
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
          throw Exception('Erreur du dernier contrÃƒÂ´le marchand');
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
}
