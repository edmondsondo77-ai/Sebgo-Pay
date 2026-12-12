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
    final Color secondaryForeground =
        isDark ? Colors.white : const Color(0xFF0061FF);

    final Color secondaryBorder =
        isDark ? Colors.white24 : const Color(0xFFDCE5F2);

    final Widget buttonContent = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );

    final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    if (isPrimary) {
      return SizedBox(
        height: 46,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _primaryBlue.withValues(alpha: 0.35),
            disabledForegroundColor: Colors.white70,
            elevation: 0,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: buttonShape,
          ),
          onPressed: onPressed,
          child: buttonContent,
        ),
      );
    }

    return SizedBox(
      height: 46,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: secondaryForeground,
          disabledForegroundColor: isDark ? Colors.white38 : Colors.black38,
          side: BorderSide(
            color: secondaryBorder,
            width: 1.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: buttonShape,
        ),
        onPressed: onPressed,
        child: buttonContent,
      ),
    );
  }
}
