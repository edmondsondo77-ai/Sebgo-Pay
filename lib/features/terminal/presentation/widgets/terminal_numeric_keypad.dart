import 'package:material_ui/material_ui.dart';

class TerminalNumericKeypad extends StatelessWidget {
  const TerminalNumericKeypad({
    super.key,
    required this.isDark,
    required this.isLoading,
    required this.onPressKey,
  });

  final bool isDark;
  final bool isLoading;
  final ValueChanged<String> onPressKey;

  static const Color _primaryBlue = Color(0xFF0061FF);
  static const Color _darkSurface = Color(0xFF1E293B);

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.7,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        if (index == 9) {
          return _buildKey(
            onTap: isLoading ? null : () => onPressKey('C'),
            backgroundColor:
                isDark ? const Color(0xFF45252C) : const Color(0xFFFEECEC),
            borderColor:
                isDark ? const Color(0xFF71333C) : const Color(0xFFFECACA),
            child: const Text(
              'C',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.redAccent,
              ),
            ),
          );
        }

        if (index == 11) {
          return _buildKey(
            onTap: isLoading ? null : () => onPressKey('X'),
            backgroundColor:
                isDark ? const Color(0xFF1E3A5F) : const Color(0xFFEAF2FF),
            borderColor:
                isDark ? const Color(0xFF294B78) : const Color(0xFFD5E5FF),
            child: const Icon(
              Icons.backspace_outlined,
              color: _primaryBlue,
              size: 20,
            ),
          );
        }

        final String currentKey = index == 10 ? '0' : (index + 1).toString();

        return _buildKey(
          onTap: isLoading ? null : () => onPressKey(currentKey),
          backgroundColor: isDark ? _darkSurface : const Color(0xFFFFFFFF),
          borderColor:
              isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          child: Text(
            currentKey,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKey({
    required VoidCallback? onTap,
    required Color backgroundColor,
    required Color borderColor,
    required Widget child,
  }) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: _primaryBlue.withValues(alpha: 0.12),
        highlightColor: _primaryBlue.withValues(alpha: 0.06),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? const []
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}
