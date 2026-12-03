import 'package:sebgo_pay/core/errors/app_exception.dart';

import '../../domain/entities/public_escrow_entity.dart';
import '../../domain/entities/payment_attempt_entity.dart';
import '../../domain/repositories/escrow_repository.dart';

import '../datasources/escrow_remote_datasource.dart';
import '../models/escrow_model.dart';
import '../models/payment_attempt_model.dart';

/// Implémentation concrète du contrat EscrowRepository.
///
/// Responsabilités :
/// - déléguer les opérations distantes au DataSource ;
/// - convertir les réponses JSON en modèles ;
/// - retourner les entités attendues par le Domain ;
/// - traduire les erreurs de format en erreurs applicatives.
///
/// Cette classe ne doit pas contenir de logique d'interface
/// ou de règles métier.
class EscrowRepositoryImpl implements EscrowRepository {
  final EscrowRemoteDataSource remoteDataSource;

  const EscrowRepositoryImpl(this.remoteDataSource);

  /// Convertit une réponse distante en objet métier.
  ///
  /// Une erreur de format indique généralement que le serveur
  /// n'a pas respecté le contrat de données attendu.
  T _parseResponse<T>(
    T Function() parser, {
    required String code,
    required String message,
  }) {
    try {
      return parser();
    } on FormatException catch (error) {
      throw ServerException(
        message,
        code: code,
        cause: error,
      );
    }
  }

  @override
  Future<PublicEscrowEntity> getPublicEscrow(
    String paymentToken,
  ) async {
    final data = await remoteDataSource.getPublicEscrow(
      paymentToken,
    );

    return _parseResponse(
      () => EscrowModel.fromMap(data),
      code: 'INVALID_ESCROW_DATA',
      message: 'Les données de cette facture sont invalides.',
    );
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    final data = await remoteDataSource.initiatePayment(
      paymentToken: paymentToken,
      buyerPhone: buyerPhone,
      countryCode: countryCode,
      paymentMethod: paymentMethod,
    );

    return _parseResponse(
      () => PaymentAttemptModel.fromMap(data),
      code: 'INVALID_PAYMENT_ATTEMPT_DATA',
      message: 'Les informations retournées pour le paiement sont invalides.',
    );
  }
}
