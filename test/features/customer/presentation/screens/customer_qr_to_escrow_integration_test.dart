import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/customer/domain/entities/qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/entities/merchant_qr_identity.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_qr_payment_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/create_customer_qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_customer_qr_merchant_identity.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

const merchantId = '11111111-1111-4111-8111-111111111111';
const paymentToken = '22222222-2222-4222-8222-222222222222';
const transactionId = '33333333-3333-4333-8333-333333333333';
const requestId = '44444444-4444-4444-8444-444444444444';

class FakeTerminalNavigator implements TerminalNavigator {
  int scanCalls = 0;

  @override
  Future<String?> scanQr(BuildContext context) async {
    scanCalls++;
    return merchantId;
  }

  @override
  Future<PhoneRoutingResult?> openP2pRecipient(
    BuildContext context, {
    required double amount,
    required ContactPicker contactPicker,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
  }) async {
    throw UnimplementedError('Non utilisÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â© dans ce test.');
  }
}

class FakeCustomerQrPaymentRepository implements CustomerQrPaymentRepository {
  String? receivedMerchantId;
  int? receivedAmount;
  String? receivedCurrency;
  String? receivedRequestId;
  @override
  Future<MerchantQrIdentity?> getMerchantQrIdentity(String merchantId) async {
    return MerchantQrIdentity(
      merchantId: merchantId,
      businessName: 'Boutique de test',
      businessType: 'Commerce general',
    );
  }

  @override
  Future<QrPaymentInvoice> createInvoice({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  }) async {
    receivedMerchantId = merchantId;
    receivedAmount = amount;
    receivedCurrency = currency;
    receivedRequestId = requestId;

    return QrPaymentInvoice(
      transactionId: transactionId,
      escrowId: transactionId,
      paymentToken: paymentToken,
      merchantId: merchantId,
      amount: 2500,
      currency: 'XOF',
      status: 'PENDING',
      alreadyExists: false,
    );
  }
}

class FakeEscrowRepository implements EscrowRepository {
  String? receivedPaymentToken;
  int getPublicEscrowCalls = 0;

  @override
  Future<PublicEscrowEntity> getPublicEscrow(String token) async {
    getPublicEscrowCalls++;
    receivedPaymentToken = token;

    return const PublicEscrowEntity(
      id: transactionId,
      paymentToken: paymentToken,
      amount: 2500,
      currency: 'XOF',
      status: EscrowStatus.pending,
      actionType: 'PAYMENT_LINK',
    );
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    throw UnimplementedError(
        'Aucun paiement ne doit ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Âªtre initiÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©.');
  }
}

void main() {
  testWidgets(
    'scanne un QR, crÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©e une facture et ouvre Escrow avec le mÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Âªme jeton',
    (tester) async {
      final terminalNavigator = FakeTerminalNavigator();
      final qrRepository = FakeCustomerQrPaymentRepository();
      final escrowRepository = FakeEscrowRepository();

      final qrController = CustomerQrPaymentController(
        createCustomerQrPaymentInvoice:
            CreateCustomerQrPaymentInvoice(qrRepository),
        getCustomerQrMerchantIdentity:
            GetCustomerQrMerchantIdentity(qrRepository),
        requestIdGenerator: () => requestId,
      );

      final escrowController = EscrowPaymentController(
        getPublicEscrow: GetPublicEscrow(escrowRepository),
        initiateEscrowPayment: InitiateEscrowPayment(escrowRepository),
      );

      addTearDown(qrController.dispose);
      addTearDown(escrowController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: CustomerHomeScreen(
            onSignOut: () async {},
            onSubmitMerchantApplication: ({
              required String businessName,
              required String businessType,
              String? registrationNumber,
              String? businessDescription,
            }) async =>
                'application-test',
            onLoadMerchantOnboardingRequest: () async => null,
            terminalNavigator: terminalNavigator,
            qrPaymentController: qrController,
            escrowPaymentController: escrowController,
          ),
        ),
      );

      await tester.pumpAndSettle();

      final scanButton = find.text('Scanner pour payer');
      await tester.ensureVisible(scanButton);
      await tester.pumpAndSettle();
      await tester.tap(scanButton);
      await tester.pumpAndSettle();

      expect(terminalNavigator.scanCalls, 1);
      expect(find.text('Montant du paiement'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Montant en XOF'),
        '2500',
      );
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(qrRepository.receivedMerchantId, merchantId);
      expect(qrRepository.receivedAmount, 2500);
      expect(qrRepository.receivedCurrency, 'XOF');
      expect(qrRepository.receivedRequestId, requestId);

      expect(escrowRepository.getPublicEscrowCalls, 1);
      expect(escrowRepository.receivedPaymentToken, paymentToken);

      expect(
        find.text('Chargement du coffre-fort Escrow...'),
        findsNothing,
      );
      expect(escrowController.escrow, isNotNull);
      expect(escrowController.escrow!.paymentToken, paymentToken);
      expect(escrowController.escrow!.amount, 2500);
      expect(escrowController.escrow!.currency, 'XOF');
    },
  );
}
