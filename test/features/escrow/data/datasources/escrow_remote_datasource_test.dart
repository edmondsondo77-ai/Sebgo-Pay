import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/escrow/data/datasources/escrow_remote_datasource.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

void main() {
  late MockSupabaseClient mockClient;
  late MockFunctionsClient mockFunctions;
  late EscrowRemoteDataSource dataSource;

  const validToken = '123e4567-e89b-12d3-a456-426614174000';

  void stubResponse(
    String functionName, {
    required int status,
    required dynamic data,
  }) {
    when(
      () => mockFunctions.invoke(
        functionName,
        body: any(named: 'body'),
      ),
    ).thenAnswer(
      (_) async => FunctionResponse(
        status: status,
        data: data,
      ),
    );
  }

  setUp(() {
    mockClient = MockSupabaseClient();
    mockFunctions = MockFunctionsClient();

    when(() => mockClient.functions).thenReturn(mockFunctions);

    dataSource = EscrowRemoteDataSource(mockClient);
  });

  group('EscrowRemoteDataSource - getPublicEscrow', () {
    test('rÃ©cupÃ¨re une facture et transmet le jeton normalisÃ©', () async {
      const escrow = {
        'id': '550e8400-e29b-41d4-a716-446655440000',
        'amount': 15000,
        'currency': 'XOF',
        'status': 'PENDING',
      };

      stubResponse(
        'get-public-escrow',
        status: 200,
        data: {'escrow': escrow},
      );

      final result = await dataSource.getPublicEscrow('  $validToken  ');

      expect(result, escrow);

      final capturedBody = verify(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: captureAny(named: 'body'),
        ),
      ).captured.single as Map<String, dynamic>;

      expect(capturedBody, {'token': validToken});
    });

    test('rejette un jeton vide sans appeler Supabase', () async {
      await expectLater(
        dataSource.getPublicEscrow('   '),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_PAYMENT_TOKEN',
          ),
        ),
      );

      verifyNever(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      );
    });

    test('rejette une rÃ©ponse sans objet escrow valide', () async {
      stubResponse(
        'get-public-escrow',
        status: 200,
        data: {'escrow': 'donnÃ©e invalide'},
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<BusinessException>().having(
            (error) => error.code,
            'code',
            'INVALID_ESCROW_RESPONSE',
          ),
        ),
      );
    });

    test('convertit le statut HTTP 401 en AuthenticationException', () async {
      stubResponse(
        'get-public-escrow',
        status: 401,
        data: {'code': 'SESSION_REQUIRED'},
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<AuthenticationException>().having(
            (error) => error.code,
            'code',
            'SESSION_REQUIRED',
          ),
        ),
      );
    });

    test('convertit le statut HTTP 403 en AuthorizationException', () async {
      stubResponse(
        'get-public-escrow',
        status: 403,
        data: {
          'error': {'code': 'ACCESS_DENIED'},
        },
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<AuthorizationException>().having(
            (error) => error.code,
            'code',
            'ACCESS_DENIED',
          ),
        ),
      );
    });

    test('convertit le statut HTTP 422 en ValidationException', () async {
      stubResponse(
        'get-public-escrow',
        status: 422,
        data: {'error': 'INVALID_TOKEN'},
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_TOKEN',
          ),
        ),
      );
    });

    test('convertit une erreur HTTP 500 en ServerException', () async {
      stubResponse(
        'get-public-escrow',
        status: 500,
        data: {'message': 'Erreur serveur'},
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'HTTP_500',
          ),
        ),
      );
    });

    test('rejette une rÃ©ponse HTTP rÃ©ussie qui nâ€™est pas une Map',
        () async {
      stubResponse(
        'get-public-escrow',
        status: 200,
        data: 'rÃ©ponse invalide',
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );
    });
  });

  group('EscrowRemoteDataSource - initiatePayment', () {
    test('transmet les paramÃ¨tres normalisÃ©s Ã  Edge Function', () async {
      const serverResponse = {
        'success': true,
        'status': 'PENDING',
        'payment_method': 'WAVE',
      };

      stubResponse(
        'initiate-escrow-payment',
        status: 200,
        data: serverResponse,
      );

      final result = await dataSource.initiatePayment(
        paymentToken: '  $validToken  ',
        buyerPhone: '  +22670000000  ',
        countryCode: ' bf ',
        paymentMethod: ' wave ',
      );

      expect(result, serverResponse);

      final capturedBody = verify(
        () => mockFunctions.invoke(
          'initiate-escrow-payment',
          body: captureAny(named: 'body'),
        ),
      ).captured.single as Map<String, dynamic>;

      expect(capturedBody, {
        'token': validToken,
        'buyer_phone': '+22670000000',
        'country_code': 'BF',
        'payment_method': 'WAVE',
      });
    });

    test('rejette les paramÃ¨tres invalides sans appeler Supabase', () async {
      Future<void> expectValidation({
        required String token,
        required String phone,
        required String country,
        required String method,
        required String expectedCode,
      }) async {
        await expectLater(
          dataSource.initiatePayment(
            paymentToken: token,
            buyerPhone: phone,
            countryCode: country,
            paymentMethod: method,
          ),
          throwsA(
            isA<ValidationException>().having(
              (error) => error.code,
              'code',
              expectedCode,
            ),
          ),
        );
      }

      await expectValidation(
        token: ' ',
        phone: '70000000',
        country: 'BF',
        method: 'WAVE',
        expectedCode: 'INVALID_PAYMENT_TOKEN',
      );

      await expectValidation(
        token: validToken,
        phone: ' ',
        country: 'BF',
        method: 'WAVE',
        expectedCode: 'INVALID_BUYER_PHONE',
      );

      await expectValidation(
        token: validToken,
        phone: '70000000',
        country: 'BFA',
        method: 'WAVE',
        expectedCode: 'UNSUPPORTED_COUNTRY',
      );

      await expectValidation(
        token: validToken,
        phone: '70000000',
        country: 'BF',
        method: ' ',
        expectedCode: 'PAYMENT_METHOD_REQUIRED',
      );

      verifyNever(
        () => mockFunctions.invoke(
          'initiate-escrow-payment',
          body: any(named: 'body'),
        ),
      );
    });
  });

  group('EscrowRemoteDataSource - erreurs techniques', () {
    test('convertit un dÃ©lai dÃ©passÃ© en NetworkException', () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(TimeoutException('DÃ©lai dÃ©passÃ©'));

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<NetworkException>().having(
            (error) => error.code,
            'code',
            'NETWORK_TIMEOUT',
          ),
        ),
      );
    });

    test('convertit une erreur inattendue en ServerException', () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(StateError('Erreur inattendue'));

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'REMOTE_CALL_FAILED',
          ),
        ),
      );
    });

    test('convertit FunctionException HTTP 401 en AuthenticationException',
        () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(
        const FunctionException(
          status: 401,
          details: {'code': 'SESSION_EXPIRED'},
        ),
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<AuthenticationException>().having(
            (error) => error.code,
            'code',
            'SESSION_EXPIRED',
          ),
        ),
      );
    });

    test('convertit FunctionException HTTP 403 avec code imbriqué', () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(
        const FunctionException(
          status: 403,
          details: {
            'error': {'code': 'ACCESS_DENIED'},
          },
        ),
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<AuthorizationException>().having(
            (error) => error.code,
            'code',
            'ACCESS_DENIED',
          ),
        ),
      );
    });

    test('convertit FunctionException HTTP 422 avec erreur textuelle',
        () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(
        const FunctionException(
          status: 422,
          details: {'error': 'INVALID_TOKEN'},
        ),
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_TOKEN',
          ),
        ),
      );
    });

    test('convertit FunctionException HTTP 500 sans code en ServerException',
        () async {
      when(
        () => mockFunctions.invoke(
          'get-public-escrow',
          body: any(named: 'body'),
        ),
      ).thenThrow(
        const FunctionException(
          status: 500,
          details: {'message': 'Erreur interne'},
        ),
      );

      await expectLater(
        dataSource.getPublicEscrow(validToken),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'HTTP_500',
          ),
        ),
      );
    });
  });
}
