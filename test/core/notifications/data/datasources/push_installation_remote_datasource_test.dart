import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/notifications/data/datasources/push_installation_remote_datasource.dart';

const _userId = '123e4567-e89b-42d3-a456-426614174000';
const _phone = '+22670000000';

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

http.Response _response(
  http.Request request,
  Object body, {
  int status = 200,
}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
    request: request,
  );
}

Future<PushInstallationRemoteDataSource> _createDataSource(
  Future<http.Response> Function(http.Request) handler,
) async {
  final client = SupabaseClient(
    'https://example.supabase.co',
    'test-anon-key',
    httpClient: MockClient((request) async {
      if (request.url.path == '/auth/v1/verify') {
        return _response(request, _authResponse);
      }
      return handler(request);
    }),
  );

  await client.auth.verifyOTP(
    phone: _phone,
    token: '123456',
    type: OtpType.sms,
  );

  return PushInstallationRemoteDataSource(client);
}

void main() {
  group('PushInstallationRemoteDataSource', () {
    test('associe le FID avec la plateforme et le JWT courant', () async {
      http.Request? captured;

      final dataSource = await _createDataSource((request) async {
        captured = request;
        return _response(request, {'success': true});
      });

      await dataSource.register(
        fid: 'firebase-installation-123',
        platform: 'android',
      );

      expect(captured, isNotNull);
      expect(captured!.method, 'POST');
      expect(captured!.url.path, '/functions/v1/push-installation');
      expect(
        captured!.headers['authorization'],
        'Bearer test-access-token',
      );

      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['operation'], 'register');
      expect(body['fid'], 'firebase-installation-123');
      expect(body['platform'], 'android');
      expect(body.containsKey('user_id'), isFalse);
    });

    test('dissocie une installation précise', () async {
      http.Request? captured;

      final dataSource = await _createDataSource((request) async {
        captured = request;
        return _response(request, {'success': true});
      });

      await dataSource.unregister(fid: 'firebase-installation-456');

      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['operation'], 'unregister');
      expect(body['fid'], 'firebase-installation-456');
      expect(body.containsKey('user_id'), isFalse);
    });

    test('dissocie toutes les installations du compte courant', () async {
      http.Request? captured;

      final dataSource = await _createDataSource((request) async {
        captured = request;
        return _response(request, {
          'success': true,
          'operation': 'unregister_all',
          'unlinked_count': 2,
        });
      });

      await dataSource.unregisterAll();

      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body['operation'], 'unregister_all');
      expect(body.containsKey('fid'), isFalse);
      expect(body.containsKey('user_id'), isFalse);
    });
  });
}
