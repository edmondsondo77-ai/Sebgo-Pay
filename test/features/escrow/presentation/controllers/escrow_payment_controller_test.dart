import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';

class FakeEscrowRepository implements EscrowRepository {
  static const String validToken = '123e4567-e89b-12d3-a456-426614174000';

  int initiatePaymentCalls = 0;

  final List<Completer<PublicEscrowEntity>> escrowRequests = [];

  Object? initiatePaymentError;

  PublicEscrowEntity escrow = const PublicEscrowEntity(
    id: 'escrow-1',
    paymentToken: validToken,
    amount: 5000,
    currency: 'XOF',
    status: EscrowStatus.pending,
    actionType: 'PAYMENT_LINK',
  );

  PaymentAttemptEntity attempt = const PaymentAttemptEntity(
    status: PaymentAttemptStatus.pending,
    paymentMethod: 'WAVE_SN',
    country: 'SN',
  );

  @override
  Future<PublicEscrowEntity> getPublicEscrow(
    String paymentToken,
  ) {
    if (escrowRequests.isNotEmpty) {
      return escrowRequests.removeAt(0).future;
    }

    return Future.value(escrow);
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    initiatePaymentCalls++;

    if (initiatePaymentError != null) {
      throw initiatePaymentError!;
    }

    return attempt;
  }
}

void main() {
  late FakeEscrowRepository repository;
  late EscrowPaymentController controller;

  const token = FakeEscrowRepository.validToken;

  setUp(() {
    repository = FakeEscrowRepository();

    controller = EscrowPaymentController(
      getPublicEscrow: GetPublicEscrow(repository),
      initiateEscrowPayment: InitiateEscrowPayment(repository),
    );
  });

  tearDown(() {
    controller.dispose();
  });

  group('EscrowPaymentController', () {
    test('charge une facture payable et passe à ready', () async {
      await controller.loadEscrow(token);

      expect(controller.state, EscrowPaymentState.ready);
      expect(controller.escrow, isNotNull);
      expect(controller.errorMessage, isNull);
    });

    test('refuse une facture déjà réglée', () async {
      repository.escrow = const PublicEscrowEntity(
        id: 'escrow-1',
        paymentToken: token,
        amount: 5000,
        currency: 'XOF',
        status: EscrowStatus.completed,
        actionType: 'PAYMENT_LINK',
      );

      await controller.loadEscrow(token);

      expect(controller.state, EscrowPaymentState.error);
      expect(controller.escrow, isNull);
      expect(
        controller.errorMessage,
        contains('déjà été réglée'),
      );
    });

    test('initie un paiement et passe à pending', () async {
      await controller.loadEscrow(token);

      final result = await controller.submitPayment(
        paymentToken: token,
        buyerPhone: '+221770000000',
        countryCode: 'SN',
        paymentMethod: 'WAVE_SN',
      );

      expect(result, isNotNull);
      expect(controller.state, EscrowPaymentState.pending);
      expect(controller.paymentAttempt, isNotNull);
      expect(repository.initiatePaymentCalls, 1);
    });

    test('refuse un jeton différent de la facture chargée', () async {
      await controller.loadEscrow(token);

      final result = await controller.submitPayment(
        paymentToken: '123e4567-e89b-12d3-a456-426614174001',
        buyerPhone: '+221770000000',
        countryCode: 'SN',
        paymentMethod: 'WAVE_SN',
      );

      expect(result, isNull);
      expect(controller.state, EscrowPaymentState.ready);
      expect(
        controller.errorMessage,
        contains('ne correspond pas'),
      );
      expect(repository.initiatePaymentCalls, 0);
    });

    test(
      'ne relance pas un paiement lorsque le statut est pending',
      () async {
        await controller.loadEscrow(token);

        await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+221770000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        final secondResult = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+221770000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(secondResult, isNull);
        expect(repository.initiatePaymentCalls, 1);
      },
    );

    test(
      'exige une vérification après une erreur temporaire du serveur',
      () async {
        await controller.loadEscrow(token);

        repository.initiatePaymentError =
            Exception('Erreur temporaire du serveur');

        final result = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+22170000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(result, isNull);

        // Une erreur générique peut cacher une transaction déjà créée.
        expect(
          controller.state,
          EscrowPaymentState.verificationRequired,
        );

        expect(controller.paymentAttempt, isNull);
        expect(controller.isVerificationRequired, isTrue);

        expect(
          controller.errorMessage,
          contains('Erreur temporaire du serveur'),
        );

        expect(repository.initiatePaymentCalls, 1);

        // Une nouvelle soumission doit être bloquée.
        final secondResult = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+22170000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(secondResult, isNull);
        expect(repository.initiatePaymentCalls, 1);
      },
    );

    test(
      'revient à ready après une erreur de validation locale',
      () async {
        await controller.loadEscrow(token);

        // Le téléphone vide doit être rejeté par le UseCase
        // avant tout appel au dépôt.
        final result = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(result, isNull);
        expect(controller.state, EscrowPaymentState.ready);
        expect(controller.isReady, isTrue);
        expect(controller.paymentAttempt, isNull);
        expect(controller.errorMessage, isNotNull);

        // Aucune demande ne doit atteindre le dépôt.
        expect(repository.initiatePaymentCalls, 0);
      },
    );

    test(
      'exige une vérification pour une ArgumentError non classifiée',
      () async {
        await controller.loadEscrow(token);
        repository.initiatePaymentError = ArgumentError('Erreur inconnue');

        final result = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+22170000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(result, isNull);
        expect(
          controller.state,
          EscrowPaymentState.verificationRequired,
        );
        expect(repository.initiatePaymentCalls, 1);
      },
    );

    test('accepte un paiement confirmé et passe à succeeded', () async {
      await controller.loadEscrow(token);

      repository.attempt = const PaymentAttemptEntity(
        status: PaymentAttemptStatus.succeeded,
        paymentMethod: 'WAVE_SN',
        country: 'SN',
        reference: 'SEBGO-TEST-001',
        message: 'Paiement confirmé par le prestataire.',
      );

      final result = await controller.submitPayment(
        paymentToken: token,
        buyerPhone: '+22170000000',
        countryCode: 'SN',
        paymentMethod: 'WAVE_SN',
      );

      expect(result, isNotNull);
      expect(result!.status, PaymentAttemptStatus.succeeded);
      expect(controller.state, EscrowPaymentState.succeeded);
      expect(controller.isSucceeded, isTrue);
      expect(controller.paymentAttempt, isNotNull);
      expect(
        controller.paymentAttempt!.status,
        PaymentAttemptStatus.succeeded,
      );
      expect(repository.initiatePaymentCalls, 1);
    });

    test(
      'exige une vérification pour un statut inconnu et bloque le nouvel essai',
      () async {
        await controller.loadEscrow(token);

        repository.attempt = const PaymentAttemptEntity(
          status: PaymentAttemptStatus.unknown,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          reference: 'SEBGO-TEST-002',
          message: 'Statut retourné non reconnu.',
        );

        final result = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+22170000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(result, isNotNull);
        expect(result!.status, PaymentAttemptStatus.unknown);
        expect(
          controller.state,
          EscrowPaymentState.verificationRequired,
        );
        expect(controller.paymentAttempt, isNotNull);
        expect(controller.isVerificationRequired, isTrue);

        // Une nouvelle soumission ne doit pas créer une autre tentative.
        final secondResult = await controller.submitPayment(
          paymentToken: token,
          buyerPhone: '+22170000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        );

        expect(secondResult, isNull);
        expect(repository.initiatePaymentCalls, 1);
      },
    );

    test(
      'une ancienne réponse ne remplace pas la réponse la plus récente',
      () async {
        final firstRequest = Completer<PublicEscrowEntity>();
        final secondRequest = Completer<PublicEscrowEntity>();

        repository.escrowRequests
          ..add(firstRequest)
          ..add(secondRequest);

        final firstLoad = controller.loadEscrow(token);
        final secondLoad = controller.loadEscrow(token);

        // La deuxième requête retourne une facture payable.
        secondRequest.complete(repository.escrow);

        await secondLoad;

        expect(controller.state, EscrowPaymentState.ready);
        expect(controller.escrow?.status, EscrowStatus.pending);

        // La première requête retourne ensuite une facture réglée.
        // Sa réponse doit être ignorée.
        firstRequest.complete(
          const PublicEscrowEntity(
            id: 'old-escrow',
            paymentToken: token,
            amount: 5000,
            currency: 'XOF',
            status: EscrowStatus.completed,
            actionType: 'PAYMENT_LINK',
          ),
        );

        await firstLoad;

        expect(controller.state, EscrowPaymentState.ready);
        expect(controller.escrow?.status, EscrowStatus.pending);
      },
    );

    test(
      'ne notifie pas après dispose pendant un chargement',
      () async {
        final request = Completer<PublicEscrowEntity>();

        repository.escrowRequests.add(request);

        var notificationCount = 0;

        controller.addListener(() {
          notificationCount++;
        });

        final loadFuture = controller.loadEscrow(token);

        expect(notificationCount, 1);

        controller.dispose();

        request.complete(repository.escrow);

        await expectLater(loadFuture, completes);

        // Aucun nouveau notifyListeners après destruction.
        expect(notificationCount, 1);
        expect(controller.state, EscrowPaymentState.loading);
      },
    );

    test('ne fait rien après dispose', () async {
      controller.dispose();

      await controller.loadEscrow(token);

      expect(controller.state, EscrowPaymentState.initial);
    });
  });
}
