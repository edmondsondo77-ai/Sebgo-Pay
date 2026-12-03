import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/escrow_status.dart';
import '../../domain/entities/payment_attempt_entity.dart';
import '../../domain/entities/public_escrow_entity.dart';
import '../../domain/usecase/get_public_escrow.dart';
import '../../domain/usecase/initiate_escrow_payment.dart';

/// États possibles du parcours public de paiement Escrow.
enum EscrowPaymentState {
  initial,
  loading,
  ready,
  submitting,
  pending,
  succeeded,
  verificationRequired,
  error,
}

/// Orchestre la consultation et l'initiation d'un paiement Escrow.
///
/// La confirmation définitive du paiement reste une responsabilité
/// du backend et du prestataire de paiement.
class EscrowPaymentController extends ChangeNotifier {
  final GetPublicEscrow getPublicEscrow;
  final InitiateEscrowPayment initiateEscrowPayment;

  EscrowPaymentController({
    required this.getPublicEscrow,
    required this.initiateEscrowPayment,
  });

  EscrowPaymentState _state = EscrowPaymentState.initial;
  PublicEscrowEntity? _escrow;
  PaymentAttemptEntity? _paymentAttempt;
  String? _errorMessage;

  bool _disposed = false;
  int _operationVersion = 0;

  EscrowPaymentState get state => _state;
  PublicEscrowEntity? get escrow => _escrow;
  PaymentAttemptEntity? get paymentAttempt => _paymentAttempt;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _state == EscrowPaymentState.loading;
  bool get isSubmitting => _state == EscrowPaymentState.submitting;
  bool get isReady => _state == EscrowPaymentState.ready;
  bool get isPending => _state == EscrowPaymentState.pending;
  bool get isSucceeded => _state == EscrowPaymentState.succeeded;

  bool get isVerificationRequired =>
      _state == EscrowPaymentState.verificationRequired;

  bool get hasError => _state == EscrowPaymentState.error;

  /// Charge les informations publiques d'une facture.
  Future<void> loadEscrow(String paymentToken) async {
    if (_disposed) return;

    final operation = ++_operationVersion;

    _state = EscrowPaymentState.loading;
    _escrow = null;
    _paymentAttempt = null;
    _errorMessage = null;
    _notifySafely();

    try {
      final result = await getPublicEscrow(paymentToken);

      if (!_isCurrentOperation(operation)) return;

      if (!result.canBePaid) {
        throw StateError(
          result.status == EscrowStatus.completed
              ? 'Cette facture a déjà été réglée.'
              : 'Cette facture ne peut pas être payée actuellement.',
        );
      }

      _escrow = result;
      _state = EscrowPaymentState.ready;
      _errorMessage = null;
    } catch (error) {
      if (!_isCurrentOperation(operation)) return;

      _escrow = null;
      _paymentAttempt = null;
      _errorMessage = _formatError(error);
      _state = EscrowPaymentState.error;
    }

    _notifySafely();
  }

  /// Déclenche une tentative de paiement.
  ///
  /// Un résultat incertain bloque toute nouvelle tentative automatique.
  /// Seuls les rejets explicitement identifiés comme des erreurs
  /// de validation avant création permettent de revenir à ready.
  Future<PaymentAttemptEntity?> submitPayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    if (_disposed || _state != EscrowPaymentState.ready || _escrow == null) {
      return null;
    }

    if (_escrow!.paymentToken.toLowerCase() !=
        paymentToken.trim().toLowerCase()) {
      _errorMessage = 'Le jeton ne correspond pas à la facture chargée.';
      _notifySafely();
      return null;
    }

    final operation = ++_operationVersion;

    _state = EscrowPaymentState.submitting;
    _paymentAttempt = null;
    _errorMessage = null;
    _notifySafely();

    try {
      final result = await initiateEscrowPayment(
        paymentToken: paymentToken,
        buyerPhone: buyerPhone,
        countryCode: countryCode,
        paymentMethod: paymentMethod,
      );

      if (!_isCurrentOperation(operation)) return null;

      _paymentAttempt = result;

      if (result.isPending) {
        _state = EscrowPaymentState.pending;
        _errorMessage = null;
      } else if (result.isSucceeded) {
        _state = EscrowPaymentState.succeeded;
        _errorMessage = null;
      } else {
        _state = EscrowPaymentState.verificationRequired;
        _errorMessage = result.message ??
            'Le statut de la tentative doit être vérifié auprès du serveur.';
      }

      _notifySafely();
      return result;
    } catch (error) {
      if (!_isCurrentOperation(operation)) return null;

      _paymentAttempt = null;
      _errorMessage = _formatError(error);

      if (_isDefinitiveValidationError(error)) {
        // Le serveur a explicitement rejeté les paramètres avant
        // la création d'une transaction chez le prestataire.
        _state = EscrowPaymentState.ready;
      } else {
        // Une exception réseau, serveur ou inconnue ne prouve pas
        // que le prestataire n'a pas créé la transaction.
        // On bloque donc toute nouvelle soumission automatique.
        _state = EscrowPaymentState.verificationRequired;
      }

      _notifySafely();
      return null;
    }
  }

  /// Identifie uniquement les erreurs dont le caractère préalable
  /// à la création du paiement est suffisamment certain.
  ///
  /// Toute erreur non reconnue est considérée comme potentiellement
  /// ambiguë et impose une vérification.
  bool _isDefinitiveValidationError(Object error) {
    // Seules les validations applicatives explicitement identifiées
    // comme préalables à la création du paiement sont récupérables.
    if (error is! ValidationException) {
      return false;
    }

    const safePreflightCodes = <String>{
      'INVALID_PAYMENT_TOKEN',
      'UNSUPPORTED_COUNTRY',
      'INVALID_BUYER_PHONE',
      'PAYMENT_METHOD_REQUIRED',
      'PAYMENT_METHOD_NOT_CONFIGURED',
      'PAYMENT_METHOD_COUNTRY_MISMATCH',
      'INVALID_PAYMENT_PARAMETERS',
      'INVALID_PAYMENT_METHOD',
    };

    final code = error.code?.trim().toUpperCase();

    return code != null && safePreflightCodes.contains(code);
  }

  bool _isCurrentOperation(int operation) {
    return !_disposed && operation == _operationVersion;
  }

  String _formatError(Object error) {
    final message = error.toString().trim();

    if (message.startsWith('Exception: ')) {
      return message.substring('Exception: '.length);
    }

    if (message.startsWith('Bad state: ')) {
      return message.substring('Bad state: '.length);
    }

    return message;
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_disposed) return;

    _disposed = true;
    _operationVersion++;

    super.dispose();
  }
}
