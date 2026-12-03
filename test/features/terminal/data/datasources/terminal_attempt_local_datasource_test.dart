import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/terminal_attempt_local_datasource.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockFlutterSecureStorage storage;
  late TerminalAttemptLocalDataSource dataSource;

  const merchantId = 'merchant-123';
  const storageKey = 'sebgo_terminal_attempt_v1_merchant-123';

  setUp(() {
    storage = MockFlutterSecureStorage();
    dataSource = TerminalAttemptLocalDataSource(storage: storage);
  });

  group('TerminalAttemptLocalDataSource', () {
    group('readAttempt', () {
      test('lit les donnÃ©es avec la clÃ© du marchand', () async {
        when(() => storage.read(key: storageKey))
            .thenAnswer((_) async => '{"transactionId":"123"}');

        final result = await dataSource.readAttempt(merchantId);

        expect(result, '{"transactionId":"123"}');
        verify(() => storage.read(key: storageKey)).called(1);
      });

      test('retourne null lorsqu aucune tentative existe', () async {
        when(() => storage.read(key: storageKey)).thenAnswer((_) async => null);

        final result = await dataSource.readAttempt(merchantId);

        expect(result, isNull);
      });

      test('refuse un identifiant marchand vide', () async {
        expect(
          () => dataSource.readAttempt('  '),
          throwsArgumentError,
        );

        verifyNever(() => storage.read(key: any(named: 'key')));
      });
    });

    group('writeAttempt', () {
      test('enregistre les donnÃ©es avec la clÃ© du marchand', () async {
        when(
          () => storage.write(
            key: storageKey,
            value: '{"transactionId":"123"}',
          ),
        ).thenAnswer((_) async {});

        await dataSource.writeAttempt(
          merchantId: merchantId,
          value: '{"transactionId":"123"}',
        );

        verify(
          () => storage.write(
            key: storageKey,
            value: '{"transactionId":"123"}',
          ),
        ).called(1);
      });

      test('refuse une valeur vide', () async {
        expect(
          () => dataSource.writeAttempt(
            merchantId: merchantId,
            value: '',
          ),
          throwsArgumentError,
        );

        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
      });

      test('refuse un identifiant marchand vide', () async {
        expect(
          () => dataSource.writeAttempt(
            merchantId: '',
            value: '{"transactionId":"123"}',
          ),
          throwsArgumentError,
        );

        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
      });
    });

    group('deleteAttempt', () {
      test('supprime uniquement la clÃ© du marchand concernÃ©', () async {
        when(() => storage.delete(key: storageKey)).thenAnswer((_) async {});

        await dataSource.deleteAttempt(merchantId);

        verify(() => storage.delete(key: storageKey)).called(1);
      });

      test('refuse un identifiant marchand vide', () async {
        expect(
          () => dataSource.deleteAttempt(''),
          throwsArgumentError,
        );

        verifyNever(() => storage.delete(key: any(named: 'key')));
      });
    });

    group('Persistance entre instances', () {
      test('une nouvelle instance relit la tentative enregistree', () async {
        final values = <String, String>{};
        const json = '{"transactionId":"transaction-456"}';

        when(
          () => storage.write(
            key: storageKey,
            value: json,
          ),
        ).thenAnswer((_) async {
          values[storageKey] = json;
        });

        when(
          () => storage.read(key: storageKey),
        ).thenAnswer((_) async => values[storageKey]);

        await dataSource.writeAttempt(
          merchantId: merchantId,
          value: json,
        );

        final restartedDataSource = TerminalAttemptLocalDataSource(
          storage: storage,
        );

        final result = await restartedDataSource.readAttempt(merchantId);

        expect(result, json);
        expect(values[storageKey], json);
      });
    });
    group('Isolation des marchands', () {
      test('utilise des clÃ©s distinctes pour deux marchands', () async {
        const secondMerchantKey = 'sebgo_terminal_attempt_v1_merchant-456';

        when(() => storage.read(key: storageKey))
            .thenAnswer((_) async => 'attempt-1');

        when(() => storage.read(key: secondMerchantKey))
            .thenAnswer((_) async => 'attempt-2');

        final first = await dataSource.readAttempt('merchant-123');
        final second = await dataSource.readAttempt('merchant-456');

        expect(first, 'attempt-1');
        expect(second, 'attempt-2');

        verify(() => storage.read(key: storageKey)).called(1);
        verify(() => storage.read(key: secondMerchantKey)).called(1);
      });
    });

    group('Propagation des erreurs', () {
      test('propage une erreur de lecture', () async {
        when(() => storage.read(key: storageKey))
            .thenThrow(Exception('Storage unavailable'));

        expect(
          () => dataSource.readAttempt(merchantId),
          throwsException,
        );
      });

      test('propage une erreur d Ã©criture', () async {
        when(
          () => storage.write(
            key: storageKey,
            value: 'attempt',
          ),
        ).thenThrow(Exception('Storage unavailable'));

        expect(
          () => dataSource.writeAttempt(
            merchantId: merchantId,
            value: 'attempt',
          ),
          throwsException,
        );
      });
    });
  });
}
