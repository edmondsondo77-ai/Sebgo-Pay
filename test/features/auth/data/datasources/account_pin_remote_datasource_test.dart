import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/data/datasources/account_pin_remote_datasource.dart';

void main() {
  group('AccountPinRemoteDataSource', () {
    test('transmet le PIN au RPC verify_merchant_pin', () async {
      http.Request? capturedRequest;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            'true',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = AccountPinRemoteDataSource(client);

      final result = await dataSource.verifyAccountPin(pin: '2580');

      expect(result, isTrue);
      expect(capturedRequest, isNotNull);
      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/verify_merchant_pin',
      );
      expect(jsonDecode(capturedRequest!.body), {'p_pin': '2580'});
    });

    test('retourne false lorsque le PIN est incorrect', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            'false',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = AccountPinRemoteDataSource(client);

      expect(
        await dataSource.verifyAccountPin(pin: '0000'),
        isFalse,
      );
    });

    test('lève ServerException si la réponse du RPC est invalide', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            '"invalid"',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = AccountPinRemoteDataSource(client);

      await expectLater(
        dataSource.verifyAccountPin(pin: '2580'),
        throwsA(isA<ServerException>()),
      );
    });

    test('appelle le RPC has_account_pin_configured', () async {
      http.Request? capturedRequest;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            'true',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = AccountPinRemoteDataSource(client);

      expect(await dataSource.hasAccountPinConfigured(), isTrue);
      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/has_account_pin_configured',
      );
    });

    test('lève ServerException si le statut de configuration est invalide',
        () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            '"invalid"',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = AccountPinRemoteDataSource(client);

      await expectLater(
        dataSource.hasAccountPinConfigured(),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
