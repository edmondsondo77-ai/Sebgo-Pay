import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Champ de saisie du numéro de téléphone avec sélecteur de pays délégué à l'écran.
class PhoneInput extends StatelessWidget {
  final TextEditingController controller;
  final String countryFlag;
  final String dialCode;
  final int maxLength;
  final VoidCallback onCountryTap;
  final ValueChanged<String> onChanged;

  const PhoneInput({
    super.key,
    required this.controller,
    required this.countryFlag,
    required this.dialCode,
    required this.maxLength,
    required this.onCountryTap,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD1D5DB), width: 1.5),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onCountryTap,
            child: Row(
              children: [
                Text(countryFlag, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Text(
                  dialCode,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1677FF),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(height: 28, width: 1.5, color: const Color(0xFFD1D5DB)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              maxLength: maxLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: onChanged,
              decoration: const InputDecoration(
                hintText: 'Numéro de téléphone',
                border: InputBorder.none,
                counterText: '',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
