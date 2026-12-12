import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/auth/data/models/merchant_onboarding_request_model.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

void main() {
  group('MerchantOnboardingRequestModel', () {
    test('convertit correctement une réponse Supabase', () {
      final model = MerchantOnboardingRequestModel.fromMap({
        'request_id': 'request-001',
        'business_name': 'SebGo Boutique',
        'business_type': 'Commerce',
        'request_status': 'PENDING',
        'submitted_at': '2026-12-11T12:00:00.000Z',
        'rejection_reason': null,
      });

      expect(model, isA<MerchantOnboardingRequest>());
      expect(model.requestId, 'request-001');
      expect(model.businessName, 'SebGo Boutique');
      expect(model.businessType, 'Commerce');
      expect(model.requestStatus, 'PENDING');
      expect(model.submittedAt.toUtc(), DateTime.utc(2026, 12, 11, 12));
      expect(model.rejectionReason, isNull);
    });

    test('conserve le motif de rejet', () {
      final model = MerchantOnboardingRequestModel.fromMap({
        'request_id': 'request-002',
        'business_name': 'Atelier',
        'business_type': 'Artisanat',
        'request_status': 'REJECTED',
        'submitted_at': '2026-12-11T12:00:00.000Z',
        'rejection_reason': 'Dossier incomplet',
      });

      expect(model.requestStatus, 'REJECTED');
      expect(model.rejectionReason, 'Dossier incomplet');
    });

    test('rejette un identifiant manquant', () {
      expect(
        () => MerchantOnboardingRequestModel.fromMap({
          'business_name': 'Boutique',
          'business_type': 'Commerce',
          'request_status': 'PENDING',
          'submitted_at': '2026-12-11T12:00:00.000Z',
        }),
        throwsFormatException,
      );
    });

    test('rejette une date invalide', () {
      expect(
        () => MerchantOnboardingRequestModel.fromMap({
          'request_id': 'request-003',
          'business_name': 'Boutique',
          'business_type': 'Commerce',
          'request_status': 'PENDING',
          'submitted_at': 'date-invalide',
        }),
        throwsFormatException,
      );
    });
  });
}
