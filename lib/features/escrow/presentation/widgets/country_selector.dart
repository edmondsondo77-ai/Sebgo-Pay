import 'package:material_ui/material_ui.dart';

/// Sélecteur de pays indépendant de la logique métier Escrow.
class CountrySelector extends StatelessWidget {
  final String selectedCountryCode;
  final Map<String, String> countries;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const CountrySelector({
    super.key,
    required this.selectedCountryCode,
    required this.countries,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final entries = countries.entries.toList(growable: false);
    final selectedExists = countries.containsKey(selectedCountryCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pays de règlement',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Color(0xFF2D3748),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: enabled ? Colors.white : const Color(0xFFF1F3F5),
            border: Border.all(color: const Color(0xFFCBD5E0)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedExists ? selectedCountryCode : null,
              hint: const Text('Sélectionner un pays'),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF4A5568),
              ),
              items: entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                );
              }).toList(),
              onChanged: (String? code) {
                if (!enabled || code == null) return;
                onChanged(code);
              },
            ),
          ),
        ),
      ],
    );
  }
}
