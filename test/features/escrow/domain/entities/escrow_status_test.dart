import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';

void main() {
  group('EscrowStatus.fromValue', () {
    test('convertit tous les statuts connus', () {
      expect(EscrowStatus.fromValue('PENDING'), EscrowStatus.pending);
      expect(EscrowStatus.fromValue('LOCKED'), EscrowStatus.locked);
      expect(EscrowStatus.fromValue('COMPLETED'), EscrowStatus.completed);
      expect(EscrowStatus.fromValue('DISPUTED'), EscrowStatus.disputed);
      expect(EscrowStatus.fromValue('RELEASED'), EscrowStatus.released);
      expect(EscrowStatus.fromValue('REFUNDED'), EscrowStatus.refunded);
    });

    test('ignore les espaces et la casse', () {
      expect(EscrowStatus.fromValue(' pending '), EscrowStatus.pending);
      expect(EscrowStatus.fromValue('Completed'), EscrowStatus.completed);
      expect(EscrowStatus.fromValue('  refunded  '), EscrowStatus.refunded);
    });

    test('retourne unknown pour un statut inconnu', () {
      expect(EscrowStatus.fromValue('PROCESSING'), EscrowStatus.unknown);
    });

    test('retourne unknown pour une chaîne vide', () {
      expect(EscrowStatus.fromValue(''), EscrowStatus.unknown);
    });

    test('retourne unknown pour une valeur null', () {
      expect(EscrowStatus.fromValue(null), EscrowStatus.unknown);
    });
  });

  group('EscrowStatus.databaseValue', () {
    test('convertit tous les statuts en valeurs majuscules', () {
      expect(EscrowStatus.pending.databaseValue, 'PENDING');
      expect(EscrowStatus.locked.databaseValue, 'LOCKED');
      expect(EscrowStatus.completed.databaseValue, 'COMPLETED');
      expect(EscrowStatus.disputed.databaseValue, 'DISPUTED');
      expect(EscrowStatus.released.databaseValue, 'RELEASED');
      expect(EscrowStatus.refunded.databaseValue, 'REFUNDED');
      expect(EscrowStatus.unknown.databaseValue, 'UNKNOWN');
    });
  });
}
