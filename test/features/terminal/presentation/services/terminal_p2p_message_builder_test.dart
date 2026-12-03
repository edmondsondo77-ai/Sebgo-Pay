import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/presentation/services/terminal_p2p_message_builder.dart';

void main() {
  const builder = TerminalP2pMessageBuilder();

  group('TerminalP2pMessageBuilder', () {
    test('inclut le montant du transfert', () {
      final message = builder.buildMessage(
        amount: 2500,
        countryName: 'Burkina Faso',
        status: 'PENDING',
      );

      expect(message, contains('2500.0 XOF'));
    });

    test('inclut le pays du destinataire', () {
      final message = builder.buildMessage(
        amount: 2500,
        countryName: 'Burkina Faso',
        status: 'PENDING',
      );

      expect(message, contains('vers Burkina Faso'));
    });

    test('traduit PENDING en demande enregistrée', () {
      final message = builder.buildMessage(
        amount: 2500,
        countryName: 'Burkina Faso',
        status: 'PENDING',
      );

      expect(message, contains('Statut : Demande enregistrée.'));
    });

    test('signale un statut P2P inconnu sans annoncer un succès', () {
      final message = builder.buildMessage(
        amount: 2500,
        countryName: 'Burkina Faso',
        status: 'SUCCESS',
      );

      expect(message, contains('Statut : Statut à vérifier.'));
      expect(
          message, contains('Le transfert reste à exécuter et à confirmer.'));
      expect(message, isNot(contains('Transfert effectué')));
    });

    test('conserve le rappel de confirmation du transfert', () {
      final message = builder.buildMessage(
        amount: 2500,
        countryName: 'Burkina Faso',
        status: 'PENDING',
      );

      expect(
        message,
        contains('Le transfert reste à exécuter et à confirmer.'),
      );
    });
  });
}
