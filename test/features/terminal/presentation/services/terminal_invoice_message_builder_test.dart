import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/presentation/services/terminal_invoice_message_builder.dart';

void main() {
  const builder = TerminalInvoiceMessageBuilder();

  group('TerminalInvoiceMessageBuilder', () {
    test('construit le message avec le montant', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: 'PENDING',
        paymentToken: 'test-payment-token',
      );

      expect(message, contains('Montant : 2500.0 XOF'));
    });

    test('traduit le statut PENDING en attente de paiement', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: 'PENDING',
        paymentToken: 'test-payment-token',
      );

      expect(message, contains('Statut : En attente de paiement'));
    });

    test('traduit SUCCESS en paiement confirmé', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: 'SUCCESS',
        paymentToken: 'test-payment-token',
      );

      expect(message, contains('Statut : Paiement confirmé'));
    });

    test('normalise la casse et les espaces du statut', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: ' success ',
        paymentToken: 'test-payment-token',
      );

      expect(message, contains('Statut : Paiement confirmé'));
    });

    test('signale un statut inconnu', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: 'UNKNOWN',
        paymentToken: 'test-payment-token',
      );

      expect(message, contains('Statut : Statut à vérifier'));
    });

    test('inclut le jeton de paiement dans le lien', () {
      final message = builder.buildMessage(
        amount: 2500,
        status: 'PENDING',
        paymentToken: 'test-payment-token',
      );

      expect(
        message,
        contains(
          'https://sebgo-pay-web.pages.dev/pay/test-payment-token',
        ),
      );
    });

    test('construit le sujet avec le montant et la devise', () {
      expect(
        builder.buildSubject(2500),
        'Facture SebGo Pay - 2500.0 XOF',
      );
    });
  });
}
