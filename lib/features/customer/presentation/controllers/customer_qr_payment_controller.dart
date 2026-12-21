import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/qr_payment_invoice.dart';
import '../../domain/entities/merchant_qr_identity.dart';
import '../../domain/usecases/create_customer_qr_payment_invoice.dart';
import '../../domain/usecases/get_customer_qr_merchant_identity.dart';

enum CustomerQrPaymentState {
  initial,
  creating,
  created,
  verificationRequired,
  error,
}

class CustomerQrPaymentController extends ChangeNotifier {
  final CreateCustomerQrPaymentInvoice createCustomerQrPaymentInvoice;
  final GetCustomerQrMerchantIdentity? getCustomerQrMerchantIdentity;
  final String Function() _requestIdGenerator;

  CustomerQrPaymentController({
    required this.createCustomerQrPaymentInvoice,
    this.getCustomerQrMerchantIdentity,
    String Function()? requestIdGenerator,
  }) : _requestIdGenerator = requestIdGenerator ?? _generateRequestId;

  static String _generateRequestId() => const Uuid().v4();

  CustomerQrPaymentState _state = CustomerQrPaymentState.initial;
  QrPaymentInvoice? _invoice;
  String? _errorMessage;
  MerchantQrIdentity? _merchantIdentity;
  bool _isLookingUpMerchant = false;
  String? _merchantLookupError;

  MerchantQrIdentity? get merchantIdentity => _merchantIdentity;
  bool get isLookingUpMerchant => _isLookingUpMerchant;
  String? get merchantLookupError => _merchantLookupError;

  Future<MerchantQrIdentity?> getMerchantIdentity(String merchantId) async {
    if (_disposed || _isLookingUpMerchant) return null;

    final useCase = getCustomerQrMerchantIdentity;
    if (useCase == null) {
      _merchantLookupError = 'Recherche du marchand indisponible.';
      _notifySafely();
      return null;
    }

    _isLookingUpMerchant = true;
    _merchantLookupError = null;
    _merchantIdentity = null;
    _notifySafely();

    try {
      final identity = await useCase(merchantId);
      if (_disposed) return null;

      _merchantIdentity = identity;
      if (identity == null) {
        _merchantLookupError = 'Ce marchand est introuvable ou inactif.';
      }
      return identity;
    } catch (error) {
      if (!_disposed) {
        _merchantLookupError = _formatError(error);
      }
      return null;
    } finally {
      _isLookingUpMerchant = false;
      _notifySafely();
    }
  }

  String? _requestId;
  String? _merchantId;
  int? _amount;
  String? _currency;

  bool _disposed = false;
  int _operationVersion = 0;

  CustomerQrPaymentState get state => _state;
  QrPaymentInvoice? get invoice => _invoice;
  String? get errorMessage => _errorMessage;
  String? get requestId => _requestId;

  /// ParamÃ¨tres conservÃ©s pour reprendre une tentative incertaine.
  String? get pendingMerchantId => _merchantId;
  int? get pendingAmount => _amount;
  String? get pendingCurrency => _currency;

  bool get isCreating => _state == CustomerQrPaymentState.creating;
  bool get isCreated => _state == CustomerQrPaymentState.created;

  bool get requiresVerification =>
      _state == CustomerQrPaymentState.verificationRequired;

  bool get hasError => _state == CustomerQrPaymentState.error;

  Future<QrPaymentInvoice?> createInvoice({
    required String merchantId,
    required int amount,
    required String currency,
  }) async {
    if (_disposed ||
        _state == CustomerQrPaymentState.creating ||
        _state == CustomerQrPaymentState.created) {
      return null;
    }

    final normalizedMerchantId = merchantId.trim();
    final normalizedCurrency = currency.trim().toUpperCase();

    if (_state == CustomerQrPaymentState.verificationRequired) {
      final sameRequest = normalizedMerchantId == _merchantId &&
          amount == _amount &&
          normalizedCurrency == _currency;

      if (!sameRequest) {
        _errorMessage =
            'VÃ©rifiez la tentative prÃ©cÃ©dente avant de modifier le paiement.';
        _notifySafely();
        return null;
      }
    } else {
      _requestId = _requestIdGenerator();
      _merchantId = normalizedMerchantId;
      _amount = amount;
      _currency = normalizedCurrency;
    }

    final currentRequestId = _requestId;
    if (currentRequestId == null || currentRequestId.isEmpty) {
      _state = CustomerQrPaymentState.error;
      _errorMessage = 'Impossible de gÃ©nÃ©rer une rÃ©fÃ©rence de demande.';
      _notifySafely();
      return null;
    }

    final operation = ++_operationVersion;

    _state = CustomerQrPaymentState.creating;
    _invoice = null;
    _errorMessage = null;
    _notifySafely();

    try {
      final result = await createCustomerQrPaymentInvoice(
        merchantId: normalizedMerchantId,
        amount: amount,
        currency: normalizedCurrency,
        requestId: currentRequestId,
      );

      if (!_isCurrentOperation(operation)) return null;

      _invoice = result;
      _state = CustomerQrPaymentState.created;
      _errorMessage = null;
      _notifySafely();

      return result;
    } on ArgumentError catch (error) {
      if (!_isCurrentOperation(operation)) return null;

      _state = CustomerQrPaymentState.error;
      _errorMessage = _formatError(error);

      // Une validation locale certaine autorise une nouvelle demande.
      _clearRequest();
      _notifySafely();

      return null;
    } catch (error) {
      if (!_isCurrentOperation(operation)) return null;

      // Une erreur rÃ©seau ne prouve pas que le serveur
      // n'a pas crÃ©Ã© la facture. On conserve le request_id.
      _state = CustomerQrPaymentState.verificationRequired;
      _errorMessage = _formatError(error);
      _notifySafely();

      return null;
    }
  }

  void reset() {
    if (_disposed || _state == CustomerQrPaymentState.creating) return;

    ++_operationVersion;
    _clearRequest();
    _invoice = null;
    _errorMessage = null;
    _state = CustomerQrPaymentState.initial;
    _notifySafely();
  }

  void _clearRequest() {
    _requestId = null;
    _merchantId = null;
    _amount = null;
    _currency = null;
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
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;

    _disposed = true;
    ++_operationVersion;

    super.dispose();
  }
}
