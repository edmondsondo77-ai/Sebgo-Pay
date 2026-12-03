import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/features/terminal/data/datasources/paxity_remote_datasource.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

User createTestUser() {
  return User.fromJson({
    'id': 'user-test-001',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'aud': 'authenticated',
    'created_at': '2026-01-01T00:00:00Z',
  })!;
}

Session createTestSession({String accessToken = 'test-access-token'}) {
  return Session(
    accessToken: accessToken,
    tokenType: 'bearer',
    user: createTestUser(),
  );
}

void main() {
  late MockSupabaseClient mockClient;
  late MockGoTrueClient mockAuth;
  late MockFunctionsClient mockFunctions;
  late PaxityRemoteDataSource dataSource;

  setUp(() {
    mockClient = MockSupabaseClient();
    mockAuth = MockGoTrueClient();
    mockFunctions = MockFunctionsClient();

    when(() => mockClient.auth).thenReturn(mockAuth);
    when(() => mockClient.functions).thenReturn(mockFunctions);

    dataSource = PaxityRemoteDataSource(
      supabaseClient: mockClient,
    );
  });

  void authenticate({String accessToken = 'test-access-token'}) {
    when(() => mockAuth.currentSession).thenReturn(
      createTestSession(accessToken: accessToken),
    );
  }

  void stubResponse({
    required int status,
    required dynamic data,
  }) {
    when(
      () => mockFunctions.invoke(
        'paxity-proxy',
        body: any(named: 'body'),
      ),
    ).thenAnswer(
      (_) async => FunctionResponse(
        status: status,
        data: data,
      ),
    );
  }

  group('PaxityRemoteDataSource - validation', () {
    test('rejette un montant nul', () async {
      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 0,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsArgumentError,
      );

      verifyNever(
        () => mockFunctions.invoke(
          'paxity-proxy',
          body: any(named: 'body'),
        ),
      );
    });

    test('rejette un montant négatif ou non fini', () async {
      for (final amount in [-100.0, double.nan, double.infinity]) {
        await expectLater(
          dataSource.createPaymentTransaction(
            amount: amount,
            currency: 'XOF',
            description: 'Paiement test',
          ),
          throwsArgumentError,
        );
      }
    });

    test('rejette un code devise invalide', () async {
      authenticate();

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF1',
          description: 'Paiement test',
        ),
        throwsArgumentError,
      );
    });

    test('rejette une description vide', () async {
      authenticate();

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: '   ',
        ),
        throwsArgumentError,
      );
    });

    test('rejette une description supérieure à 200 caractères', () async {
      authenticate();

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'A' * 201,
        ),
        throwsArgumentError,
      );
    });

    test('refuse une session absente', () async {
      when(() => mockAuth.currentSession).thenReturn(null);

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsStateError,
      );

      verifyNever(
        () => mockFunctions.invoke(
          'paxity-proxy',
          body: any(named: 'body'),
        ),
      );
    });

    test('refuse un access token vide', () async {
      authenticate(accessToken: '');

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsStateError,
      );
    });
  });

  group('PaxityRemoteDataSource - appel distant', () {
    test('appelle paxity-proxy avec les paramètres normalisés', () async {
      authenticate();

      stubResponse(
        status: 200,
        data: {
          'success': true,
          'redirect_url': 'https://example.com/pay',
        },
      );

      final result = await dataSource.createPaymentTransaction(
        amount: 1500,
        currency: ' xof ',
        description: '  Paiement SebGo  ',
      );

      expect(result['success'], isTrue);

      final capturedBody = verify(
        () => mockFunctions.invoke(
          'paxity-proxy',
          body: captureAny(named: 'body'),
        ),
      ).captured.single as Map<String, dynamic>;

      expect(capturedBody, {
        'amount': 1500,
        'currency': 'XOF',
        'description': 'Paiement SebGo',
      });
    });

    test('accepte le statut HTTP 201', () async {
      authenticate();

      stubResponse(
        status: 201,
        data: {'success': true},
      );

      final result = await dataSource.createPaymentTransaction(
        amount: 1500,
        currency: 'XOF',
        description: 'Paiement test',
      );

      expect(result, {'success': true});
    });

    test('rejette un statut HTTP différent de 200 et 201', () async {
      authenticate();

      stubResponse(
        status: 400,
        data: {'error': 'Requête invalide'},
      );

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsStateError,
      );
    });

    test('rejette une réponse qui ne contient pas une Map', () async {
      authenticate();

      stubResponse(
        status: 200,
        data: 'réponse invalide',
      );

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsFormatException,
      );
    });

    test('transforme une FunctionException en erreur applicative', () async {
      authenticate();

      when(
        () => mockFunctions.invoke(
          'paxity-proxy',
          body: any(named: 'body'),
        ),
      ).thenThrow(
        const FunctionException(
          status: 500,
          details: {'message': 'Paxity indisponible'},
          reasonPhrase: 'Internal Server Error',
        ),
      );

      await expectLater(
        dataSource.createPaymentTransaction(
          amount: 1500,
          currency: 'XOF',
          description: 'Paiement test',
        ),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            allOf(
              contains('Erreur Edge Function Paxity'),
              contains('500'),
              contains('Paxity indisponible'),
            ),
          ),
        ),
      );
    });
    test('accepte une description de exactement 200 caractères', () async {
      authenticate();

      stubResponse(
        status: 200,
        data: {'success': true},
      );

      final result = await dataSource.createPaymentTransaction(
        amount: 1500,
        currency: 'XOF',
        description: 'A' * 200,
      );

      expect(result['success'], isTrue);
    });
  });
}
