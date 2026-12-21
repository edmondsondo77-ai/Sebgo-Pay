import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/customer/data/models/qr_payment_invoice_model.dart';

Map<String, dynamic> validInvoice() {
  return {
    'result': 'CREATED',
    'transaction_id': 'transaction-1',
    'escrow_id': 'escrow-1',
    'payment_token': 'token-1',
    'merchant_id': '550e8400-e29b-41d4-a716-446655440000',
    'amount': 2500,
    'currency': 'XOF',
    'status': 'PENDING',
    'already_exists': false,
  };
}

void main() {
  group('QrPaymentInvoiceModel.fromMap', () {
    test('convertit une réponse CREATED valide', () {
      final model = QrPaymentInvoiceModel.fromMap(validInvoice());

      expect(model.transactionId, 'transaction-1');
      expect(model.escrowId, 'escrow-1');
      expect(model.paymentToken, 'token-1');
      expect(model.amount, 2500);
      expect(model.currency, 'XOF');
      expect(model.status, 'PENDING');
      expect(model.alreadyExists, isFalse);
      expect(model.isPending, isTrue);
    });

    test('accepte une réponse EXISTING', () {
      final data = validInvoice()
        ..['result'] = 'EXISTING'
        ..['already_exists'] = true;

      final model = QrPaymentInvoiceModel.fromMap(data);

      expect(model.alreadyExists, isTrue);
    });

    test('accepte un montant numérique entier', () {
      final data = validInvoice()..['amount'] = 2500.0;

      expect(QrPaymentInvoiceModel.fromMap(data).amount, 2500);
    });

    test('normalise la devise en majuscules', () {
      final data = validInvoice()..['currency'] = 'xof';

      expect(QrPaymentInvoiceModel.fromMap(data).currency, 'XOF');
    });

    test('refuse un résultat serveur inattendu', () {
      final data = validInvoice()..['result'] = 'FAILED';

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });

    test('refuse un montant nul', () {
      final data = validInvoice()..['amount'] = 0;

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });

    test('refuse un montant décimal non entier', () {
      final data = validInvoice()..['amount'] = 2500.5;

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });

    test('refuse une devise non prise en charge', () {
      final data = validInvoice()..['currency'] = 'EUR';

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });

    test('refuse un champ obligatoire absent', () {
      final data = validInvoice()..remove('payment_token');

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });

    test('refuse un indicateur already_exists invalide', () {
      final data = validInvoice()..['already_exists'] = 'false';

      expect(
        () => QrPaymentInvoiceModel.fromMap(data),
        throwsFormatException,
      );
    });
  });
}
