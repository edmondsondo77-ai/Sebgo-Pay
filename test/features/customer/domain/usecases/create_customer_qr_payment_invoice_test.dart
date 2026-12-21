import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/customer/domain/entities/qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/entities/merchant_qr_identity.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_qr_payment_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/create_customer_qr_payment_invoice.dart';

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
      transactionId: 'transaction-1',
      escrowId: 'escrow-1',
      paymentToken: 'token-1',
      merchantId: merchantId,
      amount: amount,
      currency: currency,
      status: 'PENDING',
      alreadyExists: false,
    );
  }
}

void main() {
  const merchantId = '550e8400-e29b-41d4-a716-446655440000';
  const requestId = '550e8400-e29b-41d4-a716-446655440001';

  late FakeCustomerQrPaymentRepository repository;
  late CreateCustomerQrPaymentInvoice useCase;

  setUp(() {
    repository = FakeCustomerQrPaymentRepository();
    useCase = CreateCustomerQrPaymentInvoice(repository);
  });

  group('CreateCustomerQrPaymentInvoice', () {
    test('transmet les paramÃ¨tres valides au repository', () async {
      final invoice = await useCase(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
        requestId: requestId,
      );

      expect(repository.receivedMerchantId, merchantId);
      expect(repository.receivedAmount, 2500);
      expect(repository.receivedCurrency, 'XOF');
      expect(repository.receivedRequestId, requestId);
      expect(invoice.amount, 2500);
      expect(invoice.isPending, isTrue);
    });

    test('normalise les espaces et la devise', () async {
      await useCase(
        merchantId: ' $merchantId ',
        amount: 1500,
        currency: ' xof ',
        requestId: ' $requestId ',
      );

      expect(repository.receivedMerchantId, merchantId);
      expect(repository.receivedCurrency, 'XOF');
      expect(repository.receivedRequestId, requestId);
    });

    test('accepte la devise XAF', () async {
      await useCase(
        merchantId: merchantId,
        amount: 1000,
        currency: 'XAF',
        requestId: requestId,
      );

      expect(repository.receivedCurrency, 'XAF');
    });

    test('refuse un identifiant marchand invalide', () {
      expect(
        () => useCase(
          merchantId: 'merchant-invalide',
          amount: 1000,
          currency: 'XOF',
          requestId: requestId,
        ),
        throwsArgumentError,
      );
    });

    test('refuse un requestId invalide', () {
      expect(
        () => useCase(
          merchantId: merchantId,
          amount: 1000,
          currency: 'XOF',
          requestId: 'invalid',
        ),
        throwsArgumentError,
      );
    });

    test('refuse un montant nul', () {
      expect(
        () => useCase(
          merchantId: merchantId,
          amount: 0,
          currency: 'XOF',
          requestId: requestId,
        ),
        throwsArgumentError,
      );
    });

    test('refuse un montant nÃ©gatif', () {
      expect(
        () => useCase(
          merchantId: merchantId,
          amount: -500,
          currency: 'XOF',
          requestId: requestId,
        ),
        throwsArgumentError,
      );
    });

    test('refuse une devise non prise en charge', () {
      expect(
        () => useCase(
          merchantId: merchantId,
          amount: 1000,
          currency: 'EUR',
          requestId: requestId,
        ),
        throwsArgumentError,
      );
    });
  });
}
