import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/phone_number_router.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/flutter_terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/p2p_recipient_screen.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/qr_scanner_screen.dart';

class FakeContactPicker implements ContactPicker {
  @override
  Future<ContactSelectionResult> pickPhoneNumber() async {
    return const ContactSelectionResult.cancelled();
  }
}

class FakePhoneNumberRouter implements PhoneNumberRouter {
  @override
  PhoneRoutingResult route(
    String input, {
    String defaultCountryCode = '+226',
  }) {
    return const PhoneRoutingResult(
      formattedPhone: '+22670123456',
      countryName: 'Burkina Faso',
      countryCode: '+226',
      flagEmoji: '🇧🇫',
    );
  }
}

class RecordingNavigatorObserver extends NavigatorObserver {
  Route<dynamic>? lastPushedRoute;

  @override
  void didPush(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) {
    lastPushedRoute = route;
    super.didPush(route, previousRoute);
  }
}

void main() {
  late FlutterTerminalNavigator navigator;
  late GlobalKey<NavigatorState> navigatorKey;
  late RecordingNavigatorObserver observer;
  late BuildContext homeContext;

  setUp(() {
    navigator = const FlutterTerminalNavigator();
    navigatorKey = GlobalKey<NavigatorState>();
    observer = RecordingNavigatorObserver();
  });

  Future<void> pumpNavigationHost(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        navigatorObservers: [observer],
        home: Builder(
          builder: (context) {
            homeContext = context;
            return const Scaffold(
              body: Center(child: Text('Terminal SebGo Pay')),
            );
          },
        ),
      ),
    );
  }

  group('FlutterTerminalNavigator', () {
    testWidgets('scanQr ouvre QrScannerScreen et retourne le résultat',
        (tester) async {
      await pumpNavigationHost(tester);

      final resultFuture = navigator.scanQr(homeContext);

      final route = observer.lastPushedRoute;

      expect(route, isNotNull);

      final page = (route as dynamic).builder(homeContext);

      expect(page, isA<QrScannerScreen>());

      navigatorKey.currentState!.pop('merchant-123');

      await tester.pumpAndSettle();

      expect(await resultFuture, 'merchant-123');
    });

    testWidgets('scanQr retourne null lorsque la navigation est annulée',
        (tester) async {
      await pumpNavigationHost(tester);

      final resultFuture = navigator.scanQr(homeContext);

      expect(observer.lastPushedRoute, isNotNull);

      navigatorKey.currentState!.pop();

      await tester.pumpAndSettle();

      expect(await resultFuture, isNull);
    });

    testWidgets(
        'openP2pRecipient ouvre P2pRecipientScreen avec les bonnes dépendances',
        (tester) async {
      await pumpNavigationHost(tester);

      const amount = 15000.0;
      final contactPicker = FakeContactPicker();
      final useCase = ValidateRecipientPhoneUseCase(
        router: FakePhoneNumberRouter(),
      );

      final resultFuture = navigator.openP2pRecipient(
        homeContext,
        amount: amount,
        contactPicker: contactPicker,
        validateRecipientPhoneUseCase: useCase,
      );

      final route = observer.lastPushedRoute;

      expect(route, isNotNull);

      final page = (route as dynamic).builder(homeContext);

      expect(page, isA<P2pRecipientScreen>());

      final recipientScreen = page as P2pRecipientScreen;

      expect(recipientScreen.amount, amount);
      expect(identical(recipientScreen.contactPicker, contactPicker), isTrue);
      expect(
        identical(recipientScreen.validateRecipientPhoneUseCase, useCase),
        isTrue,
      );

      navigatorKey.currentState!.pop();

      await tester.pumpAndSettle();

      expect(await resultFuture, isNull);
    });

    testWidgets('openP2pRecipient retourne le résultat typé', (tester) async {
      await pumpNavigationHost(tester);

      const expectedResult = PhoneRoutingResult(
        formattedPhone: '+22670123456',
        countryName: 'Burkina Faso',
        countryCode: '+226',
        flagEmoji: '🇧🇫',
      );

      final resultFuture = navigator.openP2pRecipient(
        homeContext,
        amount: 5000,
        contactPicker: FakeContactPicker(),
        validateRecipientPhoneUseCase: ValidateRecipientPhoneUseCase(
          router: FakePhoneNumberRouter(),
        ),
      );

      navigatorKey.currentState!.pop(expectedResult);

      await tester.pumpAndSettle();

      expect(await resultFuture, expectedResult);
    });
  });
}
