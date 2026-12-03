import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/terminal_attempt_local_datasource.dart';
import 'package:sebgo_pay/features/terminal/data/repositories/terminal_attempt_repository_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_attempt.dart';

class MockTerminalAttemptLocalDataSource extends Mock
    implements TerminalAttemptLocalDataSource {}

void main() {
  late MockTerminalAttemptLocalDataSource dataSource;
  late TerminalAttemptRepositoryImpl repository;

  const merchantId = 'merchant-123';

  const attempt = TerminalTransactionAttempt(
    merchantId: merchantId,
    transactionId: 'transaction-456',
    amount: 5000,
    currency: 'XOF',
    actionType: 'share',
    state: TerminalAttemptState.completed,
    transactionStatus: 'PENDING',
    paymentToken: 'payment-token-123',
    alreadyExists: true,
  );

  setUp(() {
    dataSource = MockTerminalAttemptLocalDataSource();
    repository = TerminalAttemptRepositoryImpl(dataSource);
  });

  group('TerminalAttemptRepositoryImpl', () {
    group('getAttempt', () {
      test('retourne null lorsqu aucune tentative existe', () async {
        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => null);

        final result = await repository.getAttempt(merchantId);

        expect(result, isNull);
      });

      test('reconstruit une tentative enregistrée', () async {
        final json = {
          'merchantId': merchantId,
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'completed',
          'transactionStatus': 'PENDING',
          'paymentToken': 'payment-token-123',
          'alreadyExists': true,
        };

        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => json.toString().replaceAllMapped(
                  RegExp(r'(\w+):'),
                  (match) => '"${match[1]}":',
                ));

        // Utilisation d'un JSON explicite pour éviter toute ambiguïté.
        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => '{"merchantId":"merchant-123",'
                '"transactionId":"transaction-456",'
                '"amount":5000,"currency":"XOF",'
                '"actionType":"share","state":"completed",'
                '"transactionStatus":"PENDING",'
                '"paymentToken":"payment-token-123",'
                '"alreadyExists":true}');

        final result = await repository.getAttempt(merchantId);

        expect(result, isNotNull);
        expect(result!.transactionId, attempt.transactionId);
        expect(result.paymentToken, attempt.paymentToken);
        expect(result.alreadyExists, isTrue);
      });

      test('refuse un JSON corrompu', () async {
        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => '{invalid-json');

        await expectLater(
          repository.getAttempt(merchantId),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_CORRUPTED',
            ),
          ),
        );
      });

      test('refuse un JSON qui ne représente pas un objet', () async {
        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => '["invalid"]');

        await expectLater(
          repository.getAttempt(merchantId),
          throwsA(isA<StorageException>()),
        );
      });

      test('refuse une tentative appartenant à un autre marchand', () async {
        when(() => dataSource.readAttempt(merchantId))
            .thenAnswer((_) async => '{"merchantId":"merchant-999",'
                '"transactionId":"transaction-456",'
                '"amount":5000,"currency":"XOF",'
                '"actionType":"share","state":"processing",'
                '"alreadyExists":false}');

        await expectLater(
          repository.getAttempt(merchantId),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_CORRUPTED',
            ),
          ),
        );
      });

      test('ne transforme pas une erreur de lecture en absence de tentative',
          () async {
        when(() => dataSource.readAttempt(merchantId))
            .thenThrow(Exception('Storage unavailable'));

        await expectLater(
          repository.getAttempt(merchantId),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_READ_FAILED',
            ),
          ),
        );
      });

      test('refuse un identifiant marchand vide', () async {
        await expectLater(
          repository.getAttempt(''),
          throwsA(isA<ValidationException>()),
        );

        verifyNever(() => dataSource.readAttempt(any()));
      });
    });

    group('saveAttempt', () {
      test('sérialise et enregistre la tentative', () async {
        when(
          () => dataSource.writeAttempt(
            merchantId: merchantId,
            value: any(named: 'value'),
          ),
        ).thenAnswer((_) async {});

        await repository.saveAttempt(attempt);

        final captured = verify(
          () => dataSource.writeAttempt(
            merchantId: merchantId,
            value: captureAny(named: 'value'),
          ),
        ).captured.single as String;

        expect(captured, contains('"transactionId":"transaction-456"'));
        expect(captured, contains('"paymentToken":"payment-token-123"'));
        expect(captured, contains('"alreadyExists":true'));
      });

      test('transforme une erreur d écriture en StorageException', () async {
        when(
          () => dataSource.writeAttempt(
            merchantId: merchantId,
            value: any(named: 'value'),
          ),
        ).thenThrow(Exception('Storage unavailable'));

        await expectLater(
          repository.saveAttempt(attempt),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_SAVE_FAILED',
            ),
          ),
        );
      });

      test('refuse un identifiant marchand vide', () async {
        const invalidAttempt = TerminalTransactionAttempt(
          merchantId: '',
          transactionId: 'transaction-456',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
          state: TerminalAttemptState.processing,
        );

        await expectLater(
          repository.saveAttempt(invalidAttempt),
          throwsA(isA<ValidationException>()),
        );

        verifyNever(
          () => dataSource.writeAttempt(
            merchantId: any(named: 'merchantId'),
            value: any(named: 'value'),
          ),
        );
      });
    });

    group('clearAttempt', () {
      test('supprime la tentative du marchand', () async {
        when(() => dataSource.deleteAttempt(merchantId))
            .thenAnswer((_) async {});

        await repository.clearAttempt(merchantId);

        verify(() => dataSource.deleteAttempt(merchantId)).called(1);
      });

      test('transforme une erreur de suppression en StorageException',
          () async {
        when(() => dataSource.deleteAttempt(merchantId))
            .thenThrow(Exception('Storage unavailable'));

        await expectLater(
          repository.clearAttempt(merchantId),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_DELETE_FAILED',
            ),
          ),
        );
      });
    });
  });
}
