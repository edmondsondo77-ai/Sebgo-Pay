import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/features/escrow/presentation/services/checkout_launcher.dart';

import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/widgets/escrow_payment_form.dart';
import 'package:sebgo_pay/features/escrow/presentation/models/payment_method_option.dart';

/// Masque la barre de défilement tout en conservant le défilement.
class NoScrollbarBehavior extends MaterialScrollBehavior {
  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

/// Écran public de paiement d'une facture Escrow.
class EscrowPaymentScreen extends StatefulWidget {
  final String paymentToken;
  final EscrowPaymentController controller;

  /// Indique si cet écran est responsable de la destruction
  /// du contrôleur reçu.
  ///
  /// false : contrôleur possédé par un parent.
  /// true  : contrôleur créé spécialement pour cet écran.
  final bool ownsController;

  /// Lanceur externe injectable pour faciliter les tests.
  final CheckoutLauncher? checkoutLauncher;

  const EscrowPaymentScreen({
    super.key,
    required this.paymentToken,
    required this.controller,
    this.ownsController = false,
    this.checkoutLauncher,
  });

  @override
  State<EscrowPaymentScreen> createState() => _EscrowPaymentScreenState();
}

class _EscrowPaymentScreenState extends State<EscrowPaymentScreen> {
  late CheckoutLauncher _checkoutLauncher;

  final TextEditingController _phoneController = TextEditingController();

  String _selectedCountryCode = 'BF';
  String _selectedPaymentMethod = '';

  static const Map<String, String> _countries = {
    'BF': 'Burkina Faso',
    'CI': "Côte d'Ivoire",
    'SN': 'Sénégal',
  };

  /// Méthodes déclarées activées dans le contrat serveur actuellement connu.
  ///
  /// Toute nouvelle méthode doit d'abord être activée et vérifiée
  /// côté backend avant d'être ajoutée ici.
  static const List<PaymentMethodOption> _supportedMethods = [
    // Burkina Faso
    PaymentMethodOption(
      countryCode: 'BF',
      id: 'ORANGE_BF',
      name: 'Orange Money Burkina Faso',
      subtitle: 'Paiement mobile Orange Money',
      icon: Icons.phone_android_rounded,
      color: Color(0xFFFF7900),
    ),
    PaymentMethodOption(
      countryCode: 'BF',
      id: 'MOOV_BF',
      name: 'Moov Money Burkina Faso',
      subtitle: 'Paiement mobile Moov Money',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFF0057B8),
    ),
    PaymentMethodOption(
      countryCode: 'BF',
      id: 'TELECEL_BF',
      name: 'Telecel Money Burkina Faso',
      subtitle: 'Paiement mobile Telecel Money',
      icon: Icons.sim_card_rounded,
      color: Color(0xFFE31E24),
    ),

    // Sénégal
    PaymentMethodOption(
      countryCode: 'SN',
      id: 'WAVE_SN',
      name: 'Wave Sénégal',
      subtitle: 'Paiement via la page sécurisée Wave',
      icon: Icons.waves_rounded,
      color: Color(0xFF1DC3F7),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkoutLauncher = widget.checkoutLauncher ?? CheckoutLauncher();
    _loadEscrow();
  }

  @override
  void didUpdateWidget(covariant EscrowPaymentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.checkoutLauncher != widget.checkoutLauncher) {
      _checkoutLauncher = widget.checkoutLauncher ?? CheckoutLauncher();
    }

    final controllerChanged = oldWidget.controller != widget.controller;
    final tokenChanged = oldWidget.paymentToken != widget.paymentToken;

    // L'ancien contrôleur est détruit uniquement si cet écran
    // en était le propriétaire.
    if (controllerChanged && oldWidget.ownsController) {
      oldWidget.controller.dispose();
    }

    if (controllerChanged || tokenChanged) {
      _phoneController.clear();
      _selectedCountryCode = 'BF';
      _selectedPaymentMethod = '';
      _loadEscrow();
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();

    // Un écran ne détruit jamais un contrôleur qui appartient
    // à son parent.
    if (widget.ownsController) {
      widget.controller.dispose();
    }

    super.dispose();
  }

  Future<void> _loadEscrow() async {
    await widget.controller.loadEscrow(
      widget.paymentToken.trim(),
    );
  }

  List<PaymentMethodOption> get _availableMethods {
    return _supportedMethods
        .where(
          (method) => method.countryCode == _selectedCountryCode,
        )
        .toList(growable: false);
  }

  Future<void> _processPayment() async {
    final controller = widget.controller;
    final paymentToken = widget.paymentToken.trim();

    if (!controller.isReady) return;

    final buyerPhone = _phoneController.text.trim();

    if (buyerPhone.isEmpty) {
      _showMessage('Veuillez saisir votre numéro de téléphone.');
      return;
    }

    if (_selectedPaymentMethod.isEmpty) {
      _showMessage(
        'Aucun moyen de paiement activé pour le pays sélectionné.',
      );
      return;
    }

    final attempt = await controller.submitPayment(
      paymentToken: paymentToken,
      buyerPhone: buyerPhone,
      countryCode: _selectedCountryCode,
      paymentMethod: _selectedPaymentMethod,
    );

    if (!mounted ||
        !identical(widget.controller, controller) ||
        widget.paymentToken.trim() != paymentToken) {
      return;
    }

    if (attempt == null) {
      _showMessage(
        controller.errorMessage ?? 'Impossible d’initier le paiement.',
        isError: true,
      );
      return;
    }

    // La tentative est maintenant pending.
    // Ne pas la recréer si l'ouverture du navigateur échoue.
    if (!attempt.hasRedirectUrl) {
      _showMessage(
        attempt.message ??
            'Demande transmise. En attente de confirmation du paiement.',
      );
      return;
    }

    final launchResult = await _checkoutLauncher.open(
      attempt.redirectUrl!,
    );

    if (!mounted ||
        !identical(widget.controller, controller) ||
        widget.paymentToken.trim() != paymentToken) {
      return;
    }

    switch (launchResult) {
      case CheckoutLaunchResult.invalidUrl:
        _showMessage(
          'La demande a été transmise, mais le lien sécurisé reçu est invalide. '
          'Ne relancez pas le paiement ; contactez le support.',
          isError: true,
        );
        return;

      case CheckoutLaunchResult.launchFailed:
        _showMessage(
          'La demande a été créée, mais la page de paiement n’a pas pu '
          'être ouverte. La tentative reste en attente.',
          isError: true,
        );
        return;

      case CheckoutLaunchResult.launched:
        _showMessage(
          'La page sécurisée est ouverte. Le paiement ne sera confirmé '
          'qu’après vérification par le serveur.',
        );
        return;
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;

        if (controller.isLoading ||
            controller.state == EscrowPaymentState.initial) {
          return _buildLoadingScaffold();
        }

        if (controller.hasError || controller.escrow == null) {
          return _buildErrorScaffold(
            controller.errorMessage ?? 'Impossible de charger cette facture.',
          );
        }

        return _buildPaymentScaffold();
      },
    );
  }

  Widget _buildLoadingScaffold() {
    return const Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Color(0xFF0D6EFD),
            ),
            SizedBox(height: 16),
            Text(
              'Chargement du coffre-fort Escrow...',
              style: TextStyle(
                color: Color(0xFF718096),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScaffold(String message) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('SebGo Pay'),
        backgroundColor: const Color(0xFF0D6EFD),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.link_off_rounded,
                size: 64,
                color: Colors.orangeAccent,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _loadEscrow,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentScaffold() {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text(
          "SebGo Pay • Afrique de l'Ouest",
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF0D6EFD),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ScrollConfiguration(
        behavior: NoScrollbarBehavior(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  elevation: 4,
                  shadowColor: Colors.black.withValues(alpha: 0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _buildCheckoutForm(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckoutForm() {
    final controller = widget.controller;

    return EscrowPaymentForm(
      invoice: controller.escrow!,
      phoneController: _phoneController,
      selectedCountryCode: _selectedCountryCode,
      countries: _countries,
      methods: _availableMethods,
      selectedPaymentMethod: _selectedPaymentMethod,
      paymentAttempt: controller.paymentAttempt,
      isSubmitting: controller.isSubmitting,
      isPending: controller.isPending,
      isReady: controller.isReady,
      onCountryChanged: (code) {
        setState(() {
          _selectedCountryCode = code;
          _selectedPaymentMethod = '';
        });
      },
      onPaymentMethodChanged: (methodId) {
        setState(() {
          _selectedPaymentMethod = methodId;
        });
      },
      onSubmit: _processPayment,
    );
  }
}
