import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';

void main() {
  group('getMyMerchantOnboardingRequest', () {
    test('retourne null lorsquâ€™aucun dossier personnel existe', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      expect(await dataSource.getMyMerchantOnboardingRequest(), isNull);

      await client.dispose();
    });

    test('appelle le RPC personnel sans transmettre un user_id', () async {
      http.Request? capturedRequest;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          capturedRequest = request;

          return http.Response(
            jsonEncode([
              {
                'request_id': 'request-001',
                'business_name': 'SebGo Boutique',
                'business_type': 'Commerce',
                'request_status': 'PENDING',
                'submitted_at': '2026-12-11T12:00:00.000Z',
                'rejection_reason': null,
              }
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);
      final result = await dataSource.getMyMerchantOnboardingRequest();

      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/get_my_merchant_onboarding_request',
      );

      expect(capturedRequest!.method, 'POST');
      expect(
        capturedRequest!.body.toLowerCase(),
        isNot(contains('user_id')),
      );
      expect(
        capturedRequest!.body.toLowerCase(),
        isNot(contains('p_user_id')),
      );

      expect(result, isNotNull);
      expect(result!.requestId, 'request-001');
      expect(result.businessName, 'SebGo Boutique');
      expect(result.businessType, 'Commerce');
      expect(result.requestStatus, 'PENDING');
      expect(result.rejectionReason, isNull);

      await client.dispose();
    });

    test('convertit un refus Supabase en ServerException', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'code': '42501',
              'message': 'permission denied',
              'details': null,
              'hint': null,
            }),
            403,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      await expectLater(
        dataSource.getMyMerchantOnboardingRequest(),
        throwsA(
          isA<ServerException>().having(
            (error) => error.code,
            'code',
            '42501',
          ),
        ),
      );

      await client.dispose();
    });

    test('rejette une rÃ©ponse RPC invalide', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            '{"unexpected":true}',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      await expectLater(
        dataSource.getMyMerchantOnboardingRequest(),
        throwsA(isA<ServerException>()),
      );

      await client.dispose();
    });
  });
}
