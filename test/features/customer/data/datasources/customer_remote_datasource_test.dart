import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/customer/data/datasources/customer_remote_datasource.dart';

const _phone = '+22670000000';
const _userId = '123e4567-e89b-42d3-a456-426614174000';

const _authResponse = {
  'access_token': 'test-access-token',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'test-refresh-token',
  'user': {
    'id': _userId,
    'aud': 'authenticated',
    'role': 'authenticated',
    'phone': _phone,
    'created_at': '2026-11-23T08:00:00.000Z',
    'app_metadata': {},
    'user_metadata': {},
  },
};

http.Response _jsonResponse(
  http.Request request,
  Object body, {
  int statusCode = 200,
}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json'},
    request: request,
  );
}

Future<CustomerRemoteDataSource> _authenticatedDataSource(
  Future<http.Response> Function(http.Request request) handler,
) async {
  final client = SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    httpClient: MockClient((request) async {
      if (request.url.path == '/auth/v1/verify') {
        return _jsonResponse(request, _authResponse);
      }

      return handler(request);
    }),
  );

  await client.auth.verifyOTP(
    phone: _phone,
    token: '123456',
    type: OtpType.sms,
  );

  return CustomerRemoteDataSource(client);
}

void main() {
  group('CustomerRemoteDataSource - getCurrentCustomerProfile', () {
    test('retourne le profil lorsque les informations sont complètes',
        () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(request, [
            {
              'full_name': 'Edmond Sondo',
              'country_code': 'BF',
              'currency': 'XOF',
            },
          ]);
        }

        return http.Response('{}', 404, request: request);
      });

      final profile = await source.getCurrentCustomerProfile();

      expect(profile, isNotNull);
      expect(profile!.fullName, 'Edmond Sondo');
      expect(profile.countryCode, 'BF');
      expect(profile.currency, 'XOF');
    });

    test('retourne null lorsque le profil est absent', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(request, []);
        }

        return http.Response('{}', 404, request: request);
      });

      expect(await source.getCurrentCustomerProfile(), isNull);
    });

    test('retourne null lorsque le profil est incomplet', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(request, [
            {
              'full_name': 'Edmond Sondo',
              'country_code': '',
              'currency': 'XOF',
            },
          ]);
        }

        return http.Response('{}', 404, request: request);
      });

      expect(await source.getCurrentCustomerProfile(), isNull);
    });

    test('retourne null lorsque le profil contient un type invalide', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(request, [
            {
              'full_name': 123,
              'country_code': 'BF',
              'currency': 'XOF',
            },
          ]);
        }

        return http.Response('{}', 404, request: request);
      });

      expect(await source.getCurrentCustomerProfile(), isNull);
    });
    test('retourne null sans utilisateur connecté', () async {
      var requestCount = 0;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requestCount++;
          return http.Response('{}', 200, request: request);
        }),
      );

      final source = CustomerRemoteDataSource(client);

      expect(await source.getCurrentCustomerProfile(), isNull);
      expect(requestCount, 0);
    });

    test('convertit une AuthException en AuthenticationException', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          throw const AuthException('Session expirée');
        }

        return http.Response('{}', 404, request: request);
      });

      await expectLater(
        source.getCurrentCustomerProfile(),
        throwsA(
          isA<AuthenticationException>().having(
            (error) => error.message,
            'message',
            'Session expirée',
          ),
        ),
      );
    });
    test('convertit une erreur PostgREST en ServerException', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(
            request,
            {
              'code': '500',
              'message': 'Internal server error',
              'details': 'Database unavailable',
              'hint': null,
            },
            statusCode: 500,
          );
        }

        return http.Response('{}', 404, request: request);
      });

      await expectLater(
        source.getCurrentCustomerProfile(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('CustomerRemoteDataSource - completeCustomerRegistration', () {
    test('appelle la RPC avec tous les paramètres attendus', () async {
      http.Request? capturedRequest;

      final source = await _authenticatedDataSource((request) async {
        capturedRequest = request;

        if (request.url.path == '/rest/v1/rpc/complete_customer_registration') {
          return _jsonResponse(request, true);
        }

        return http.Response('{}', 404, request: request);
      });

      await source.completeCustomerRegistration(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
        pin: '1234',
      );

      expect(capturedRequest, isNotNull);
      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/complete_customer_registration',
      );

      final body = jsonDecode(capturedRequest!.body);

      expect(body['p_full_name'], 'Edmond Sondo');
      expect(body['p_country_code'], 'BF');
      expect(body['p_currency'], 'XOF');
      expect(body['p_pin'], '1234');
    });

    test('convertit une erreur PostgREST de la RPC en ServerException',
        () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/rpc/complete_customer_registration') {
          return _jsonResponse(
            request,
            {
              'code': 'CUSTOMER_REGISTRATION_ERROR',
              'message': 'Customer registration failed',
              'details': 'Database operation failed',
              'hint': null,
            },
            statusCode: 500,
          );
        }

        return http.Response('{}', 404, request: request);
      });

      await expectLater(
        source.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'CUSTOMER_REGISTRATION_ERROR',
          ),
        ),
      );
    });
    test('lève ServerException si la RPC retourne false', () async {
      final source = await _authenticatedDataSource((request) async {
        if (request.url.path == '/rest/v1/rpc/complete_customer_registration') {
          return _jsonResponse(request, false);
        }

        return http.Response('{}', 404, request: request);
      });

      await expectLater(
        source.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            'CUSTOMER_REGISTRATION_FAILED',
          ),
        ),
      );
    });
  });
}
