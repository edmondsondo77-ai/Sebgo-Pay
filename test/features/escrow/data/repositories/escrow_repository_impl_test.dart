import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/escrow/data/datasources/escrow_remote_datasource.dart';
import 'package:sebgo_pay/features/escrow/data/repositories/escrow_repository_impl.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';

class MockEscrowRemoteDataSource extends Mock
    implements EscrowRemoteDataSource {}

void main() {
  late MockEscrowRemoteDataSource mockDataSource;
  late EscrowRepositoryImpl repository;

  const validToken = '123e4567-e89b-12d3-a456-426614174000';

  const escrowData = <String, dynamic>{
    'id': '550e8400-e29b-41d4-a716-446655440000',
    'payment_token': validToken,
    'amount': 15000,
    'currency': 'XOF',
    'status': 'PENDING',
    'action_type': 'PAYMENT_LINK',
    'channel': 'ORANGE_MONEY',
    'created_at': '2026-11-29T10:00:00.000Z',
  };

  const paymentData = <String, dynamic>{
    'status': 'PENDING',
    'reference': 'PAY-12345',
    'provider_transaction_id': 'PROVIDER-123',
    'redirect_url': 'https://example.com/pay',
    'expires_at': '2026-11-29T11:00:00.000Z',
    'payment_method': 'WAVE',
    'country': 'BF',
    'message': 'Paiement en attente',
  };

  setUp(() {
    mockDataSource = MockEscrowRemoteDataSource();
    repository = EscrowRepositoryImpl(mockDataSource);
  });

  group('EscrowRepositoryImpl - getPublicEscrow', () {
    test('récupère et convertit correctement une facture', () async {
      when(
        () => mockDataSource.getPublicEscrow(validToken),
      ).thenAnswer((_) async => escrowData);

      final result = await repository.getPublicEscrow(validToken);

      expect(result.id, escrowData['id']);
      expect(result.paymentToken, validToken);
      expect(result.amount, 15000.0);
      expect(result.currency, 'XOF');
      expect(result.status, EscrowStatus.pending);
      expect(result.actionType, 'PAYMENT_LINK');
      expect(result.channel, 'ORANGE_MONEY');
      expect(result.createdAt, isNotNull);

      verify(() => mockDataSource.getPublicEscrow(validToken)).called(1);
    });

    test('propage une erreur du DataSource', () async {
      when(
        () => mockDataSource.getPublicEscrow(validToken),
      ).thenThrow(
        const NetworkException(
          'Connexion indisponible',
          code: 'NETWORK_ERROR',
        ),
      );

      await expectLater(
        repository.getPublicEscrow(validToken),
        throwsA(isA<NetworkException>()),
      );
    });

    test('convertit un identifiant absent en ServerException', () async {
      when(
        () => mockDataSource.getPublicEscrow(validToken),
      ).thenAnswer(
        (_) async => {
          ...escrowData,
          'id': '',
        },
      );

      await expectLater(
        repository.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'INVALID_ESCROW_DATA',
          ),
        ),
      );
    });

    test('convertit un montant invalide en ServerException', () async {
      when(
        () => mockDataSource.getPublicEscrow(validToken),
      ).thenAnswer(
        (_) async => {
          ...escrowData,
          'amount': -100,
        },
      );

      await expectLater(
        repository.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'INVALID_ESCROW_DATA',
          ),
        ),
      );
    });
  });

  group('EscrowRepositoryImpl - initiatePayment', () {
    const parameters = {
      'paymentToken': validToken,
      'buyerPhone': '+22670000000',
      'countryCode': 'BF',
      'paymentMethod': 'WAVE',
    };

    test('initialise et convertit correctement une tentative', () async {
      when(
        () => mockDataSource.initiatePayment(
          paymentToken: parameters['paymentToken']!,
          buyerPhone: parameters['buyerPhone']!,
          countryCode: parameters['countryCode']!,
          paymentMethod: parameters['paymentMethod']!,
        ),
      ).thenAnswer((_) async => paymentData);

      final result = await repository.initiatePayment(
        paymentToken: parameters['paymentToken']!,
        buyerPhone: parameters['buyerPhone']!,
        countryCode: parameters['countryCode']!,
        paymentMethod: parameters['paymentMethod']!,
      );

      expect(result.status, PaymentAttemptStatus.pending);
      expect(result.reference, 'PAY-12345');
      expect(result.providerTransactionId, 'PROVIDER-123');
      expect(result.redirectUrl, 'https://example.com/pay');
      expect(result.expiresAt, isNotNull);
      expect(result.paymentMethod, 'WAVE');
      expect(result.country, 'BF');
      expect(result.message, 'Paiement en attente');

      verify(
        () => mockDataSource.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
      ).called(1);
    });

    test('convertit un statut absent en ServerException', () async {
      when(
        () => mockDataSource.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
      ).thenAnswer(
        (_) async => {
          ...paymentData,
          'status': '',
        },
      );

      await expectLater(
        repository.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'INVALID_PAYMENT_ATTEMPT_DATA',
          ),
        ),
      );
    });

    test('convertit une date expiration invalide en ServerException', () async {
      when(
        () => mockDataSource.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
      ).thenAnswer(
        (_) async => {
          ...paymentData,
          'expires_at': 'date-invalide',
        },
      );

      await expectLater(
        repository.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'INVALID_PAYMENT_ATTEMPT_DATA',
          ),
        ),
      );
    });

    test('propage une erreur du DataSource', () async {
      when(
        () => mockDataSource.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
      ).thenThrow(
        const NetworkException(
          'Connexion indisponible',
          code: 'NETWORK_ERROR',
        ),
      );

      await expectLater(
        repository.initiatePayment(
          paymentToken: validToken,
          buyerPhone: '+22670000000',
          countryCode: 'BF',
          paymentMethod: 'WAVE',
        ),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
