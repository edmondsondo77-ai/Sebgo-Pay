import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/terminal_remote_datasource.dart';

// Simulations des composants Supabase.
class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

// Exceptions simulées pour vérifier leur conversion.
class FakeFunctionException extends Fake implements FunctionException {
  FakeFunctionException(this._status);

  final int _status;

  @override
  int get status => _status;
}

class FakeAuthException extends Fake implements AuthException {}

class FakePostgrestException extends Fake implements PostgrestException {
  @override
  String? get code => 'DATABASE_ERROR';
}

User createTestUser({String id = 'user-test-001'}) {
  return User.fromJson({
    'id': id,
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
  })!;
}

void main() {
  late MockSupabaseClient mockSupabaseClient;
  late MockGoTrueClient mockAuth;
  late MockFunctionsClient mockFunctions;
  late TerminalRemoteDataSource dataSource;

  final payload = <String, dynamic>{
    'p_id': 'transaction-test-001',
    'p_amount': 1500.0,
    'p_currency': 'XOF',
    'p_action_type': 'share',
    'p_recipient_phone': null,
  };

  setUp(() {
    mockSupabaseClient = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockFunctions = MockFunctionsClient();

    when(() => mockSupabaseClient.auth).thenReturn(mockAuth);
    when(() => mockSupabaseClient.functions).thenReturn(mockFunctions);

    dataSource = TerminalRemoteDataSource(mockSupabaseClient);
  });

  group('TerminalRemoteDataSource', () {
    test(
      'refuse une opération lorsqu aucun utilisateur est connecté',
      () async {
        when(() => mockAuth.currentUser).thenReturn(null);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<AuthenticationException>().having(
              (error) => error.code,
              'code',
              'SESSION_REQUIRED',
            ),
          ),
        );

        verifyNever(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        );
      },
    );

    test(
      'refuse une opération lorsque l identifiant utilisateur est vide',
      () async {
        when(() => mockAuth.currentUser).thenReturn(
          createTestUser(id: ''),
        );

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<AuthenticationException>().having(
              (error) => error.code,
              'code',
              'SESSION_REQUIRED',
            ),
          ),
        );

        verifyNever(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        );
      },
    );

    test(
      'appelle l Edge Function avec le bon payload lorsque utilisateur connecté',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => const FunctionResponse(
            status: 200,
            data: {'success': true},
          ),
        );

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          completes,
        );

        final capturedBody = verify(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: captureAny(named: 'body'),
          ),
        ).captured.single as Map<String, dynamic>;

        expect(capturedBody, {
          ...payload,
          'p_merchant_id': 'user-test-001',
        });
      },
    );
    test(
      'retourne les données de la réponse lorsque success vaut true',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        const serverResponse = {
          'success': true,
          'transaction_id': 'transaction-server-001',
          'status': 'PENDING',
        };

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => const FunctionResponse(
            status: 200,
            data: serverResponse,
          ),
        );

        final result = await dataSource.executeTerminalAction(
          payload: payload,
        );

        expect(result, serverResponse);
      },
    );

    test(
      'ignore un p_merchant_id fourni dans le payload et utilise la session',
      () async {
        when(() => mockAuth.currentUser).thenReturn(
          createTestUser(id: 'merchant-authentifie-001'),
        );

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => const FunctionResponse(
            status: 200,
            data: {'success': true},
          ),
        );

        final forgedPayload = {
          ...payload,
          'p_merchant_id': 'merchant-usurpe-999',
        };

        await dataSource.executeTerminalAction(
          payload: forgedPayload,
        );

        final capturedBody = verify(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: captureAny(named: 'body'),
          ),
        ).captured.single as Map<String, dynamic>;

        expect(
          capturedBody['p_merchant_id'],
          'merchant-authentifie-001',
        );
        expect(
          capturedBody['p_merchant_id'],
          isNot('merchant-usurpe-999'),
        );
      },
    );
    test(
      'rejette une réponse serveur qui n est pas une Map',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => const FunctionResponse(
            status: 200,
            data: 'réponse invalide',
          ),
        );

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<ServerException>().having(
              (error) => error.code,
              'code',
              'INVALID_SERVER_RESPONSE',
            ),
          ),
        );
      },
    );

    test(
      'rejette une réponse avec success false',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenAnswer(
          (_) async => const FunctionResponse(
            status: 200,
            data: {
              'success': false,
              'error': 'Transaction refusée',
            },
          ),
        );

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<ServerException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_TRANSACTION_FAILED',
            ),
          ),
        );
      },
    );

    test(
      'convertit FunctionException en ServerException',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        final originalError = FakeFunctionException(500);

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenThrow(originalError);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<ServerException>()
                .having(
                  (error) => error.code,
                  'code',
                  'TERMINAL_FUNCTION_ERROR',
                )
                .having(
                  (error) => error.cause,
                  'cause',
                  same(originalError),
                ),
          ),
        );
      },
    );

    test(
      'convertit AuthException en AuthenticationException',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        final originalError = FakeAuthException();

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenThrow(originalError);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<AuthenticationException>()
                .having(
                  (error) => error.code,
                  'code',
                  'AUTHENTICATION_FAILED',
                )
                .having(
                  (error) => error.cause,
                  'cause',
                  same(originalError),
                ),
          ),
        );
      },
    );

    test(
      'convertit PostgrestException en ServerException',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        final originalError = FakePostgrestException();

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenThrow(originalError);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<ServerException>()
                .having(
                  (error) => error.code,
                  'code',
                  'DATABASE_ERROR',
                )
                .having(
                  (error) => error.cause,
                  'cause',
                  same(originalError),
                ),
          ),
        );
      },
    );

    test(
      'propage une exception inattendue sans la transformer',
      () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        final originalError = StateError('Erreur inattendue');

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenThrow(originalError);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(same(originalError)),
        );
      },
    );

    test('convertit une erreur HTTP 401 en AuthenticationException', () async {
      when(() => mockAuth.currentUser).thenReturn(createTestUser());

      final originalError = FakeFunctionException(401);

      when(
        () => mockFunctions.invoke(
          'terminal-transaction',
          body: any(named: 'body'),
        ),
      ).thenThrow(originalError);

      await expectLater(
        dataSource.executeTerminalAction(payload: payload),
        throwsA(
          isA<AuthenticationException>()
              .having(
                (error) => error.code,
                'code',
                'AUTHENTICATION_FAILED',
              )
              .having(
                (error) => error.cause,
                'cause',
                same(originalError),
              ),
        ),
      );
    });

    test('convertit une erreur HTTP 403 en AuthorizationException', () async {
      when(() => mockAuth.currentUser).thenReturn(createTestUser());

      final originalError = FakeFunctionException(403);

      when(
        () => mockFunctions.invoke(
          'terminal-transaction',
          body: any(named: 'body'),
        ),
      ).thenThrow(originalError);

      await expectLater(
        dataSource.executeTerminalAction(payload: payload),
        throwsA(
          isA<AuthorizationException>()
              .having(
                (error) => error.code,
                'code',
                'TERMINAL_FORBIDDEN',
              )
              .having(
                (error) => error.cause,
                'cause',
                same(originalError),
              ),
        ),
      );
    });

    for (final status in [400, 422]) {
      test('convertit une erreur HTTP $status en ValidationException',
          () async {
        when(() => mockAuth.currentUser).thenReturn(createTestUser());

        final originalError = FakeFunctionException(status);

        when(
          () => mockFunctions.invoke(
            'terminal-transaction',
            body: any(named: 'body'),
          ),
        ).thenThrow(originalError);

        await expectLater(
          dataSource.executeTerminalAction(payload: payload),
          throwsA(
            isA<ValidationException>()
                .having(
                  (error) => error.code,
                  'code',
                  'TERMINAL_VALIDATION_FAILED',
                )
                .having(
                  (error) => error.cause,
                  'cause',
                  same(originalError),
                ),
          ),
        );
      });
    }

    test('convertit un timeout en NetworkException', () async {
      when(() => mockAuth.currentUser).thenReturn(createTestUser());

      final originalError = TimeoutException('Délai dépassé');

      when(
        () => mockFunctions.invoke(
          'terminal-transaction',
          body: any(named: 'body'),
        ),
      ).thenThrow(originalError);

      await expectLater(
        dataSource.executeTerminalAction(payload: payload),
        throwsA(
          isA<NetworkException>()
              .having(
                (error) => error.code,
                'code',
                'TRANSACTION_RESULT_UNKNOWN',
              )
              .having(
                (error) => error.cause,
                'cause',
                same(originalError),
              ),
        ),
      );
    });
  });
}
