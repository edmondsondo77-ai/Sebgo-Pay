import 'package:material_ui/material_ui.dart';

class TerminalActionButton extends StatelessWidget {
  const TerminalActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.isDark,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isPrimary;
  final bool isDark;
  final VoidCallback? onPressed;

  static const Color _primaryBlue = Color(0xFF0061FF);

  @override
  Widget build(BuildContext context) {
    final Widget buttonContent = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );

    if (isPrimary) {
      return SizedBox(
        height: 42,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onPressed,
          child: buttonContent,
        ),
      );
    }

    return SizedBox(
      height: 42,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? Colors.white70 : _primaryBlue,
          side: BorderSide(
            color: isDark ? Colors.white24 : Colors.grey.shade300,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: onPressed,
        child: buttonContent,
      ),
    );
  }
}
