import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';

void main() {
  group('PublicEscrowEntity', () {
    group('canBePaid', () {
      test('autorise le paiement lorsque le statut est pending', () {
        const entity = PublicEscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          status: EscrowStatus.pending,
          actionType: 'PAYMENT_LINK',
        );

        expect(entity.canBePaid, isTrue);
      });

      test('refuse le paiement pour tous les autres statuts', () {
        for (final status in EscrowStatus.values) {
          if (status == EscrowStatus.pending) continue;

          final entity = PublicEscrowEntity(
            id: 'escrow-1',
            paymentToken: 'token-1',
            amount: 10000,
            currency: 'XOF',
            status: status,
            actionType: 'PAYMENT_LINK',
          );

          expect(
            entity.canBePaid,
            isFalse,
            reason: 'Le statut $status ne doit pas autoriser le paiement.',
          );
        }
      });
    });

    group('isCompleted', () {
      test('retourne true lorsque le statut est completed', () {
        const entity = PublicEscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          status: EscrowStatus.completed,
          actionType: 'PAYMENT_LINK',
        );

        expect(entity.isCompleted, isTrue);
      });

      test('retourne false pour les autres statuts', () {
        for (final status in EscrowStatus.values) {
          if (status == EscrowStatus.completed) continue;

          final entity = PublicEscrowEntity(
            id: 'escrow-1',
            paymentToken: 'token-1',
            amount: 10000,
            currency: 'XOF',
            status: status,
            actionType: 'PAYMENT_LINK',
          );

          expect(
            entity.isCompleted,
            isFalse,
            reason:
                'Le statut $status ne doit pas être considéré comme terminé.',
          );
        }
      });
    });

    group('Construction', () {
      test('conserve toutes les propriétés obligatoires et facultatives', () {
        final createdAt = DateTime.utc(2026, 11, 30, 12);

        final entity = PublicEscrowEntity(
          id: 'escrow-123',
          paymentToken: 'token-456',
          amount: 25000,
          currency: 'XOF',
          status: EscrowStatus.pending,
          actionType: 'PAYMENT_LINK',
          channel: 'WAVE',
          createdAt: createdAt,
        );

        expect(entity.id, 'escrow-123');
        expect(entity.paymentToken, 'token-456');
        expect(entity.amount, 25000);
        expect(entity.currency, 'XOF');
        expect(entity.status, EscrowStatus.pending);
        expect(entity.actionType, 'PAYMENT_LINK');
        expect(entity.channel, 'WAVE');
        expect(entity.createdAt, createdAt);
      });

      test('accepte les propriétés facultatives absentes', () {
        const entity = PublicEscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          status: EscrowStatus.pending,
          actionType: 'PAYMENT_LINK',
        );

        expect(entity.channel, isNull);
        expect(entity.createdAt, isNull);
      });
    });
  });
}
