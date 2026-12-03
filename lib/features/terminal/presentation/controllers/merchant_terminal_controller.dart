import 'terminal_amount_input.dart';
import 'package:sebgo_pay/features/terminal/presentation/errors/terminal_error_message_mapper.dart';
import 'package:sebgo_pay/features/terminal/presentation/services/terminal_invoice_message_builder.dart';
import 'package:sebgo_pay/features/terminal/presentation/services/terminal_p2p_message_builder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/features/terminal/presentation/widgets/merchant_qr_dialog.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/terminal_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/merchant_qr_generator.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';

class MerchantTerminalController extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;
  final ThemeMode currentMode;
  final ProcessTerminalActionUsecase processActionUsecase;
  final ContactPicker contactPicker;
  final InvoiceSharer invoiceSharer;
  final TerminalNavigator terminalNavigator;
  final ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase;
  final String merchantId;

  const MerchantTerminalController({
    super.key,
    required this.onThemeChanged,
    required this.currentMode,
    required this.processActionUsecase,
    required this.contactPicker,
    required this.invoiceSharer,
    required this.terminalNavigator,
    required this.validateRecipientPhoneUseCase,
    required this.merchantId,
  });

  @override
  State<MerchantTerminalController> createState() =>
      _MerchantTerminalControllerState();
}

class _MerchantTerminalControllerState
    extends State<MerchantTerminalController> {
  final TerminalAmountInput _amountInput = TerminalAmountInput();
  final TerminalErrorMessageMapper _errorMessageMapper =
      const TerminalErrorMessageMapper();
  final TerminalInvoiceMessageBuilder _invoiceMessageBuilder =
      const TerminalInvoiceMessageBuilder();

  final TerminalP2pMessageBuilder _p2pMessageBuilder =
      const TerminalP2pMessageBuilder();

  String get _amountString => _amountInput.value;
  bool _isLoading = false;

  ProcessTerminalActionUsecase get _processActionUsecase =>
      widget.processActionUsecase;

  // --------------------------------------------------
  // 1. GESTION DU CLAVIER NUMÃƒâ€°RIQUE
  // --------------------------------------------------

  void _onKeyPressed(String value) {
    if (_isLoading) return;

    setState(() {
      _amountInput.handleKey(value);
    });
  }

  // --------------------------------------------------
  // 2. AFFICHAGE DU QR MARCHAND
  // --------------------------------------------------

  Future<void> _showMerchantQr() async {
    final merchantQrData =
        const MerchantQrGenerator().generate(widget.merchantId);

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (_) => MerchantQrDialog(
        data: merchantQrData,
      ),
    );
  }
  // --------------------------------------------------
  // 3. PARTAGE DE FACTURE
  // --------------------------------------------------

  Future<void> _shareInvoice(double amount) async {
    final result = await _processActionUsecase.call(
      merchantId: widget.merchantId,
      amount: amount,
      currency: 'XOF',
      actionType: 'share',
    );

    // Le jeton est dÃƒÂ©sormais gÃƒÂ©nÃƒÂ©rÃƒÂ© par Supabase.
    final paymentToken = result.paymentToken;

    if (paymentToken == null || paymentToken.trim().isEmpty) {
      throw StateError(
        'Le serveur nÃ¢â‚¬â„¢a pas retournÃƒÂ© de jeton de paiement valide.',
      );
    }

    if (!mounted) return;

    final String message = _invoiceMessageBuilder.buildMessage(
      amount: amount,
      status: result.status,
      paymentToken: paymentToken,
    );
    final shareResult = await widget.invoiceSharer.share(
      message: message,
      subject: _invoiceMessageBuilder.buildSubject(amount),
    );

    if (shareResult == InvoiceShareResult.shared) {
      await _resolveCompletedAttempt(result.transactionId);
    } else {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Partage non confirmÃ©. Votre facture est conservÃ©e '
            'et pourra Ãªtre partagÃ©e Ã  nouveau.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }

    if (!mounted) return;

    setState(() => _amountInput.reset());
  }

  // --------------------------------------------------

  /// Finalise localement une tentative dÃ©jÃ  confirmÃ©e.
  Future<void> _resolveCompletedAttempt(String transactionId) async {
    try {
      await _processActionUsecase.resolveAttempt(
        merchantId: widget.merchantId,
        transactionId: transactionId,
      );
    } on StorageException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'OpÃ©ration confirmÃ©e, mais sa finalisation locale a Ã©chouÃ©. '
            'Ne relancez pas une nouvelle transaction avant vÃ©rification.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }
  // 4. TRADUCTION DES EXCEPTIONS
  // --------------------------------------------------

  // --------------------------------------------------
  // 5. ORCHESTRATION DES ACTIONS DU TERMINAL
  // --------------------------------------------------

  Future<void> _handleP2pAction(double amount) async {
    final routingResult = await widget.terminalNavigator.openP2pRecipient(
      context,
      amount: amount,
      contactPicker: widget.contactPicker,
      validateRecipientPhoneUseCase: widget.validateRecipientPhoneUseCase,
    );

    if (routingResult == null || !mounted) {
      return;
    }

    final result = await _processActionUsecase.call(
      merchantId: widget.merchantId,
      amount: amount,
      currency: 'XOF',
      actionType: 'p2p_transfer',
      recipientPhone: routingResult.formattedPhone,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _p2pMessageBuilder.buildMessage(
            amount: amount,
            countryName: routingResult.countryName,
            status: result.status,
          ),
        ),
        backgroundColor: Colors.orange,
      ),
    );

    await _resolveCompletedAttempt(result.transactionId);

    if (!mounted) return;

    setState(() => _amountInput.reset());
  }

  Future<void> _handleScannerAction() async {
    final scannedData = await widget.terminalNavigator.scanQr(context);

    if (scannedData != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'QR code détecté. Le paiement reste à traiter '
            'et à confirmer.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _handleAction(String actionType) async {
    if (_isLoading) return;

    final double amount = double.tryParse(_amountString) ?? 0.0;

    // Le QR marchand et le scanner ne nÃƒÂ©cessitent pas de montant.
    if (actionType != 'my_qr' &&
        actionType != 'scanner' &&
        (!amount.isFinite || amount <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez saisir un montant valide supÃƒÂ©rieur ÃƒÂ  0.',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      switch (actionType) {
        case 'my_qr':
          await _showMerchantQr();
          break;

        case 'scanner':
          await _handleScannerAction();
          break;

        case 'share':
          await _shareInvoice(amount);
          break;

        case 'p2p':
          await _handleP2pAction(amount);
          break;
        default:
          throw UnsupportedError(
            'Action terminal non prise en charge : $actionType',
          );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_errorMessageMapper.map(error)),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --------------------------------------------------
  // 6. CONSTRUCTION DE L'INTERFACE
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final bool isDark = widget.currentMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode : Icons.dark_mode,
            ),
            onPressed: _isLoading
                ? null
                : () {
                    widget.onThemeChanged(
                      isDark ? ThemeMode.light : ThemeMode.dark,
                    );
                  },
          ),
        ],
      ),
      body: TabTerminalWidget(
        amount: _amountString,
        currency: 'XOF',
        isDark: isDark,
        isLoading: _isLoading,
        onPressKey: _onKeyPressed,
        onScanQr: () => _handleAction('scanner'),
        onShowMyQr: () => _handleAction('my_qr'),
        onShareInvoice: () => _handleAction('share'),
        onSendMoneyP2P: () => _handleAction('p2p'),
      ),
    );
  }
}
