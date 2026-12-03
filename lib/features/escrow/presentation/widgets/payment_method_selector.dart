import 'package:material_ui/material_ui.dart';

import '../models/payment_method_option.dart';

/// Sélecteur visuel des moyens de paiement disponibles.
class PaymentMethodSelector extends StatelessWidget {
  final List<PaymentMethodOption> methods;
  final String selectedMethodId;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const PaymentMethodSelector({
    super.key,
    required this.methods,
    required this.selectedMethodId,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Moyen de paiement',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 8),
        if (methods.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFED7AA)),
            ),
            child: const Text(
              'Aucun moyen de paiement n’est actuellement activé '
              'pour ce pays. La disponibilité sera activée après '
              'configuration du fournisseur.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF9A3412),
                height: 1.4,
              ),
            ),
          )
        else
          RadioGroup<String>(
            groupValue: selectedMethodId,
            onChanged: (String? value) {
              if (!enabled || value == null) return;
              onChanged(value);
            },
            child: Column(
              children: methods.map((method) {
                final isSelected = selectedMethodId == method.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: !enabled ? null : () => onChanged(method.id),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? method.color.withValues(alpha: 0.05)
                            : const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? method.color
                              : const Color(0xFFE2E8F0),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: method.color.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              method.icon,
                              color: method.color,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  method.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: isSelected
                                        ? const Color(0xFF1A202C)
                                        : const Color(0xFF4A5568),
                                  ),
                                ),
                                Text(
                                  method.subtitle,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Radio<String>(
                            value: method.id,
                            activeColor: method.color,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
