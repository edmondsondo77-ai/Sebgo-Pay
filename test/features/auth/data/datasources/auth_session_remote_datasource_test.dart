import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/data/datasources/auth_session_remote_datasource.dart';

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

http.Response jsonResponse(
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

SupabaseClient createClient(
  Future<http.Response> Function(http.Request) handler,
) {
  return SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    httpClient: MockClient(handler),
  );
}

Future<AuthSessionRemoteDataSource> createAuthenticatedDataSource({
  required Future<http.Response> Function(http.Request) handler,
}) async {
  final client = createClient((request) async {
    if (request.url.path == '/auth/v1/verify') {
      return jsonResponse(request, successAuthResponse);
    }
    return handler(request);
  });

  final dataSource = AuthSessionRemoteDataSource(client);

  await dataSource.verifyOtp(
    phone: testPhone,
    token: '123456',
  );

  return dataSource;
}

void main() {
  group('AuthSessionRemoteDataSource - sendOtp', () {
    test('envoie un OTP avec les paramètres attendus', () async {
      http.Request? capturedRequest;

      final client = createClient((request) async {
        capturedRequest = request;
        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      });

      final dataSource = AuthSessionRemoteDataSource(client);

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
      http.Request? capturedRequest;

      final client = createClient((request) async {
        capturedRequest = request;
        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      });

      final dataSource = AuthSessionRemoteDataSource(client);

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
      final client = createClient((request) async {
        return jsonResponse(
          request,
          {
            'code': 'sms_send_failed',
            'message': 'SMS unavailable',
          },
          statusCode: 400,
        );
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      await expectLater(
        dataSource.sendOtp(
          phone: testPhone,
          shouldCreateUser: false,
        ),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });

  group('AuthSessionRemoteDataSource - verifyOtp', () {
    test('vérifie le code OTP et établit une session', () async {
      http.Request? capturedRequest;

      final client = createClient((request) async {
        capturedRequest = request;
        return jsonResponse(request, successAuthResponse);
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      final result = await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(result, isTrue);
      expect(capturedRequest!.method, 'POST');
      expect(capturedRequest!.url.path, '/auth/v1/verify');

      final body = jsonDecode(capturedRequest!.body);
      expect(body['phone'], testPhone);
      expect(body['token'], '123456');
      expect(body['type'], 'sms');
    });

    test('retourne false lorsque la réponse ne contient pas de session',
        () async {
      final client = createClient((request) async {
        return jsonResponse(
          request,
          {'user': successAuthResponse['user']},
        );
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      final result = await dataSource.verifyOtp(
        phone: testPhone,
        token: '123456',
      );

      expect(result, isFalse);
    });

    test('convertit une erreur OTP en AuthenticationException', () async {
      final client = createClient((request) async {
        return jsonResponse(
          request,
          {
            'code': 'otp_expired',
            'message': 'Token has expired',
          },
          statusCode: 400,
        );
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      await expectLater(
        dataSource.verifyOtp(
          phone: testPhone,
          token: '000000',
        ),
        throwsA(isA<AuthenticationException>()),
      );
    });
  });

  group('AuthSessionRemoteDataSource - hasActiveSession', () {
    test('retourne false sans session active', () async {
      final client = createClient(
        (request) async => http.Response('{}', 200, request: request),
      );

      final dataSource = AuthSessionRemoteDataSource(client);

      expect(await dataSource.hasActiveSession(), isFalse);
    });

    test('retourne true avec une session active', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async => http.Response('{}', 200, request: request),
      );

      expect(await dataSource.hasActiveSession(), isTrue);
    });
  });

  group('AuthSessionRemoteDataSource - getCurrentUserRole', () {
    test('normalise le rôle MERCHANT en merchant', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, [
              {'role': 'MERCHANT'},
            ]);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.getCurrentUserRole(), 'merchant');
    });

    test('supprime les espaces autour du rôle', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, [
              {'role': ' CUSTOMER '},
            ]);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.getCurrentUserRole(), 'customer');
    });

    test('retourne null lorsque le profil est absent', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, []);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.getCurrentUserRole(), isNull);
    });

    test('retourne null sans utilisateur connecté', () async {
      var requestCount = 0;

      final client = createClient((request) async {
        requestCount++;
        return http.Response('{}', 200, request: request);
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      expect(await dataSource.getCurrentUserRole(), isNull);
      expect(requestCount, 0);
    });
  });

  group('AuthSessionRemoteDataSource - erreurs et rôles limites', () {
    test('retourne une chaîne vide lorsque le rôle ne contient que des espaces',
        () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, [
              {'role': '   '},
            ]);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.getCurrentUserRole(), '');
    });

    test('convertit une erreur PostgREST en ServerException', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(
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

      await expectLater(
        dataSource.getCurrentUserRole(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('AuthSessionRemoteDataSource - isCurrentUserActive', () {
    test('retourne true lorsque le compte est actif', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, [
              {'is_active': true},
            ]);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.isCurrentUserActive(), isTrue);
    });

    test('retourne false lorsque le compte est inactif', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, [
              {'is_active': false},
            ]);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.isCurrentUserActive(), isFalse);
    });

    test('retourne false lorsque le profil est absent', () async {
      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          if (request.url.path == '/rest/v1/profiles') {
            return jsonResponse(request, []);
          }
          return http.Response('{}', 404, request: request);
        },
      );

      expect(await dataSource.isCurrentUserActive(), isFalse);
    });

    test('retourne false sans utilisateur connecté', () async {
      var requestCount = 0;

      final client = createClient((request) async {
        requestCount++;
        return http.Response('{}', 200, request: request);
      });

      final dataSource = AuthSessionRemoteDataSource(client);

      expect(await dataSource.isCurrentUserActive(), isFalse);
      expect(requestCount, 0);
    });
  });

  group('AuthSessionRemoteDataSource - signOut', () {
    test('déconnecte correctement la session active', () async {
      final requests = <http.Request>[];

      final dataSource = await createAuthenticatedDataSource(
        handler: (request) async {
          requests.add(request);

          if (request.url.path == '/auth/v1/logout') {
            return http.Response('', 204, request: request);
          }

          return http.Response('{}', 404, request: request);
        },
      );

      await dataSource.signOut();

      final logoutRequest = requests.firstWhere(
        (request) => request.url.path == '/auth/v1/logout',
      );

      expect(logoutRequest.method, 'POST');
    });
  });
}
