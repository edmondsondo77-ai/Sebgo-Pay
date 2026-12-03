import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:material_ui/material_ui.dart' hide ThemeMode;
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sebgo_pay/app/app_router.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

class MockBuildContext extends Mock implements BuildContext {}

class MockMerchantOnboardingController extends Mock
    implements MerchantOnboardingController {}

class MockProcessTerminalActionUsecase extends Mock
    implements ProcessTerminalActionUsecase {}

class MockContactPicker extends Mock implements ContactPicker {}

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
    validateRecipientPhoneUseCase: ValidateRecipientPhoneUseCase(
      router: PhoneNumberRouterImpl(),
    ),
    onboardingController: MockMerchantOnboardingController(),
    merchantAccessState: accessState,
    isTerminalUnlocked: unlocked,
    onUnlocked: () {},
    onSignedOut: () {},
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'test-publishable-key',
    );
  });

  late MockBuildContext context;

  setUp(() {
    context = MockBuildContext();
  });

  group('AppRouter - route /terminal', () {
    test('refuse lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢accÃƒÆ’Ã‚Â¨s si merchantId est null', () {
      final routes = buildRoutes(merchantId: null);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<material_ui.Scaffold>());
    });

    test('refuse lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢accÃƒÆ’Ã‚Â¨s si merchantId est vide', () {
      final routes = buildRoutes(merchantId: '');

      final widget = routes['/terminal']!(context);

      expect(widget, isA<material_ui.Scaffold>());
    });

    for (final state in MerchantAccessState.values) {
      if (state == MerchantAccessState.authenticated) continue;

      test(
          'refuse lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢accÃƒÆ’Ã‚Â¨s avec lÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã‚Â©tat $state',
          () {
        final routes = buildRoutes(accessState: state);

        final widget = routes['/terminal']!(context);

        expect(widget, isA<material_ui.Scaffold>());
      });
    }

    test('affiche PinLockScreen si le terminal est verrouillÃƒÆ’Ã‚Â©', () {
      final routes = buildRoutes(unlocked: false);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<PinLockScreen>());
    });

    test(
        'ouvre MerchantTerminalController si le terminal est dÃƒÆ’Ã‚Â©verrouillÃƒÆ’Ã‚Â©',
        () {
      final routes = buildRoutes(unlocked: true);

      final widget = routes['/terminal']!(context);

      expect(widget, isA<MerchantTerminalController>());
      expect(
        (widget as MerchantTerminalController).merchantId,
        'merchant-123',
      );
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

    test('retourne null pour une route diffÃƒÆ’Ã‚Â©rente de pay', () {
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
    test('crée une route de paiement avec le contrôleur injecté', () {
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

    test('ne crée pas de contrôleur pour une route invalide', () {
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

    test('transmet correctement les données à EscrowPaymentScreen', () {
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

    test('cree automatiquement le controleur Escrow sans factory injectee', () {
      final route = AppRouter.onGenerateRoute(
        const RouteSettings(name: '/pay/token-auto-123'),
      );

      expect(route, isA<MaterialPageRoute<void>>());

      final paymentRoute = route as MaterialPageRoute<void>;
      final screen = paymentRoute.builder(context);

      expect(screen, isA<EscrowPaymentScreen>());

      final paymentScreen = screen as EscrowPaymentScreen;

      expect(paymentScreen.paymentToken, 'token-auto-123');
      expect(paymentScreen.controller, isA<EscrowPaymentController>());
      expect(paymentScreen.ownsController, isTrue);

      paymentScreen.controller.dispose();
    });
  });
}
