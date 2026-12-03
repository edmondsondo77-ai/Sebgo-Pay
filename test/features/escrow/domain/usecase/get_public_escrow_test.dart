import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';

class FakeEscrowRepository implements EscrowRepository {
  String? receivedToken;
  int callCount = 0;
  Object? errorToThrow;

  @override
  Future<PublicEscrowEntity> getPublicEscrow(String paymentToken) async {
    callCount++;
    receivedToken = paymentToken;

    if (errorToThrow != null) {
      throw errorToThrow!;
    }

    return const PublicEscrowEntity(
      id: '550e8400-e29b-41d4-a716-446655440000',
      paymentToken: '123e4567-e89b-12d3-a456-426614174000',
      amount: 15000,
      currency: 'XOF',
      status: EscrowStatus.pending,
      actionType: 'PAYMENT_LINK',
      channel: 'WAVE',
    );
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  late FakeEscrowRepository repository;
  late GetPublicEscrow useCase;

  const validUuid = '123e4567-e89b-12d3-a456-426614174000';
  const validHexToken = '0123456789abcdef0123456789abcdef';

  setUp(() {
    repository = FakeEscrowRepository();
    useCase = GetPublicEscrow(repository);
  });

  group('GetPublicEscrow', () {
    test('accepte un jeton au format UUID', () async {
      final result = await useCase(validUuid);

      expect(result, isA<PublicEscrowEntity>());
      expect(result.amount, 15000);
      expect(repository.receivedToken, validUuid);
      expect(repository.callCount, 1);
    });

    test('accepte un jeton hexadÃ©cimal de 32 caractÃ¨res', () async {
      await useCase(validHexToken);

      expect(repository.receivedToken, validHexToken);
      expect(repository.callCount, 1);
    });

    test('supprime les espaces autour du jeton avant transmission', () async {
      await useCase('  $validUuid  ');

      expect(repository.receivedToken, validUuid);
      expect(repository.callCount, 1);
    });

    test('rejette un jeton vide ou composÃ© uniquement d espaces', () {
      expect(
        () => useCase('   '),
        throwsA(isA<ArgumentError>()),
      );

      expect(repository.callCount, 0);
    });

    test('rejette un jeton au format invalide', () {
      expect(
        () => useCase('token-invalide'),
        throwsA(isA<ArgumentError>()),
      );

      expect(repository.callCount, 0);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Erreur de rÃ©cupÃ©ration de facture');
      repository.errorToThrow = failure;

      await expectLater(
        useCase(validUuid),
        throwsA(same(failure)),
      );

      expect(repository.callCount, 1);
      expect(repository.receivedToken, validUuid);
    });
  });
}
