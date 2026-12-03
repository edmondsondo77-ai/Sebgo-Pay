import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/escrow/data/models/escrow_model.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';

void main() {
  group('EscrowModel.fromMap', () {
    final validData = <String, dynamic>{
      'id': '550e8400-e29b-41d4-a716-446655440000',
      'payment_token': '0123456789abcdef0123456789abcdef',
      'amount': 15000,
      'currency': 'XOF',
      'status': 'PENDING',
      'action_type': 'PAYMENT_LINK',
      'channel': 'WAVE',
      'created_at': '2026-11-24T10:30:00Z',
    };

    test('convertit correctement une réponse JSON valide', () {
      final result = EscrowModel.fromMap(validData);

      expect(result, isA<PublicEscrowEntity>());
      expect(result.id, validData['id']);
      expect(result.paymentToken, validData['payment_token']);
      expect(result.amount, 15000.0);
      expect(result.currency, 'XOF');
      expect(result.status, EscrowStatus.pending);
      expect(result.actionType, 'PAYMENT_LINK');
      expect(result.channel, 'WAVE');
      expect(result.createdAt, isNotNull);
    });

    test('normalise le code devise en majuscules', () {
      final data = {
        ...validData,
        'currency': 'xof',
      };

      final result = EscrowModel.fromMap(data);

      expect(result.currency, 'XOF');
    });

    test('accepte un montant numérique sous forme de chaîne', () {
      final data = {
        ...validData,
        'amount': '2500.50',
      };

      final result = EscrowModel.fromMap(data);

      expect(result.amount, 2500.50);
    });

    test('refuse un identifiant absent', () {
      final data = {
        ...validData,
        'id': '',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un jeton de paiement absent', () {
      final data = {
        ...validData,
        'payment_token': '',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un montant nul', () {
      final data = {
        ...validData,
        'amount': 0,
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un montant négatif', () {
      final data = {
        ...validData,
        'amount': -100,
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un montant non numérique', () {
      final data = {
        ...validData,
        'amount': 'montant-invalide',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une devise au mauvais format', () {
      final data = {
        ...validData,
        'currency': 'XOF123',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un type d’action absent', () {
      final data = {
        ...validData,
        'action_type': '',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une date de création invalide', () {
      final data = {
        ...validData,
        'created_at': 'date-invalide',
      };

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('accepte une date de création absente', () {
      final data = {
        ...validData,
        'created_at': null,
      };

      final result = EscrowModel.fromMap(data);

      expect(result.createdAt, isNull);
    });

    test('convertit un statut inconnu en unknown', () {
      final data = {
        ...validData,
        'status': 'STATUT_INCONNU',
      };

      final result = EscrowModel.fromMap(data);

      expect(result.status, EscrowStatus.unknown);
      expect(result.canBePaid, isFalse);
    });

    test('conserve le statut completed', () {
      final data = {
        ...validData,
        'status': 'COMPLETED',
      };

      final result = EscrowModel.fromMap(data);

      expect(result.status, EscrowStatus.completed);
      expect(result.isCompleted, isTrue);
      expect(result.canBePaid, isFalse);
    });

    test('une facture pending peut être payée', () {
      final result = EscrowModel.fromMap(validData);

      expect(result.canBePaid, isTrue);
      expect(result.isCompleted, isFalse);
    });

    test('refuse un identifiant null', () {
      final data = {...validData, 'id': null};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un identifiant composé uniquement d espaces', () {
      final data = {...validData, 'id': '   '};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un jeton de paiement null', () {
      final data = {...validData, 'payment_token': null};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un jeton composé uniquement d espaces', () {
      final data = {...validData, 'payment_token': '   '};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un montant NaN', () {
      final data = {...validData, 'amount': double.nan};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un montant infini', () {
      final data = {...validData, 'amount': double.infinity};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une devise null', () {
      final data = {...validData, 'currency': null};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une devise vide', () {
      final data = {...validData, 'currency': ''};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un type d action composé uniquement d espaces', () {
      final data = {...validData, 'action_type': '   '};

      expect(
        () => EscrowModel.fromMap(data),
        throwsA(isA<FormatException>()),
      );
    });

    test('convertit un statut null en unknown', () {
      final data = {...validData, 'status': null};

      final result = EscrowModel.fromMap(data);

      expect(result.status, EscrowStatus.unknown);
      expect(result.canBePaid, isFalse);
    });

    test('accepte un canal absent', () {
      final data = {...validData}..remove('channel');

      final result = EscrowModel.fromMap(data);

      expect(result.channel, isNull);
    });
  });
}
