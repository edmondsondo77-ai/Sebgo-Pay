import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

/// Espace d'accueil du client authentifié.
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

  const CustomerHomeScreen({
    super.key,
    required this.onSignOut,
    required this.onSubmitMerchantApplication,
    required this.onLoadMerchantOnboardingRequest,
    this.onMerchantStatusRefreshed,
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  MerchantOnboardingRequest? _request;
  bool _isLoadingRequest = true;
  bool _requestLoadInFlight = false;
  int _requestLoadGeneration = 0;
  bool _awaitingSubmittedRequest = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadRequest();
  }

  Future<void> _loadRequest({
    bool afterSubmission = false,
    bool isManualRefresh = false,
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

      final isApproved =
          request?.requestStatus.trim().toUpperCase() == 'APPROVED';

      if (isManualRefresh && isApproved) {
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
        child: Center(
          child: SingleChildScrollView(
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
                          style: theme.textTheme.headlineSmall?.copyWith(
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
