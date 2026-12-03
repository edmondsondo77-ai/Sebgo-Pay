import 'package:material_ui/material_ui.dart';

/// Espace d'accueil du client authentifié.
class CustomerHomeScreen extends StatelessWidget {
  final Future<void> Function() onSignOut;

  final Future<String> Function({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) onSubmitMerchantApplication;

  const CustomerHomeScreen({
    super.key,
    required this.onSignOut,
    required this.onSubmitMerchantApplication,
  });

  Future<void> _showMerchantApplication(BuildContext context) async {
    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MerchantApplicationDialog(
        onSubmit: onSubmitMerchantApplication,
      ),
    );

    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Demande envoyée. Elle est en attente de validation.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SebGo Pay'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 64,
                    color: Color(0xFF0061FF),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Bienvenue sur SebGo Pay',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Votre espace client est actif.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Color(0xFF0061FF),
                          ),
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
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _showMerchantApplication(context),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Devenir marchand'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter'),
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
///
/// Les contrôleurs appartiennent à ce State et sont donc détruits
/// uniquement lorsque le formulaire est réellement retiré de l'arbre.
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
