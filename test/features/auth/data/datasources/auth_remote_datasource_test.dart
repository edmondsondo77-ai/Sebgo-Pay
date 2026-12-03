import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/data/datasources/auth_remote_datasource.dart';

const testPhone = '+22670000000';
const testUserId = '123e4567-e89b-42d3-a456-426614174000';

const successAuthResponse = {
  'access_token': 'test-access-token',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'test-refresh-token',
  'user': {
    'id': testUserId,
    'aud': 'authenticated',
    'role': 'authenticated',
    'phone': testPhone,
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

/// CrÃƒÂ©e un DataSource dont la session est automatiquement authentifiÃƒÂ©e
/// lorsque le test appelle verifyOtp.
AuthRemoteDataSource _authenticatedDataSource(
  Future<http.Response> Function(http.Request request) handler,
) {
  final httpClient = MockClient((request) async {
    if (request.url.path == '/auth/v1/verify') {
      return _jsonResponse(request, successAuthResponse);
    }

    return handler(request);
  });

  final client = SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    httpClient: httpClient,
  );

  return AuthRemoteDataSource(client);
}

void main() {
  group('AuthRemoteDataSource - sendOtp', () {
    late http.Request? capturedRequest;
    late AuthRemoteDataSource dataSource;

    setUp(() {
      capturedRequest = null;

      final httpClient = MockClient((request) async {
        capturedRequest = request;

        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      });

      final supabaseClient = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      dataSource = AuthRemoteDataSource(supabaseClient);
    });

    test('envoie un OTP pour un nouvel utilisateur', () async {
      await dataSource.sendOtp(
        phone: testPhone,
        shouldCreateUser: true,
      );

      expect(capturedRequest, isNotNull);
      expect(capturedRequest!.method, 'POST');
      expect(capturedRequest!.url.path, '/auth/v1/otp');

      final body = jsonDecode(capturedRequest!.body);

      expect(body['phone'], testPhone);
      expect(body['create_user'], isTrue);
    });

    test('envoie un OTP pour un utilisateur existant', () async {
      await dataSource.sendOtp(
        phone: testPhone,
        shouldCreateUser: false,
      );

      expect(capturedRequest, isNotNull);

      final body = jsonDecode(capturedRequest!.body);

      expect(body['phone'], testPhone);
      expect(body['create_user'], isFalse);
    });

    test('convertit une erreur Auth en AuthenticationException', () async {
      final httpClient = MockClient((request) async {
        return _jsonResponse(
          request,
          {
            'code': 'invalid_phone',
            'message': 'Invalid phone number',
          },
          statusCode: 400,
        );
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      final source = AuthRemoteDataSource(client);

      await expectLater(
        source.sendOtp(
          phone: testPhone,
          shouldCreateUser: true,
        ),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });

  group('AuthRemoteDataSource - verifyOtp', () {
    test('vÃƒÂ©rifie un OTP et retourne true avec une session', () async {
      http.Request? capturedRequest;

      final httpClient = MockClient((request) async {
        capturedRequest = request;

        return _jsonResponse(request, successAuthResponse);
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      final dataSource = AuthRemoteDataSource(client);

      final result = await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(result, isTrue);
      expect(capturedRequest, isNotNull);
      expect(capturedRequest!.method, 'POST');
      expect(capturedRequest!.url.path, '/auth/v1/verify');

      final body = jsonDecode(capturedRequest!.body);

      expect(body['phone'], testPhone);
      expect(body['token'], '123456');
      expect(body['type'], 'sms');
    });

    test('retourne false lorsque la rÃƒÂ©ponse ne contient aucune session',
        () async {
      final httpClient = MockClient((request) async {
        return _jsonResponse(
          request,
          {'user': successAuthResponse['user']},
        );
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      final dataSource = AuthRemoteDataSource(client);

      final result = await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(result, isFalse);
    });

    test('convertit une erreur Auth en AuthenticationException', () async {
      final httpClient = MockClient((request) async {
        return _jsonResponse(
          request,
          {
            'code': 'otp_expired',
            'message': 'Token has expired',
          },
          statusCode: 400,
        );
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      final dataSource = AuthRemoteDataSource(client);

      await expectLater(
        dataSource.verifyOtp(
          phone: testPhone,
          token: '000000',
        ),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });

  group('AuthRemoteDataSource - hasActiveSession', () {
    test('retourne false sans session active', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient(
          (request) async => http.Response('{}', 200, request: request),
        ),
      );

      final dataSource = AuthRemoteDataSource(client);

      expect(await dataSource.hasActiveSession(), isFalse);
    });

    test('retourne true avec une session active', () async {
      final dataSource = _authenticatedDataSource(
        (request) async => http.Response('{}', 200, request: request),
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.hasActiveSession(), isTrue);
    });
  });

  group('AuthRemoteDataSource - getCurrentUserRole', () {
    test('retourne merchant lorsque le profil contient MERCHANT', () async {
      final requests = <http.Request>[];

      final httpClient = MockClient((request) async {
        requests.add(request);

        if (request.url.path == '/auth/v1/verify') {
          return _jsonResponse(request, successAuthResponse);
        }

        if (request.url.path == '/rest/v1/profiles') {
          return _jsonResponse(request, [
            {'role': 'MERCHANT'},
          ]);
        }

        return http.Response('{}', 404, request: request);
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: httpClient,
      );

      final dataSource = AuthRemoteDataSource(client);

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      final role = await dataSource.getCurrentUserRole();

      expect(role, 'merchant');

      final profileRequest = requests.firstWhere(
        (request) => request.url.path == '/rest/v1/profiles',
      );

      expect(profileRequest.method, 'GET');
      expect(profileRequest.url.queryParameters['select'], 'role');
      expect(
        profileRequest.url.queryParameters['id'],
        'eq.$testUserId',
      );
      expect(
        profileRequest.headers['authorization'],
        'Bearer test-access-token',
      );
    });

    test('supprime les espaces autour du rÃ´le avant de le normaliser',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, [
              {'role': ' MERCHANT '},
            ]);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.getCurrentUserRole(), 'merchant');
    });

    test('retourne null lorsque le profil est inexistant', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, []);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.getCurrentUserRole(), isNull);
    });

    test('retourne null lorsqu aucun utilisateur n est connectÃƒÂ©', () async {
      var requestCount = 0;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requestCount++;
          return http.Response('{}', 200, request: request);
        }),
      );

      final dataSource = AuthRemoteDataSource(client);

      expect(await dataSource.getCurrentUserRole(), isNull);
      expect(requestCount, 0);
    });

    test('convertit une erreur PostgREST en ServerException', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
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
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      await expectLater(
        dataSource.getCurrentUserRole(),
        throwsA(isA<ServerException>()),
      );
    });
    test('retourne une chaîne vide lorsque le rôle ne contient que des espaces',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, [
              {'role': '   '},
            ]);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(phone: testPhone, token: '123456');

      expect(await dataSource.getCurrentUserRole(), '');
    });
  });

  group('AuthRemoteDataSource - isCurrentUserActive', () {
    test('retourne true lorsque le compte est actif', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, [
              {'is_active': true},
            ]);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.isCurrentUserActive(), isTrue);
    });

    test('retourne false lorsque le compte est inactif', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, [
              {'is_active': false},
            ]);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.isCurrentUserActive(), isFalse);
    });

    test('retourne false lorsque le profil est absent', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return _jsonResponse(request, []);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(await dataSource.isCurrentUserActive(), isFalse);
    });

    test('retourne false sans utilisateur connectÃƒÂ©', () async {
      var requestCount = 0;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          requestCount++;
          return http.Response('{}', 200, request: request);
        }),
      );

      final dataSource = AuthRemoteDataSource(client);

      expect(await dataSource.isCurrentUserActive(), isFalse);
      expect(requestCount, 0);
    });
  });

  group('AuthRemoteDataSource - signOut', () {
    test('dÃƒÂ©connecte correctement la session active', () async {
      final requests = <http.Request>[];

      final dataSource = _authenticatedDataSource(
        (request) async {
          requests.add(request);

          if (request.url.path == '/auth/v1/logout') {
            return http.Response('', 204, request: request);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      // La requÃƒÂªte de vÃƒÂ©rification OTP est interceptÃƒÂ©e par le helper.
      await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      await dataSource.signOut();

      final logoutRequest = requests.firstWhere(
        (request) => request.url.path == '/auth/v1/logout',
      );

      expect(logoutRequest.method, 'POST');
    });
  });

  group('AuthRemoteDataSource - isMerchantOnboardingComplete', () {
    test('retourne true lorsque le RPC confirme la validation', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path ==
              '/rest/v1/rpc/is_merchant_onboarding_complete') {
            return _jsonResponse(request, true);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.isMerchantOnboardingComplete(), isTrue);
    });

    test('lÃƒÂ¨ve ServerException lorsque la rÃƒÂ©ponse RPC est invalide',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path ==
              '/rest/v1/rpc/is_merchant_onboarding_complete') {
            return _jsonResponse(request, 'invalid');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await expectLater(
        dataSource.isMerchantOnboardingComplete(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('AuthRemoteDataSource - verifyAccountPin', () {
    test('vÃƒÂ©rifie correctement le PIN marchand', () async {
      http.Request? capturedRequest;

      final dataSource = _authenticatedDataSource(
        (request) async {
          capturedRequest = request;

          if (request.url.path == '/rest/v1/rpc/verify_merchant_pin') {
            return _jsonResponse(request, true);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      final result = await dataSource.verifyAccountPin(pin: '1234');

      expect(result, isTrue);
      expect(capturedRequest, isNotNull);
      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/verify_merchant_pin',
      );

      final body = jsonDecode(capturedRequest!.body);

      expect(body['p_pin'], '1234');
    });

    test('lÃƒÂ¨ve ServerException lorsque la rÃƒÂ©ponse RPC est invalide',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/verify_merchant_pin') {
            return _jsonResponse(request, 'invalid');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await expectLater(
        dataSource.verifyAccountPin(pin: '1234'),
        throwsA(isA<ServerException>()),
      );
    });
    test('retourne false lorsque le PIN saisi est incorrect', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/verify_merchant_pin') {
            return _jsonResponse(request, false);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.verifyAccountPin(pin: '0000'), isFalse);
    });
  });

  group('AuthRemoteDataSource - hasAccountPinConfigured', () {
    test('retourne true lorsque le PIN est configurÃƒÂ©', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/has_account_pin_configured') {
            return _jsonResponse(request, true);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.hasAccountPinConfigured(), isTrue);
    });

    test('lÃƒÂ¨ve ServerException lorsque la rÃƒÂ©ponse RPC est invalide',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/has_account_pin_configured') {
            return _jsonResponse(request, 'invalid');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await expectLater(
        dataSource.hasAccountPinConfigured(),
        throwsA(isA<ServerException>()),
      );
    });
    test('retourne false lorsque le compte ne possède pas encore de PIN',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/has_account_pin_configured') {
            return _jsonResponse(request, false);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.hasAccountPinConfigured(), isFalse);
    });
  });

  group('AuthRemoteDataSource - completeMerchantOnboarding', () {
    test('soumet correctement une demande onboarding marchand', () async {
      http.Request? capturedRequest;

      final dataSource = _authenticatedDataSource(
        (request) async {
          capturedRequest = request;

          if (request.url.path == '/rest/v1/rpc/complete_merchant_onboarding') {
            return _jsonResponse(request, 'request-id-001');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      final result = await dataSource.completeMerchantOnboarding(
        businessName: 'SebGo Boutique',
        businessType: 'Commerce',
        registrationNumber: 'BF-001',
        businessDescription: 'Commerce gÃƒÂ©nÃƒÂ©ral',
      );

      expect(result, 'request-id-001');
      expect(capturedRequest, isNotNull);

      final body = jsonDecode(capturedRequest!.body);

      expect(body['p_business_name'], 'SebGo Boutique');
      expect(body['p_business_type'], 'Commerce');
      expect(body['p_registration_number'], 'BF-001');
      expect(body['p_business_description'], 'Commerce gÃƒÂ©nÃƒÂ©ral');
    });

    test('accepte les champs facultatifs null', () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/complete_merchant_onboarding') {
            return _jsonResponse(request, 'request-id-002');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      final result = await dataSource.completeMerchantOnboarding(
        businessName: 'SebGo Boutique',
        businessType: 'Commerce',
      );

      expect(result, 'request-id-002');
    });

    test('lÃƒÂ¨ve ServerException lorsque la rÃƒÂ©ponse RPC est vide',
        () async {
      final dataSource = _authenticatedDataSource(
        (request) async {
          if (request.url.path == '/rest/v1/rpc/complete_merchant_onboarding') {
            return _jsonResponse(request, '');
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await expectLater(
        dataSource.completeMerchantOnboarding(
          businessName: 'SebGo Boutique',
          businessType: 'Commerce',
        ),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
