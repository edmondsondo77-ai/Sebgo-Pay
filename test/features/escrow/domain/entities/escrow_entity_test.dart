import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/escrow_status.dart';

void main() {
  group('EscrowEntity', () {
    group('Construction', () {
      test('conserve toutes les propriétés obligatoires', () {
        final createdAt = DateTime.utc(2026, 11, 30, 12);

        final entity = EscrowEntity(
          id: 'escrow-123',
          paymentToken: 'token-456',
          amount: 25000,
          currency: 'XOF',
          merchantId: 'merchant-789',
          createdAt: createdAt,
        );

        expect(entity.id, 'escrow-123');
        expect(entity.paymentToken, 'token-456');
        expect(entity.amount, 25000);
        expect(entity.currency, 'XOF');
        expect(entity.merchantId, 'merchant-789');
        expect(entity.createdAt, createdAt);
      });

      test('utilise pending comme statut par défaut', () {
        final entity = EscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          merchantId: 'merchant-1',
          createdAt: DateTime.utc(2026, 11, 30),
        );

        expect(entity.status, EscrowStatus.pending);
      });

      test('accepte un statut explicitement fourni', () {
        final entity = EscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          merchantId: 'merchant-1',
          createdAt: DateTime.utc(2026, 11, 30),
          status: EscrowStatus.completed,
        );

        expect(entity.status, EscrowStatus.completed);
      });
    });

    group('Informations facultatives', () {
      test('accepte les informations de paiement et de l acheteur', () {
        final entity = EscrowEntity(
          id: 'escrow-123',
          paymentToken: 'token-456',
          amount: 25000,
          currency: 'XOF',
          merchantId: 'merchant-789',
          createdAt: DateTime.utc(2026, 11, 30),
          buyerPhone: '+22670000000',
          buyerCountry: 'BF',
          paidAmount: 25000,
          paidCurrency: 'XOF',
          paymentChannel: 'ORANGE_MONEY',
          status: EscrowStatus.completed,
        );

        expect(entity.buyerPhone, '+22670000000');
        expect(entity.buyerCountry, 'BF');
        expect(entity.paidAmount, 25000);
        expect(entity.paidCurrency, 'XOF');
        expect(entity.paymentChannel, 'ORANGE_MONEY');
      });

      test('accepte les informations facultatives absentes', () {
        final entity = EscrowEntity(
          id: 'escrow-1',
          paymentToken: 'token-1',
          amount: 10000,
          currency: 'XOF',
          merchantId: 'merchant-1',
          createdAt: DateTime.utc(2026, 11, 30),
        );

        expect(entity.buyerPhone, isNull);
        expect(entity.buyerCountry, isNull);
        expect(entity.paidAmount, isNull);
        expect(entity.paidCurrency, isNull);
        expect(entity.paymentChannel, isNull);
      });
    });
  });
}
