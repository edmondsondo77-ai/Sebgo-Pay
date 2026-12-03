import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/terminal/data/datasources/terminal_remote_datasource.dart';
import 'package:sebgo_pay/features/terminal/data/repositories/terminal_repository_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_entity.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_result.dart';

/// Faux RemoteDataSource : aucune communication réelle avec Supabase.
class FakeTerminalRemoteDataSource implements TerminalRemoteDataSource {
  Map<String, dynamic>? receivedPayload;
  Object? errorToThrow;

  int callCount = 0;

  Map<String, dynamic> response = {
    'success': true,
    'transaction_id': 'transaction-test-001',
    'status': 'PENDING',
    'payment_token': 'backend-payment-token',
    'already_exists': false,
  };

  @override
  Future<Map<String, dynamic>> executeTerminalAction({
    required Map<String, dynamic> payload,
  }) async {
    callCount++;
    receivedPayload = payload;

    if (errorToThrow != null) {
      throw errorToThrow!;
    }

    return response;
  }
}

void main() {
  late FakeTerminalRemoteDataSource fakeRemoteDataSource;
  late TerminalRepositoryImpl repository;

  setUp(() {
    fakeRemoteDataSource = FakeTerminalRemoteDataSource();
    repository = TerminalRepositoryImpl(fakeRemoteDataSource);
  });

  group('TerminalRepositoryImpl', () {
    test('convertit correctement une entité et transmet le payload', () async {
      final transaction = TerminalTransactionEntity(
        id: 'transaction-test-001',
        amount: 1500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      final result = await repository.executeTerminalAction(transaction);

      expect(fakeRemoteDataSource.callCount, 1);

      expect(fakeRemoteDataSource.receivedPayload, {
        'p_id': 'transaction-test-001',
        'p_amount': 1500.0,
        'p_currency': 'XOF',
        'p_action_type': 'share',
        'p_recipient_phone': null,
      });

      expect(result, isA<TerminalTransactionResult>());
      expect(result.transactionId, 'transaction-test-001');
      expect(result.status, 'PENDING');
      expect(result.paymentToken, 'backend-payment-token');
      expect(result.alreadyExists, isFalse);
    });

    test('transmet correctement le numéro bénéficiaire pour une opération P2P',
        () async {
      fakeRemoteDataSource.response = {
        'success': true,
        'transaction_id': 'transaction-p2p-001',
        'status': 'PENDING',
        'payment_token': null,
        'already_exists': false,
      };

      final transaction = TerminalTransactionEntity(
        id: 'transaction-p2p-001',
        amount: 2500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionP2pTransfer,
        recipientPhone: '+22670123456',
      );

      final result = await repository.executeTerminalAction(transaction);

      expect(fakeRemoteDataSource.receivedPayload, {
        'p_id': 'transaction-p2p-001',
        'p_amount': 2500.0,
        'p_currency': 'XOF',
        'p_action_type': 'p2p_transfer',
        'p_recipient_phone': '+22670123456',
      });

      expect(result.transactionId, 'transaction-p2p-001');
      expect(result.status, 'PENDING');
      expect(result.paymentToken, isNull);
    });

    test('transmet les valeurs facultatives nulles dans le payload', () async {
      fakeRemoteDataSource.response = {
        'success': true,
        'transaction_id': 'transaction-test-002',
        'status': 'PENDING',
        'payment_token': null,
        'already_exists': false,
      };

      final transaction = TerminalTransactionEntity(
        id: 'transaction-test-002',
        amount: 500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionScanner,
      );

      await repository.executeTerminalAction(transaction);

      expect(
        fakeRemoteDataSource.receivedPayload!['p_recipient_phone'],
        isNull,
      );

      expect(
        fakeRemoteDataSource.receivedPayload,
        isNot(contains('p_payment_token')),
      );
    });

    test('propage correctement une exception du RemoteDataSource', () async {
      final transaction = TerminalTransactionEntity(
        id: 'transaction-error-001',
        amount: 1000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      final expectedError = StateError('Erreur de communication');

      fakeRemoteDataSource.errorToThrow = expectedError;

      await expectLater(
        repository.executeTerminalAction(transaction),
        throwsA(same(expectedError)),
      );

      expect(fakeRemoteDataSource.callCount, 1);
    });

    test('ne modifie pas les informations de l’entité lors de la conversion',
        () async {
      fakeRemoteDataSource.response = {
        'success': true,
        'transaction_id': 'transaction-test-003',
        'status': 'PENDING',
        'payment_token': null,
        'already_exists': false,
      };

      final transaction = TerminalTransactionEntity(
        id: 'transaction-test-003',
        amount: 3500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionP2p,
        recipientPhone: '+22676000000',
      );

      await repository.executeTerminalAction(transaction);

      expect(transaction.id, 'transaction-test-003');
      expect(transaction.amount, 3500);
      expect(transaction.currency, 'XOF');
      expect(transaction.actionType, 'p2p');
      expect(transaction.recipientPhone, '+22676000000');
    });

    test('reconnaît une transaction déjà enregistrée', () async {
      fakeRemoteDataSource.response = {
        'success': true,
        'transaction_id': 'transaction-existing-001',
        'status': 'PENDING',
        'payment_token': 'existing-payment-token',
        'already_exists': true,
      };

      final transaction = TerminalTransactionEntity(
        id: 'transaction-existing-001',
        amount: 2000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      final result = await repository.executeTerminalAction(transaction);

      expect(result.transactionId, 'transaction-existing-001');
      expect(result.alreadyExists, isTrue);
      expect(result.paymentToken, 'existing-payment-token');
    });

    group('validation de la réponse distante', () {
      TerminalTransactionEntity createTransaction() {
        return TerminalTransactionEntity(
          id: 'transaction-invalid-response',
          amount: 1000,
          currency: 'XOF',
          actionType: TerminalTransactionEntity.actionShare,
        );
      }

      test('rejette une réponse sans identifiant de transaction', () async {
        fakeRemoteDataSource.response = {
          'success': true,
          'status': 'PENDING',
          'payment_token': null,
          'already_exists': false,
        };

        await expectLater(
          repository.executeTerminalAction(createTransaction()),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Identifiant de transaction absent ou invalide.',
            ),
          ),
        );

        expect(fakeRemoteDataSource.callCount, 1);
      });

      test('rejette une réponse avec un statut absent ou vide', () async {
        fakeRemoteDataSource.response = {
          'success': true,
          'transaction_id': 'transaction-invalid-response',
          'status': '',
          'payment_token': null,
          'already_exists': false,
        };

        await expectLater(
          repository.executeTerminalAction(createTransaction()),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Statut de transaction absent ou invalide.',
            ),
          ),
        );
      });

      test('rejette une réponse avec already_exists d’un type incorrect',
          () async {
        fakeRemoteDataSource.response = {
          'success': true,
          'transaction_id': 'transaction-invalid-response',
          'status': 'PENDING',
          'payment_token': null,
          'already_exists': 'false',
        };

        await expectLater(
          repository.executeTerminalAction(createTransaction()),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Indicateur already_exists absent ou invalide.',
            ),
          ),
        );
      });

      test('rejette un jeton de paiement qui n’est pas une chaîne', () async {
        fakeRemoteDataSource.response = {
          'success': true,
          'transaction_id': 'transaction-invalid-response',
          'status': 'PENDING',
          'payment_token': 12345,
          'already_exists': false,
        };

        await expectLater(
          repository.executeTerminalAction(createTransaction()),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'Jeton de paiement invalide.',
            ),
          ),
        );
      });
    });
  });
}
