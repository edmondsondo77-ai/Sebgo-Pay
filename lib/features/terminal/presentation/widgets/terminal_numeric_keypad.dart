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

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1.7,
      ),
      itemCount: 12,
      itemBuilder: (context, index) {
        if (index == 9) {
          return _buildKey(
            onTap: isLoading ? null : () => onPressKey('C'),
            color: Colors.red.withValues(
              alpha: isDark ? 0.15 : 0.08,
            ),
            child: const Text(
              'C',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
          );
        }

        if (index == 11) {
          return _buildKey(
            onTap: isLoading ? null : () => onPressKey('X'),
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F3F5),
            child: Icon(
              Icons.backspace_outlined,
              color: isDark ? Colors.white70 : Colors.grey.shade700,
              size: 18,
            ),
          );
        }

        final String currentKey = index == 10 ? '0' : (index + 1).toString();

        return _buildKey(
          onTap: isLoading ? null : () => onPressKey(currentKey),
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F3F5),
          child: Text(
            currentKey,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKey({
    required VoidCallback? onTap,
    required Color color,
    required Widget child,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(child: child),
      ),
    );
  }
}
