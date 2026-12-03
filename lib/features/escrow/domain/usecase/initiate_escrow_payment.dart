import '../../../../core/errors/app_exception.dart';
import '../entities/payment_attempt_entity.dart';
import '../repositories/escrow_repository.dart';

/// Déclenche une nouvelle tentative de paiement Escrow.
///
/// Ce cas d'utilisation valide les paramètres métier avant
/// de transmettre la demande au repository.
class InitiateEscrowPayment {
  final EscrowRepository repository;

  const InitiateEscrowPayment(this.repository);

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  // Le token peut aussi être une chaîne hexadécimale de 16 octets.
  static final RegExp _hexTokenPattern = RegExp(
    r'^[0-9a-f]{32}$',
    caseSensitive: false,
  );

  static final RegExp _countryCodePattern = RegExp(
    r'^[A-Z]{2}$',
  );

  static final RegExp _paymentMethodPattern = RegExp(
    r'^[A-Z0-9_]+$',
  );

  Future<PaymentAttemptEntity> call({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) {
    final token = paymentToken.trim();
    final phone = buyerPhone.trim();
    final country = countryCode.trim().toUpperCase();
    final method = paymentMethod.trim().toUpperCase();

    if (!_isValidToken(token)) {
      throw const ValidationException(
        'Le format du jeton de paiement est invalide.',
        code: 'INVALID_PAYMENT_TOKEN',
      );
    }

    if (phone.isEmpty) {
      throw const ValidationException(
        'Le numéro du payeur est obligatoire.',
        code: 'INVALID_BUYER_PHONE',
      );
    }

    if (!_countryCodePattern.hasMatch(country)) {
      throw const ValidationException(
        'Le code pays doit être un code ISO à deux lettres.',
        code: 'UNSUPPORTED_COUNTRY',
      );
    }

    if (!_paymentMethodPattern.hasMatch(method)) {
      throw const ValidationException(
        'Identifiant de moyen de paiement invalide.',
        code: 'INVALID_PAYMENT_METHOD',
      );
    }

    return repository.initiatePayment(
      paymentToken: token,
      buyerPhone: phone,
      countryCode: country,
      paymentMethod: method,
    );
  }

  bool _isValidToken(String token) {
    return _uuidPattern.hasMatch(token) || _hexTokenPattern.hasMatch(token);
  }
}
