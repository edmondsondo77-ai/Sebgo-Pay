import 'package:material_ui/material_ui.dart';

import '../../domain/entities/payment_attempt_entity.dart';
import '../../domain/entities/public_escrow_entity.dart';
import 'buyer_phone_field.dart';
import 'country_selector.dart';
import 'escrow_amount_card.dart';
import 'payment_method_selector.dart';
import 'payment_status_view.dart';
import '../models/payment_method_option.dart';

/// Formulaire public de paiement Escrow.
///
/// Responsabilités :
/// - assembler les composants visuels du formulaire ;
/// - afficher les informations de la facture ;
/// - transmettre les interactions à l'écran parent.
///
/// Ce widget ne connaît ni le contrôleur, ni les UseCases,
/// ni les services externes.
class EscrowPaymentForm extends StatelessWidget {
  final PublicEscrowEntity invoice;
  final TextEditingController phoneController;

  final String selectedCountryCode;
  final Map<String, String> countries;

  final List<PaymentMethodOption> methods;
  final String selectedPaymentMethod;

  final PaymentAttemptEntity? paymentAttempt;

  final bool isSubmitting;
  final bool isPending;
  final bool isReady;

  final ValueChanged<String> onCountryChanged;
  final ValueChanged<String> onPaymentMethodChanged;
  final VoidCallback onSubmit;

  const EscrowPaymentForm({
    super.key,
    required this.invoice,
    required this.phoneController,
    required this.selectedCountryCode,
    required this.countries,
    required this.methods,
    required this.selectedPaymentMethod,
    required this.onCountryChanged,
    required this.onPaymentMethodChanged,
    required this.onSubmit,
    this.paymentAttempt,
    this.isSubmitting = false,
    this.isPending = false,
    this.isReady = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBusy = isSubmitting || isPending;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSecurityBadge(),
        const SizedBox(height: 16),
        EscrowAmountCard(
          amount: invoice.amount,
          currency: invoice.currency,
        ),
        const SizedBox(height: 16),
        CountrySelector(
          selectedCountryCode: selectedCountryCode,
          countries: countries,
          enabled: !isBusy,
          onChanged: onCountryChanged,
        ),
        const SizedBox(height: 16),
        BuyerPhoneField(
          controller: phoneController,
          enabled: !isBusy,
        ),
        const SizedBox(height: 16),
        PaymentMethodSelector(
          methods: methods,
          selectedMethodId: selectedPaymentMethod,
          enabled: !isBusy,
          onChanged: onPaymentMethodChanged,
        ),
        if (paymentAttempt != null) ...[
          const SizedBox(height: 16),
          PaymentStatusView(attempt: paymentAttempt!),
        ],
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0D6EFD),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF9BBEF5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: (isSubmitting ||
                    isPending ||
                    !isReady ||
                    selectedPaymentMethod.isEmpty)
                ? null
                : onSubmit,
            child: isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    isPending
                        ? 'Demande envoyée — en attente'
                        : 'Valider le paiement '
                            '(${invoice.amount.toStringAsFixed(0)} '
                            '${invoice.currency})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Le paiement est confirmé uniquement après vérification '
          'par SebGo Pay et le prestataire.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF718096),
            fontSize: 11,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityBadge() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 8,
          horizontal: 16,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: const Color(0xFFC8E6C9),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_user_rounded,
              color: Color(0xFF2E7D32),
              size: 16,
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Paiement sécurisé par coffre-fort Escrow',
                style: TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
