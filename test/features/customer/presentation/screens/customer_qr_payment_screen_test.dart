import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/customer/domain/repositories/customer_qr_payment_repository.dart';
import 'package:sebgo_pay/features/customer/domain/entities/qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/create_customer_qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_customer_qr_merchant_identity.dart';
import 'package:sebgo_pay/features/customer/domain/entities/merchant_qr_identity.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

const merchantId = '550e8400-e29b-41d4-a716-446655440000';
const requestId = '550e8400-e29b-41d4-a716-446655440001';

class FakeTerminalNavigator implements TerminalNavigator {
  String? scanResult;
  int scanCalls = 0;

  @override
  Future<String?> scanQr(BuildContext context) async {
    scanCalls++;
    return scanResult;
  }

  @override
  Future<PhoneRoutingResult?> openP2pRecipient(
    BuildContext context, {
    required double amount,
    required ContactPicker contactPicker,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
  }) async {
    return null;
  }
}

class FakeGetCustomerQrMerchantIdentity
    implements GetCustomerQrMerchantIdentity {
  @override
  CustomerQrPaymentRepository get repository =>
      throw UnimplementedError('Repository non utilise dans ce test.');

  @override
  Future<MerchantQrIdentity?> call(String merchantId) async {
    return MerchantQrIdentity(
      merchantId: merchantId,
      businessName: 'Boutique de test',
      businessType: 'Commerce general',
    );
  }
}

class FakeCreateCustomerQrPaymentInvoice
    implements CreateCustomerQrPaymentInvoice {
  @override
  CustomerQrPaymentRepository get repository =>
      throw UnimplementedError('Repository non utilisé dans ce test.');

  Future<QrPaymentInvoice> Function({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  })? handler;

  @override
  Future<QrPaymentInvoice> call({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  }) {
    final currentHandler = handler;

    if (currentHandler == null) {
      throw StateError('Aucun résultat de test configuré.');
    }

    return currentHandler(
      merchantId: merchantId,
      amount: amount,
      currency: currency,
      requestId: requestId,
    );
  }
}

QrPaymentInvoice makeInvoice() {
  return const QrPaymentInvoice(
    transactionId: 'transaction-12345678',
    escrowId: 'escrow-123',
    paymentToken: 'secret-payment-token',
    merchantId: merchantId,
    amount: 2500,
    currency: 'XOF',
    status: 'PENDING',
    alreadyExists: false,
  );
}

void main() {
  late FakeTerminalNavigator navigator;
  late FakeCreateCustomerQrPaymentInvoice useCase;
  late CustomerQrPaymentController controller;

  setUp(() {
    navigator = FakeTerminalNavigator()..scanResult = merchantId;
    useCase = FakeCreateCustomerQrPaymentInvoice();

    controller = CustomerQrPaymentController(
      createCustomerQrPaymentInvoice: useCase,
      getCustomerQrMerchantIdentity: FakeGetCustomerQrMerchantIdentity(),
      requestIdGenerator: () => requestId,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: CustomerHomeScreen(
        onSignOut: () async {},
        onSubmitMerchantApplication: ({
          required String businessName,
          required String businessType,
          String? registrationNumber,
          String? businessDescription,
        }) async {
          return 'application-test';
        },
        onLoadMerchantOnboardingRequest: () async => null,
        terminalNavigator: navigator,
        qrPaymentController: controller,
      ),
    );
  }

  Future<void> openAmountDialog(WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Scanner pour payer'));
    await tester.tap(find.text('Scanner pour payer'));
    await tester.pumpAndSettle();
  }

  group('CustomerHomeScreen - paiement QR', () {
    testWidgets('annule proprement lorsque le scan est annulé', (tester) async {
      navigator.scanResult = null;

      await openAmountDialog(tester);

      expect(navigator.scanCalls, 1);
      expect(find.text('Montant du paiement'), findsNothing);
      expect(controller.isCreated, isFalse);
      expect(controller.requiresVerification, isFalse);
    });

    testWidgets('refuse un montant nul', (tester) async {
      var calls = 0;

      useCase.handler = ({
        required merchantId,
        required amount,
        required currency,
        required requestId,
      }) async {
        calls++;
        return makeInvoice();
      };

      await openAmountDialog(tester);

      expect(find.text('Montant du paiement'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '0');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('montant entier supérieur à zéro'),
        findsOneWidget,
      );
      expect(calls, 0);
      expect(controller.isCreated, isFalse);
    });

    testWidgets('crée une facture et ne révèle pas le payment token',
        (tester) async {
      var calls = 0;
      String? receivedMerchant;
      int? receivedAmount;
      String? receivedCurrency;
      String? receivedRequestId;

      useCase.handler = ({
        required merchantId,
        required amount,
        required currency,
        required requestId,
      }) async {
        calls++;
        receivedMerchant = merchantId;
        receivedAmount = amount;
        receivedCurrency = currency;
        receivedRequestId = requestId;
        return makeInvoice();
      };

      await openAmountDialog(tester);

      await tester.enterText(find.byType(TextField), '2500');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(receivedMerchant, merchantId);
      expect(receivedAmount, 2500);
      expect(receivedCurrency, 'XOF');
      expect(receivedRequestId, requestId);

      expect(find.text('Facture créée avec succès'), findsOneWidget);
      expect(find.text('Montant : 2500 XOF'), findsOneWidget);
      expect(
        find.textContaining('Aucun paiement n’a encore été effectué'),
        findsOneWidget,
      );
      expect(find.textContaining('secret-payment-token'), findsNothing);
      expect(controller.isCreated, isTrue);
    });

    testWidgets('reprend une tentative incertaine avec le même request_id',
        (tester) async {
      var calls = 0;
      final receivedRequestIds = <String>[];

      useCase.handler = ({
        required merchantId,
        required amount,
        required currency,
        required requestId,
      }) async {
        calls++;
        receivedRequestIds.add(requestId);

        if (calls == 1) {
          throw Exception('Connexion interrompue');
        }

        return makeInvoice();
      };

      await openAmountDialog(tester);

      await tester.enterText(find.byType(TextField), '2500');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(controller.requiresVerification, isTrue);
      expect(find.text('Vérification nécessaire'), findsOneWidget);
      expect(find.text('Montant : 2500 XOF'), findsOneWidget);

      await tester.tap(
        find.text('Vérifier la tentative précédente'),
      );
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(receivedRequestIds, [requestId, requestId]);
      expect(controller.isCreated, isTrue);
      expect(find.text('Facture créée avec succès'), findsOneWidget);
    });
  });
}
