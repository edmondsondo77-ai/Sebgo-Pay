import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/terminal/data/models/terminal_transaction_model.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_entity.dart';

void main() {
  group('TerminalTransactionModel', () {
    group('fromEntity', () {
      test('convertit correctement une entité métier en modèle', () {
        final entity = TerminalTransactionEntity(
          id: 'transaction-test-001',
          amount: 1500,
          currency: 'XOF',
          actionType: TerminalTransactionEntity.actionShare,
        );

        final model = TerminalTransactionModel.fromEntity(entity);

        expect(model.id, 'transaction-test-001');
        expect(model.amount, 1500);
        expect(model.currency, 'XOF');
        expect(model.actionType, 'share');
        expect(model.recipientPhone, isNull);
      });

      test('convertit correctement une transaction P2P', () {
        final entity = TerminalTransactionEntity(
          id: 'transaction-p2p-001',
          amount: 2500,
          currency: 'XOF',
          actionType: TerminalTransactionEntity.actionP2pTransfer,
          recipientPhone: '+22670123456',
        );

        final model = TerminalTransactionModel.fromEntity(entity);

        expect(model.id, 'transaction-p2p-001');
        expect(model.amount, 2500);
        expect(model.currency, 'XOF');
        expect(model.actionType, 'p2p_transfer');
        expect(model.recipientPhone, '+22670123456');
      });

      test('conserve les valeurs facultatives nulles', () {
        final entity = TerminalTransactionEntity(
          id: 'transaction-test-002',
          amount: 500,
          currency: 'XOF',
          actionType: TerminalTransactionEntity.actionScanner,
        );

        final model = TerminalTransactionModel.fromEntity(entity);

        expect(model.recipientPhone, isNull);
      });
    });

    group('toFunctionPayload', () {
      test('construit correctement le payload pour une transaction SHARE', () {
        const model = TerminalTransactionModel(
          id: 'transaction-test-003',
          amount: 3500,
          currency: 'XOF',
          actionType: 'share',
        );

        final payload = model.toFunctionPayload();

        expect(payload, {
          'p_id': 'transaction-test-003',
          'p_amount': 3500.0,
          'p_currency': 'XOF',
          'p_action_type': 'share',
          'p_recipient_phone': null,
        });

        expect(payload, isNot(contains('p_payment_token')));
      });

      test('construit correctement le payload pour une transaction P2P', () {
        const model = TerminalTransactionModel(
          id: 'transaction-p2p-002',
          amount: 5000,
          currency: 'XOF',
          actionType: 'p2p_transfer',
          recipientPhone: '+22676000000',
        );

        final payload = model.toFunctionPayload();

        expect(payload, {
          'p_id': 'transaction-p2p-002',
          'p_amount': 5000.0,
          'p_currency': 'XOF',
          'p_action_type': 'p2p_transfer',
          'p_recipient_phone': '+22676000000',
        });

        expect(payload, isNot(contains('p_payment_token')));
      });

      test('inclut la clé du bénéficiaire même lorsque sa valeur est nulle',
          () {
        const model = TerminalTransactionModel(
          id: 'transaction-test-004',
          amount: 1000,
          currency: 'XOF',
          actionType: 'scanner',
        );

        final payload = model.toFunctionPayload();

        expect(
          payload.keys.toSet(),
          {
            'p_id',
            'p_amount',
            'p_currency',
            'p_action_type',
            'p_recipient_phone',
          },
        );

        expect(payload['p_recipient_phone'], isNull);
        expect(payload, isNot(contains('p_payment_token')));
      });
    });
  });
}
