import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:material_ui/material_ui.dart' hide ThemeMode;
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/app/app_router.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

class MockBuildContext extends Mock implements BuildContext {}

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

class MockProcessTerminalActionUsecase extends Mock
    implements ProcessTerminalActionUsecase {}

class MockContactPicker extends Mock implements ContactPicker {}

class MockInvoiceSharer extends Mock implements InvoiceSharer {}

class MockTerminalNavigator extends Mock implements TerminalNavigator {}

class MockEscrowPaymentController extends Mock
    implements EscrowPaymentController {}

Map<String, WidgetBuilder> buildRoutes({
  String? merchantId = 'merchant-123',
  MerchantAccessState? accessState = MerchantAccessState.authenticated,
  bool unlocked = false,
}) {
  return AppRouter.getRoutes(
    getMerchantId: () => merchantId,
    onThemeChanged: (_) {},
    currentMode: material_ui.ThemeMode.light,
    processActionUsecase: MockProcessTerminalActionUsecase(),
    contactPicker: MockContactPicker(),
    invoiceSharer: MockInvoiceSharer(),
    terminalNavigator: MockTerminalNavigator(),
    validateRecipientPhoneUseCase: ValidateRecipientPhoneUseCase(
      router: PhoneNumberRouterImpl(),
    ),
    onboardingController: MockMerchantOnboardingController(),
    merchantAccessState: accessState,
    isTerminalUnlocked: unlocked,
    onUnlocked: () {},
    isSessionValid: () => true,
    onSignedOut: () {},
  );
}

void main() {
  late MockBuildContext context;

  setUp(() {
    context = MockBuildContext();
  });

  group('AppRouter - route /terminal', () {
    test(
        'refuse lÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢accÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s si merchantId est null',
        () {
      final routes = buildRoutes(merchantId: null);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<material_ui.Scaffold>());
    });

    test(
        'refuse lÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢accÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s si merchantId est vide',
        () {
      final routes = buildRoutes(merchantId: '');

      final widget = routes['/terminal']!(context);

      expect(widget, isA<material_ui.Scaffold>());
    });

    for (final state in MerchantAccessState.values) {
      if (state == MerchantAccessState.authenticated) continue;

      test(
          'refuse lÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢accÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s avec lÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©tat $state',
          () {
        final routes = buildRoutes(accessState: state);

        final widget = routes['/terminal']!(context);

        expect(widget, isA<material_ui.Scaffold>());
      });
    }

    test('affiche PinLockScreen si le terminal est verrouillÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©',
        () {
      final routes = buildRoutes(unlocked: false);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<PinLockScreen>());
    });

    test(
        'ouvre MerchantTerminalController si le terminal est dÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©verrouillÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©',
        () {
      final routes = buildRoutes(unlocked: true);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<MerchantTerminalController>());
      final terminal = widget as MerchantTerminalController;

      expect(terminal.merchantId, 'merchant-123');
      expect(terminal.invoiceSharer, isA<MockInvoiceSharer>());
      expect(terminal.terminalNavigator, isA<MockTerminalNavigator>());
    });
  });

  group('AppRouter - extraction du jeton de paiement', () {
    test('extrait le jeton depuis un chemin /pay/token', () {
      final result = AppRouter.getPaymentToken(
        Uri.parse('/pay/token-123'),
      );

      expect(result, 'token-123');
    });

    test('extrait le jeton depuis un fragment #/pay/token', () {
      final result = AppRouter.getPaymentToken(
        Uri.parse('#/pay/token-456'),
      );

      expect(result, 'token-456');
    });

    test('retourne null si le jeton est absent', () {
      final result = AppRouter.getPaymentToken(
        Uri.parse('/pay'),
      );

      expect(result, isNull);
    });

    test('retourne null pour une route diffÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©rente de pay', () {
      final result = AppRouter.getPaymentToken(
        Uri.parse('/other/token-123'),
      );

      expect(result, isNull);
    });

    test('retourne null si le jeton est vide', () {
      final result = AppRouter.getPaymentToken(
        Uri.parse('/pay/'),
      );

      expect(result, isNull);
    });
  });

  group('AppRouter - route dynamique de paiement', () {
    test('crÃ©e une route de paiement avec le contrÃ´leur injectÃ©', () {
      final controller = MockEscrowPaymentController();
      var factoryCalls = 0;

      final route = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/pay/token-789'),
        createEscrowController: () {
          factoryCalls++;
          return controller;
        },
      );

      expect(route, isA<MaterialPageRoute<void>>());
      expect(route!.settings.name, '/pay/token-789');
      expect(factoryCalls, 1);
    });

    test('ne crÃ©e pas de contrÃ´leur pour une route invalide', () {
      var factoryCalls = 0;

      final route = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/other/token-789'),
        createEscrowController: () {
          factoryCalls++;
          return MockEscrowPaymentController();
        },
      );

      expect(route, isNull);
      expect(factoryCalls, 0);
    });

    test('transmet correctement les donnÃ©es Ã  EscrowPaymentScreen', () {
      final controller = MockEscrowPaymentController();

      final route = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/pay/token-789'),
        createEscrowController: () => controller,
      );

      expect(route, isA<MaterialPageRoute<void>>());

      final paymentRoute = route as MaterialPageRoute<void>;
      final screen = paymentRoute.builder(context);

      expect(screen, isA<EscrowPaymentScreen>());

      final paymentScreen = screen as EscrowPaymentScreen;

      expect(paymentScreen.paymentToken, 'token-789');
      expect(paymentScreen.controller, same(controller));
      expect(paymentScreen.ownsController, isTrue);
    });

    for (final routeName in <String?>[null, '']) {
      test('refuse un nom de route nul ou vide : $routeName', () {
        var factoryCalls = 0;

        final route = AppRouter.onGenerateRoute(
          RouteSettings(name: routeName),
          createEscrowController: () {
            factoryCalls++;
            return MockEscrowPaymentController();
          },
        );

        expect(route, isNull);
        expect(factoryCalls, 0);
      });
    }

    test('cree le controleur Escrow avec la factory injectee', () {
      final controller = MockEscrowPaymentController();

      final route = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/pay/token-auto-123'),
        createEscrowController: () => controller,
      );

      expect(route, isA<MaterialPageRoute<void>>());

      final paymentRoute = route as MaterialPageRoute<void>;
      final screen = paymentRoute.builder(context);

      expect(screen, isA<EscrowPaymentScreen>());

      final paymentScreen = screen as EscrowPaymentScreen;

      expect(paymentScreen.paymentToken, 'token-auto-123');
      expect(paymentScreen.controller, same(controller));
      expect(paymentScreen.ownsController, isTrue);
    });
  });
}
