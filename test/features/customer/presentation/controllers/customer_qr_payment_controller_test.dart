import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/domain/entities/qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/create_customer_qr_payment_invoice.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';

class MockCreateCustomerQrPaymentInvoice extends Mock
    implements CreateCustomerQrPaymentInvoice {}

void main() {
  const merchantId = '550e8400-e29b-41d4-a716-446655440000';
  const requestId = '550e8400-e29b-41d4-a716-446655440001';

  late MockCreateCustomerQrPaymentInvoice useCase;
  late CustomerQrPaymentController controller;

  QrPaymentInvoice makeInvoice() {
    return const QrPaymentInvoice(
      transactionId: 'transaction-1',
      escrowId: 'escrow-1',
      paymentToken: 'token-1',
      merchantId: merchantId,
      amount: 2500,
      currency: 'XOF',
      status: 'PENDING',
      alreadyExists: false,
    );
  }

  setUp(() {
    useCase = MockCreateCustomerQrPaymentInvoice();

    controller = CustomerQrPaymentController(
      createCustomerQrPaymentInvoice: useCase,
      requestIdGenerator: () => requestId,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  group('CustomerQrPaymentController', () {
    test('crÃ©e une facture avec les paramÃ¨tres attendus', () async {
      final invoice = makeInvoice();

      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) async => invoice);

      final result = await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      expect(result, same(invoice));
      expect(controller.invoice, same(invoice));
      expect(controller.state, CustomerQrPaymentState.created);
      expect(controller.isCreated, isTrue);
      expect(controller.errorMessage, isNull);

      verify(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).called(1);
    });

    test('normalise les espaces et la devise', () async {
      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) async => makeInvoice());

      await controller.createInvoice(
        merchantId: ' $merchantId ',
        amount: 2500,
        currency: ' xof ',
      );

      verify(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).called(1);
    });

    test('conserve le mÃªme request_id aprÃ¨s une erreur incertaine', () async {
      var calls = 0;

      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) async {
        calls++;

        if (calls == 1) {
          throw Exception('Connexion interrompue');
        }

        return makeInvoice();
      });

      final firstResult = await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      expect(firstResult, isNull);
      expect(controller.requiresVerification, isTrue);
      expect(controller.requestId, requestId);

      final secondResult = await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      expect(secondResult, isNotNull);
      expect(controller.isCreated, isTrue);
      expect(calls, 2);

      verify(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).called(2);
    });

    test('refuse de modifier les paramÃ¨tres aprÃ¨s une erreur incertaine',
        () async {
      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenThrow(Exception('RÃ©ponse serveur inconnue'));

      await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      final result = await controller.createInvoice(
        merchantId: merchantId,
        amount: 3000,
        currency: 'XOF',
      );

      expect(result, isNull);
      expect(controller.requiresVerification, isTrue);

      verify(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).called(1);
    });

    test('traite une erreur de validation comme une erreur rÃ©cupÃ©rable',
        () async {
      when(
        () => useCase(
          merchantId: merchantId,
          amount: 0,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenThrow(ArgumentError('Montant invalide'));

      final result = await controller.createInvoice(
        merchantId: merchantId,
        amount: 0,
        currency: 'XOF',
      );

      expect(result, isNull);
      expect(controller.hasError, isTrue);
      expect(controller.requiresVerification, isFalse);
      expect(controller.requestId, isNull);
      expect(controller.errorMessage, contains('Montant invalide'));
    });

    test('empÃªche une seconde crÃ©ation aprÃ¨s succÃ¨s', () async {
      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) async => makeInvoice());

      await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      final secondResult = await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      expect(secondResult, isNull);

      verify(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).called(1);
    });

    test('empÃªche deux crÃ©ations simultanÃ©es', () async {
      final completer = Completer<QrPaymentInvoice>();
      var calls = 0;

      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) {
        calls++;
        return completer.future;
      });

      final firstOperation = controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      final secondOperation = await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      expect(controller.isCreating, isTrue);
      expect(secondOperation, isNull);
      expect(calls, 1);

      completer.complete(makeInvoice());
      await firstOperation;

      expect(controller.isCreated, isTrue);
    });

    test('reset rÃ©initialise le parcours aprÃ¨s une crÃ©ation', () async {
      when(
        () => useCase(
          merchantId: merchantId,
          amount: 2500,
          currency: 'XOF',
          requestId: requestId,
        ),
      ).thenAnswer((_) async => makeInvoice());

      await controller.createInvoice(
        merchantId: merchantId,
        amount: 2500,
        currency: 'XOF',
      );

      controller.reset();

      expect(controller.state, CustomerQrPaymentState.initial);
      expect(controller.invoice, isNull);
      expect(controller.requestId, isNull);
      expect(controller.errorMessage, isNull);
    });
  });
}
