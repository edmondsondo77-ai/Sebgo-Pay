import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/admin/data/models/merchant_application_model.dart';

void main() {
  Map<String, dynamic> validMap() {
    return {
      'request_id': 'request-001',
      'user_id': 'user-001',
      'business_name': 'Commerce A',
      'business_type': 'RETAIL',
      'registration_number': 'REG-001',
      'business_description': 'Description du commerce',
      'request_status': 'PENDING',
      'submitted_at': '2026-12-06T10:00:00.000Z',
      'reviewed_at': '2026-12-06T11:00:00.000Z',
      'reviewed_by': 'admin-001',
      'rejection_reason': 'Dossier incomplet',
    };
  }

  group('MerchantApplicationModel.fromMap', () {
    test('convertit correctement une reponse complete', () {
      final model = MerchantApplicationModel.fromMap(validMap());

      expect(model.requestId, 'request-001');
      expect(model.userId, 'user-001');
      expect(model.businessName, 'Commerce A');
      expect(model.businessType, 'RETAIL');
      expect(model.registrationNumber, 'REG-001');
      expect(model.businessDescription, 'Description du commerce');
      expect(model.requestStatus, 'PENDING');
      expect(model.submittedAt, DateTime.utc(2026, 12, 6, 10));
      expect(model.reviewedAt, DateTime.utc(2026, 12, 6, 11));
      expect(model.reviewedBy, 'admin-001');
      expect(model.rejectionReason, 'Dossier incomplet');
    });

    test('accepte les champs facultatifs a null', () {
      final map = validMap()
        ..['registration_number'] = null
        ..['business_description'] = null
        ..['reviewed_at'] = null
        ..['reviewed_by'] = null
        ..['rejection_reason'] = null;

      final model = MerchantApplicationModel.fromMap(map);

      expect(model.registrationNumber, isNull);
      expect(model.businessDescription, isNull);
      expect(model.reviewedAt, isNull);
      expect(model.reviewedBy, isNull);
      expect(model.rejectionReason, isNull);
    });

    test('normalise les champs obligatoires espaces', () {
      final map = validMap()
        ..['request_id'] = '  request-001  '
        ..['user_id'] = '  user-001  '
        ..['business_name'] = '  Commerce A  '
        ..['business_type'] = '  RETAIL  '
        ..['request_status'] = '  PENDING  ';

      final model = MerchantApplicationModel.fromMap(map);

      expect(model.requestId, 'request-001');
      expect(model.userId, 'user-001');
      expect(model.businessName, 'Commerce A');
      expect(model.businessType, 'RETAIL');
      expect(model.requestStatus, 'PENDING');
    });

    test('refuse un identifiant de demande absent', () {
      final map = validMap()..remove('request_id');

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un nom commercial vide', () {
      final map = validMap()..['business_name'] = '   ';

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un champ obligatoire de type incorrect', () {
      final map = validMap()..['user_id'] = 123;

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un champ facultatif de type incorrect', () {
      final map = validMap()..['registration_number'] = 123;

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une date de soumission absente', () {
      final map = validMap()..['submitted_at'] = null;

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une date de soumission invalide', () {
      final map = validMap()..['submitted_at'] = 'date-invalide';

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une date de traitement invalide', () {
      final map = validMap()..['reviewed_at'] = 'date-invalide';

      expect(
        () => MerchantApplicationModel.fromMap(map),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
