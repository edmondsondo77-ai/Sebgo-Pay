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
    return Column(
      children: [
        Text(
          'MONTANT DE LA TRANSACTION',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.1,
            color: isDark ? Colors.white54 : Colors.grey.shade500,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          height: 48,
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _formatDisplay(amount),
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  currency,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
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
