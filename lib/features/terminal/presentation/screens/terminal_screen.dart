import 'package:material_ui/material_ui.dart';

import '../widgets/terminal_action_button.dart';
import '../widgets/terminal_amount_display.dart';
import '../widgets/terminal_numeric_keypad.dart';

/// Widget sans état affichant l'interface du terminal marchand.
/// Les données et les callbacks sont fournis par MerchantTerminalController.
class TabTerminalWidget extends StatelessWidget {
  const TabTerminalWidget({
    super.key,
    required this.amount,
    required this.currency,
    required this.isDark,
    required this.isLoading,
    required this.onPressKey,
    required this.onScanQr,
    required this.onShowMyQr,
    required this.onShareInvoice,
    required this.onSendMoneyP2P,
  });

  final String amount;
  final String currency;
  final bool isDark;
  final bool isLoading;

  final ValueChanged<String> onPressKey;
  final VoidCallback onScanQr;
  final VoidCallback onShowMyQr;
  final VoidCallback onShareInvoice;
  final VoidCallback onSendMoneyP2P;

  static const Color _primaryBlue = Color(0xFF0061FF);
  static const Color _lightBackground = Color(0xFFF8F9FA);
  static const Color _darkBackground = Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    final double parsedAmount = double.tryParse(amount) ?? 0.0;

    // Les actions financières exigent un montant valide et positif.
    final bool isActionEnabled =
        parsedAmount.isFinite && parsedAmount > 0 && !isLoading;
    final bool isScannerEnabled = !isLoading;

    final Color panelColor = isDark ? const Color(0xFF17243A) : Colors.white;

    final Color panelBorderColor =
        isDark ? Colors.white10 : const Color(0xFFE5ECF5);

    final Color secondaryTextColor =
        isDark ? Colors.white70 : const Color(0xFF64748B);

    return Material(
      color: isDark ? _darkBackground : _lightBackground,
      child: SafeArea(
        child: Center(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildHeader(secondaryTextColor),
                    const SizedBox(height: 12),
                    TerminalAmountDisplay(
                      amount: amount,
                      currency: currency,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: panelColor,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: panelBorderColor,
                          width: 1,
                        ),
                        boxShadow: [
                          if (!isDark)
                            BoxShadow(
                              color: const Color(0xFF1E293B)
                                  .withValues(alpha: 0.045),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoading) ...[
                            const LinearProgressIndicator(minHeight: 3),
                            const SizedBox(height: 12),
                          ],
                          TerminalNumericKeypad(
                            isDark: isDark,
                            isLoading: isLoading,
                            onPressKey: onPressKey,
                          ),
                          const SizedBox(height: 10),
                          _buildActions(
                            isActionEnabled: isActionEnabled,
                            isScannerEnabled: isScannerEnabled,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color secondaryTextColor) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _primaryBlue.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.point_of_sale_rounded,
            color: _primaryBlue,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TERMINAL MARCHAND',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF17243A),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Préparez votre encaissement',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions({
    required bool isActionEnabled,
    required bool isScannerEnabled,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: 'Scanner',
                icon: Icons.qr_code_scanner,
                isPrimary: false,
                isDark: isDark,
                onPressed: isScannerEnabled ? onScanQr : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalActionButton(
                label: 'Mon QR',
                icon: Icons.qr_code,
                isPrimary: true,
                isDark: isDark,
                onPressed: isLoading ? null : onShowMyQr,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: 'Partager',
                icon: Icons.share_outlined,
                isPrimary: false,
                isDark: isDark,
                onPressed: isActionEnabled ? onShareInvoice : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalActionButton(
                label: "Envoi d'argent",
                icon: Icons.send_rounded,
                isPrimary: false,
                isDark: isDark,
                onPressed: isActionEnabled ? onSendMoneyP2P : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
