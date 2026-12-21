import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

/// Espace d'accueil du client authentifié.
class _QrPaymentAmountDialog extends StatefulWidget {
  const _QrPaymentAmountDialog({
    required this.merchantLabel,
    required this.businessType,
  });

  final String merchantLabel;

  final String businessType;
  @override
  State<_QrPaymentAmountDialog> createState() => _QrPaymentAmountDialogState();
}

class _QrPaymentAmountDialogState extends State<_QrPaymentAmountDialog> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Montant du paiement'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Marchand : ${widget.merchantLabel}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Activite : ',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Montant en XOF',
              hintText: 'Ex. : 5000',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(_amountController.text.trim());
          },
          child: const Text('Continuer'),
        ),
      ],
    );
  }
}

class CustomerHomeScreen extends StatefulWidget {
  final Future<void> Function() onSignOut;

  final Future<String> Function({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) onSubmitMerchantApplication;

  final Future<MerchantOnboardingRequest?> Function()
      onLoadMerchantOnboardingRequest;

  final Future<void> Function()? onMerchantStatusRefreshed;
  final TerminalNavigator? terminalNavigator;
  final CustomerQrPaymentController? qrPaymentController;
  final EscrowPaymentController? escrowPaymentController;

  const CustomerHomeScreen({
    super.key,
    required this.onSignOut,
    required this.onSubmitMerchantApplication,
    required this.onLoadMerchantOnboardingRequest,
    this.onMerchantStatusRefreshed,
    this.terminalNavigator,
    this.qrPaymentController,
    this.escrowPaymentController,
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen>
    with WidgetsBindingObserver {
  MerchantOnboardingRequest? _request;
  bool _isLoadingRequest = true;
  bool _requestLoadInFlight = false;
  int _requestLoadGeneration = 0;
  Timer? _requestPollingTimer;
  bool _isAppInForeground = true;
  bool _awaitingSubmittedRequest = false;
  String? _loadError;
  String? _pendingMerchantId;
  int? _pendingQrAmount;

  late final ScrollController _scrollController;
  bool _showScrollHint = false;

  void _updateScrollHint() {
    if (!mounted || !_scrollController.hasClients) return;

    final position = _scrollController.position;
    final shouldShow = position.maxScrollExtent > position.pixels + 24;

    if (_showScrollHint != shouldShow) {
      setState(() => _showScrollHint = shouldShow);
    }
  }

  bool _handleScrollMetrics(ScrollMetricsNotification notification) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScrollHint();
    });
    return false;
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_updateScrollHint);
    WidgetsBinding.instance.addObserver(this);
    _loadRequest();
  }

  void _updateRequestPolling() {
    final isPending = _request?.requestStatus.trim().toUpperCase() == 'PENDING';
    final shouldPoll = mounted && _isAppInForeground && isPending;

    if (!shouldPoll) {
      _requestPollingTimer?.cancel();
      _requestPollingTimer = null;
      return;
    }

    _requestPollingTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (!mounted ||
            !_isAppInForeground ||
            _requestLoadInFlight ||
            _request?.requestStatus.trim().toUpperCase() != 'PENDING') {
          return;
        }
        _loadRequest(isAutomaticRefresh: true);
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppInForeground = state == AppLifecycleState.resumed;
    _updateRequestPolling();

    if (_isAppInForeground) {
      _loadRequest(isManualRefresh: true);
    }
  }

  @override
  void dispose() {
    _requestPollingTimer?.cancel();
    _requestPollingTimer = null;
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_updateScrollHint)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadRequest({
    bool afterSubmission = false,
    bool isManualRefresh = false,
    bool isAutomaticRefresh = false,
  }) async {
    if (!mounted || _requestLoadInFlight) return;

    _requestLoadInFlight = true;
    final generation = ++_requestLoadGeneration;

    setState(() {
      _isLoadingRequest = true;
      _loadError = null;
    });

    try {
      final request = await widget.onLoadMerchantOnboardingRequest();

      if (!mounted || generation != _requestLoadGeneration) return;

      setState(() {
        _request = request;
        _isLoadingRequest = false;

        if (request != null) {
          _awaitingSubmittedRequest = false;
        } else if (afterSubmission) {
          _awaitingSubmittedRequest = true;
          _loadError =
              'Votre demande a été envoyée, mais son statut est momentanément '
              'indisponible. Réessayez de consulter votre dossier.';
        }
      });

      _updateRequestPolling();

      final isApproved =
          request?.requestStatus.trim().toUpperCase() == 'APPROVED';

      if ((isManualRefresh || isAutomaticRefresh) && isApproved) {
        try {
          await widget.onMerchantStatusRefreshed?.call();
        } catch (_) {
          // Le statut récupéré reste affiché si la synchronisation échoue.
        }
      }
    } catch (_) {
      if (!mounted || generation != _requestLoadGeneration) return;

      setState(() {
        _isLoadingRequest = false;
        _loadError = afterSubmission
            ? 'Votre demande a été envoyée, mais nous ne pouvons pas encore '
                'récupérer son statut. Réessayez.'
            : 'Impossible de récupérer votre dossier. Vérifiez votre '
                'connexion et réessayez.';

        if (afterSubmission) {
          _awaitingSubmittedRequest = true;
        }
      });
    } finally {
      if (mounted && generation == _requestLoadGeneration) {
        setState(() {
          _requestLoadInFlight = false;
        });
      }
    }
  }

  Future<void> _startQrPayment() async {
    final navigator = widget.terminalNavigator;
    final controller = widget.qrPaymentController;

    if (navigator == null || controller == null) return;

    if (controller.isCreating ||
        controller.isCreated ||
        controller.requiresVerification ||
        controller.isLookingUpMerchant) {
      return;
    }

    final merchantId = await navigator.scanQr(context);

    if (!mounted || merchantId == null || merchantId.trim().isEmpty) {
      return;
    }

    final normalizedMerchantId = merchantId.trim();
    final identity = await controller.getMerchantIdentity(
      normalizedMerchantId,
    );

    if (!mounted) return;

    if (identity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            controller.merchantLookupError ??
                'Impossible de vérifier ce marchand.',
          ),
        ),
      );
      return;
    }

    _pendingMerchantId = normalizedMerchantId;

    final amountText = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _QrPaymentAmountDialog(
        merchantLabel: identity.businessName,
        businessType: identity.businessType,
      ),
    );

    if (!mounted) return;

    if (amountText == null) {
      _pendingMerchantId = null;
      return;
    }

    final amount = int.tryParse(amountText);

    if (amount == null || amount <= 0) {
      _pendingMerchantId = null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez saisir un montant entier supérieur à zéro.',
          ),
        ),
      );
      return;
    }

    _pendingQrAmount = amount;
    await _createQrInvoice();
  }

  Future<void> _createQrInvoice() async {
    final controller = widget.qrPaymentController;
    final escrowController = widget.escrowPaymentController;
    final merchantId = _pendingMerchantId;
    final amount = _pendingQrAmount;

    if (controller == null ||
        merchantId == null ||
        amount == null ||
        amount <= 0) {
      return;
    }

    setState(() {});

    final invoice = await controller.createInvoice(
      merchantId: merchantId,
      amount: amount,
      currency: 'XOF',
    );

    if (!mounted) return;

    if (invoice != null && escrowController != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => EscrowPaymentScreen(
            paymentToken: invoice.paymentToken,
            controller: escrowController,
            ownsController: false,
          ),
        ),
      );
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _retryQrInvoice() async {
    final controller = widget.qrPaymentController;

    if (controller == null || !controller.requiresVerification) return;

    // Le contrôleur reste la source de vérité, même après recréation de l'Ã©cran.
    _pendingMerchantId = controller.pendingMerchantId;
    _pendingQrAmount = controller.pendingAmount;

    await _createQrInvoice();
  }

  String _maskMerchantId(String merchantId) {
    final normalized = merchantId.trim();

    if (normalized.length <= 12) return normalized;

    return '${normalized.substring(0, 8)}...'
        '${normalized.substring(normalized.length - 4)}';
  }

  Widget _buildQrPaymentSection() {
    final controller = widget.qrPaymentController;

    if (controller == null || widget.terminalNavigator == null) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final invoice = controller.invoice;
        final pendingMerchantId =
            _pendingMerchantId ?? controller.pendingMerchantId;
        final pendingAmount = _pendingQrAmount ?? controller.pendingAmount;

        Widget content;

        if (controller.isCreating) {
          content = const Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Text('Création de votre facture en cours...'),
              ),
            ],
          );
        } else if (controller.isCreated && invoice != null) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle, color: colors.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Facture créée avec succès',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Montant : ${invoice.amount} ${invoice.currency}',
              ),
              Text('Statut : ${invoice.status}'),
              Text(
                'Référence : ${_maskMerchantId(invoice.transactionId)}',
              ),
              const SizedBox(height: 8),
              const Text(
                'La facture est créée. Aucun paiement n’a encore été effectué.',
              ),
            ],
          );
        } else if (controller.requiresVerification) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Vérification nécessaire',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                controller.errorMessage ??
                    'Le résultat de la demande précédente est incertain.',
              ),
              const SizedBox(height: 8),
              Text(
                'Marchand : ${pendingMerchantId == null ? "Indisponible" : _maskMerchantId(pendingMerchantId)}',
              ),
              Text(
                'Montant : ${pendingAmount ?? 0} XOF',
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _retryQrInvoice,
                icon: const Icon(Icons.refresh),
                label: const Text('Vérifier la tentative précédente'),
              ),
              const Text(
                'Ne modifiez pas le marchand ni le montant avant vérification.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          );
        } else if (controller.hasError) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.errorMessage ?? 'Création de facture impossible.',
                style: TextStyle(color: colors.error),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _startQrPayment,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Réessayer avec un QR'),
              ),
            ],
          );
        } else {
          content = SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _startQrPayment,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scanner pour payer'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          );
        }

        return Card(
          color: colors.surfaceContainerLow,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Paiement par QR code',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 12),
                content,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRefreshButton({String label = 'Actualiser mon dossier'}) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: _requestLoadInFlight
            ? null
            : () => _loadRequest(isManualRefresh: true),
        icon: _requestLoadInFlight
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh),
        label: Text(_requestLoadInFlight ? 'Actualisation...' : label),
      ),
    );
  }

  Future<void> _showMerchantApplication() async {
    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MerchantApplicationDialog(
        onSubmit: widget.onSubmitMerchantApplication,
      ),
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Demande envoyée. Elle est en attente de validation.',
          ),
        ),
      );

      await _loadRequest(afterSubmission: true);
    }
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    return '$day/$month/${localDate.year}';
  }

  Widget _buildApplyButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton.icon(
        onPressed: _showMerchantApplication,
        icon: const Icon(Icons.storefront_outlined),
        label: const Text('Devenir marchand'),
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildRequestCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String message,
    Widget? extra,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(message),
            if (extra != null) ...[
              const SizedBox(height: 12),
              extra,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingSection(BuildContext context) {
    final request = _request;

    if (_isLoadingRequest && request == null && !_awaitingSubmittedRequest) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Chargement de votre dossier marchand...'),
            ],
          ),
        ),
      );
    }

    if (request == null) {
      if (_loadError != null) {
        return _buildRequestCard(
          context: context,
          icon: Icons.cloud_off_outlined,
          title: 'Dossier momentanément indisponible',
          message: _loadError!,
          extra: _buildRefreshButton(label: 'Réessayer'),
        );
      }

      if (_awaitingSubmittedRequest) {
        return _buildRequestCard(
          context: context,
          icon: Icons.hourglass_top,
          title: 'Demande en cours de synchronisation',
          message: 'Votre demande a été soumise. Consultez à nouveau son '
              'statut avant toute nouvelle démarche.',
          extra: _buildRefreshButton(),
        );
      }

      return _buildApplyButton();
    }

    final status = request.requestStatus.trim().toUpperCase();

    Widget statusContent;

    switch (status) {
      case 'PENDING':
        statusContent = _buildRequestCard(
          context: context,
          icon: Icons.hourglass_top_rounded,
          title: 'Demande en attente de validation',
          message: 'Votre dossier pour « ${request.businessName} » a bien '
              'été reçu. Notre équipe doit encore l’examiner.',
          extra: Text('Soumise le ${_formatDate(request.submittedAt)}'),
        );
        break;

      case 'REJECTED':
        statusContent = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildRequestCard(
              context: context,
              icon: Icons.info_outline,
              title: 'Demande non approuvée',
              message: 'Votre demande pour « ${request.businessName} » '
                  'n’a pas été approuvée.',
              extra: Text(
                request.rejectionReason?.trim().isNotEmpty == true
                    ? 'Motif : ${request.rejectionReason}'
                    : 'Aucun motif détaillé n’a été communiqué.',
              ),
            ),
            const SizedBox(height: 16),
            _buildApplyButton(),
          ],
        );
        break;

      case 'APPROVED':
        statusContent = _buildRequestCard(
          context: context,
          icon: Icons.verified_outlined,
          title: 'Demande approuvée',
          message: 'Votre demande pour « ${request.businessName} » '
              'a été approuvée. Votre accès marchand reste soumis '
              'aux contrôles habituels de votre compte.',
          extra: Text('Soumise le ${_formatDate(request.submittedAt)}'),
        );
        break;

      default:
        statusContent = _buildRequestCard(
          context: context,
          icon: Icons.info_outline,
          title: 'Statut de demande',
          message: 'Le statut actuel de votre dossier est : '
              '${request.requestStatus}.',
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        statusContent,
        if (_loadError != null) ...[
          const SizedBox(height: 8),
          Text(
            _loadError!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        _buildRefreshButton(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SebGo Pay'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: _handleScrollMetrics,
                child: Center(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 42,
                                    color: colors.primary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Bienvenue sur SebGo Pay',
                                  textAlign: TextAlign.center,
                                  style:
                                      theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Votre espace client est actif.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Card(
                            color: colors.surfaceContainerLow,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(color: colors.outlineVariant),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(18),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.info_outline_rounded),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Vous pouvez utiliser votre compte client pour payer. '
                                      'Votre PIN personnel reste le même si votre demande '
                                      'marchand est approuvée.',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildQrPaymentSection(),
                          const SizedBox(height: 20),
                          _buildOnboardingSection(context),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: widget.onSignOut,
                              icon: const Icon(Icons.logout),
                              label: const Text('Se déconnecter'),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              child: _showScrollHint
                  ? Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        border: Border(
                          top: BorderSide(
                            color: colors.outlineVariant,
                            width: 0.6,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.inverseSurface,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: colors.shadow.withValues(alpha: 0.10),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: colors.onInverseSurface,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Faites défiler pour voir plus',
                                  style: TextStyle(
                                    color: colors.onInverseSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formulaire de demande marchand.
class _MerchantApplicationDialog extends StatefulWidget {
  final Future<String> Function({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) onSubmit;

  const _MerchantApplicationDialog({
    required this.onSubmit,
  });

  @override
  State<_MerchantApplicationDialog> createState() =>
      _MerchantApplicationDialogState();
}

class _MerchantApplicationDialogState
    extends State<_MerchantApplicationDialog> {
  final _businessNameController = TextEditingController();
  final _businessTypeController = TextEditingController();
  final _registrationNumberController = TextEditingController();
  final _businessDescriptionController = TextEditingController();

  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessTypeController.dispose();
    _registrationNumberController.dispose();
    _businessDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final businessName = _businessNameController.text.trim();
    final businessType = _businessTypeController.text.trim();

    if (businessName.isEmpty || businessType.isEmpty) {
      setState(() {
        _error = 'Le nom commercial et le type d’activité sont obligatoires.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await widget.onSubmit(
        businessName: businessName,
        businessType: businessType,
        registrationNumber: _registrationNumberController.text.trim().isEmpty
            ? null
            : _registrationNumberController.text.trim(),
        businessDescription: _businessDescriptionController.text.trim().isEmpty
            ? null
            : _businessDescriptionController.text.trim(),
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
        _error = 'Impossible de soumettre la demande. '
            'Vérifiez votre connexion et réessayez.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Devenir marchand'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Soumettez les informations de votre activité. '
              'Votre compte restera client jusqu’à la validation.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _businessNameController,
              textCapitalization: TextCapitalization.words,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Nom commercial *',
              ),
            ),
            TextField(
              controller: _businessTypeController,
              textCapitalization: TextCapitalization.words,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Type d’activité *',
              ),
            ),
            TextField(
              controller: _registrationNumberController,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Numéro d’enregistrement (facultatif)',
              ),
            ),
            TextField(
              controller: _businessDescriptionController,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (facultatif)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Soumettre la demande'),
        ),
      ],
    );
  }
}
