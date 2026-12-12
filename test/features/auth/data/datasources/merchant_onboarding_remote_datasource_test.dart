import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';

void main() {
  group('MerchantOnboardingRemoteDataSource', () {
    test('transmet les informations au RPC complete_merchant_onboarding',
        () async {
      http.Request? capturedRequest;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            '"request-id-001"',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      final result = await dataSource.completeMerchantOnboarding(
        businessName: 'SebGo Boutique',
        businessType: 'Commerce',
        registrationNumber: 'BF-001',
        businessDescription: 'Commerce général',
      );

      expect(result, 'request-id-001');
      expect(
        capturedRequest!.url.path,
        '/rest/v1/rpc/complete_merchant_onboarding',
      );

      final body = jsonDecode(capturedRequest!.body);

      expect(body['p_business_name'], 'SebGo Boutique');
      expect(body['p_business_type'], 'Commerce');
      expect(body['p_registration_number'], 'BF-001');
      expect(body['p_business_description'], 'Commerce général');
    });

    test('accepte les champs facultatifs null', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          final body = jsonDecode(request.body);

          expect(body['p_registration_number'], isNull);
          expect(body['p_business_description'], isNull);

          return http.Response(
            '"request-id-002"',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      final result = await dataSource.completeMerchantOnboarding(
        businessName: 'SebGo Boutique',
        businessType: 'Commerce',
      );

      expect(result, 'request-id-002');
    });

    test('lève ServerException si la réponse est vide', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            '""',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      await expectLater(
        dataSource.completeMerchantOnboarding(
          businessName: 'SebGo Boutique',
          businessType: 'Commerce',
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test('retourne true lorsque le RPC confirme la validation', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
        httpClient: MockClient((request) async {
          return http.Response(
            'true',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      expect(await dataSource.isMerchantOnboardingComplete(), isTrue);
    });

    test('retourne false lorsque le dossier marchand n’est pas validé',
        () async {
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

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      expect(await dataSource.isMerchantOnboardingComplete(), isFalse);
    });

    test('lève ServerException si le statut onboarding est invalide', () async {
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

      final dataSource = MerchantOnboardingRemoteDataSource(client);

      await expectLater(
        dataSource.isMerchantOnboardingComplete(),
        throwsA(isA<ServerException>()),
      );
    });

    test('convertit une erreur PostgREST en ServerException', () async {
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
        dataSource.completeMerchantOnboarding(
          businessName: 'SebGo Boutique',
          businessType: 'Commerce',
        ),
        throwsA(
          isA<ServerException>()
              .having((error) => error.code, 'code', '42501')
              .having(
                (error) => error.message,
                'message',
                'permission denied',
              ),
        ),
      );
    });
  });
}
