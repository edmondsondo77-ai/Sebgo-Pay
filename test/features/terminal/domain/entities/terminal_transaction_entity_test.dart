import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_entity.dart';

void main() {
  group('TerminalTransactionEntity', () {
    test('génère automatiquement un identifiant UUID', () {
      final entity = TerminalTransactionEntity(
        amount: 1500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      expect(entity.id, isNotEmpty);

      expect(
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(entity.id),
        isTrue,
      );
    });

    test('conserve un identifiant fourni explicitement', () {
      final entity = TerminalTransactionEntity(
        id: 'transaction-test-001',
        amount: 2500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionP2p,
      );

      expect(entity.id, 'transaction-test-001');
    });

    test('conserve correctement les données obligatoires', () {
      final entity = TerminalTransactionEntity(
        id: 'transaction-test-002',
        amount: 5000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionScanner,
      );

      expect(entity.id, 'transaction-test-002');
      expect(entity.amount, 5000);
      expect(entity.currency, 'XOF');
      expect(entity.actionType, 'scanner');
    });

    test('conserve les données facultatives', () {
      final entity = TerminalTransactionEntity(
        id: 'transaction-test-003',
        amount: 3500,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionP2pTransfer,
        recipientPhone: '+22670123456',
      );

      expect(entity.recipientPhone, '+22670123456');
    });

    test('initialise le numéro bénéficiaire à null par défaut', () {
      final entity = TerminalTransactionEntity(
        amount: 1000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionMyQr,
      );

      expect(entity.recipientPhone, isNull);
    });

    test('expose correctement les constantes des actions', () {
      expect(TerminalTransactionEntity.actionScanner, 'scanner');
      expect(TerminalTransactionEntity.actionMyQr, 'my_qr');
      expect(TerminalTransactionEntity.actionShare, 'share');
      expect(TerminalTransactionEntity.actionP2p, 'p2p');
      expect(
        TerminalTransactionEntity.actionP2pTransfer,
        'p2p_transfer',
      );
    });

    test('génère des identifiants différents pour deux entités', () {
      final firstEntity = TerminalTransactionEntity(
        amount: 1000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      final secondEntity = TerminalTransactionEntity(
        amount: 1000,
        currency: 'XOF',
        actionType: TerminalTransactionEntity.actionShare,
      );

      expect(firstEntity.id, isNot(secondEntity.id));
    });
  });
}
