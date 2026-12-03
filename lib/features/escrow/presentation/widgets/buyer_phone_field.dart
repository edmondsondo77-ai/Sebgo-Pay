import 'package:material_ui/material_ui.dart';

/// Champ de saisie du numéro de téléphone du payeur.
///
/// Responsabilités :
/// - afficher le libellé du champ ;
/// - permettre la saisie du numéro ;
/// - transmettre la saisie au contrôleur fourni par le parent.
///
/// Ce widget ne réalise aucune validation métier.
class BuyerPhoneField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String hintText;

  const BuyerPhoneField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.label = 'Numéro de téléphone (payeur)',
    this.hintText = 'Ex. : +226 70 00 00 00',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(
              Icons.phone_rounded,
              color: Color(0xFF0D6EFD),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 12,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF0D6EFD),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
