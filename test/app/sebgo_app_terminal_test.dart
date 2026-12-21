import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sebgo_pay/app/sebgo_app.dart';
import 'package:sebgo_pay/core/notifications/presentation/controllers/notification_coordinator.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/customer_auth_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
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
  late MockNotificationCoordinator notificationCoordinator;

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
    notificationCoordinator = MockNotificationCoordinator();

    when(() => dependencies.createNotificationCoordinator())
        .thenReturn(notificationCoordinator);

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
            'Le bouton PIN $digit est dÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©sactivÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â© au moment de la saisie.',
      );

      // Garantit que le bouton est visible avant le toucher.
      await tester.ensureVisible(key);
      await tester.pump();

      await tester.tap(key);
      await tester.pump();
    }

    // Attente bornÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©e : l'ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©cran peut conserver une animation active.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pump();
  }

  group('SebGoApp - parcours rÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©el du terminal marchand', () {
    testWidgets(
      'ouvre MerchantTerminalController aprÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s PIN valide et droits authentifiÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©s',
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
        'refuse le terminal aprÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s PIN valide si les droits deviennent $rejectedState',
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
      'rÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©initialise lÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢accÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s aprÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s dÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©connexion et bloque une nouvelle route terminal',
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
        expect(find.textContaining('Acc\u00e8s marchand non autoris\u00e9'),
            findsOneWidget);
      },
    );
  });
}
