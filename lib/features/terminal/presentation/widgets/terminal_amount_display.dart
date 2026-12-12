import 'package:material_ui/material_ui.dart';

class TerminalAmountDisplay extends StatelessWidget {
  const TerminalAmountDisplay({
    super.key,
    required this.amount,
    required this.currency,
    required this.isDark,
  });

  final String amount;
  final String currency;
  final bool isDark;

  static const Color _primaryBlue = Color(0xFF0061FF);
  static final RegExp _thousandsRegExp = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');

  String _formatDisplay(String value) {
    if (value.isEmpty || value == '0') return '0';

    return value.replaceAllMapped(
      _thousandsRegExp,
      (match) => '${match[1]} ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedAmount = _formatDisplay(amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'MONTANT DE LA TRANSACTION',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.1,
            color: isDark ? Colors.white54 : Colors.grey.shade600,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
            boxShadow: isDark
                ? const []
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formattedAmount,
                  style: TextStyle(
                    // Contrat conservé : le test du contrôleur
                    // identifie le montant grâce à cette taille.
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  currency,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
