import 'package:material_ui/material_ui.dart';

import '../widgets/terminal_action_button.dart';
import '../widgets/terminal_amount_display.dart';
import '../widgets/terminal_numeric_keypad.dart';

/// Widget sans etat affichant l'interface du terminal marchand.
/// Les donnees et les callbacks sont fournis par MerchantTerminalController.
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

  @override
  Widget build(BuildContext context) {
    final double parsedAmount = double.tryParse(amount) ?? 0.0;

    // Les actions financieres exigent un montant valide et positif.
    final bool isActionEnabled =
        parsedAmount.isFinite && parsedAmount > 0 && !isLoading;
    final bool isScannerEnabled = !isLoading;

    return Material(
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8F9FA),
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
                    TerminalAmountDisplay(
                      amount: amount,
                      currency: currency,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 10),
                    if (isLoading) ...[
                      const LinearProgressIndicator(minHeight: 3),
                      const SizedBox(height: 10),
                    ],
                    TerminalNumericKeypad(
                      isDark: isDark,
                      isLoading: isLoading,
                      onPressKey: onPressKey,
                    ),
                    const SizedBox(height: 12),
                    Column(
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
                                onPressed:
                                    isActionEnabled ? onShareInvoice : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalActionButton(
                                label: "Envoi d'argent",
                                icon: Icons.send_rounded,
                                isPrimary: false,
                                isDark: isDark,
                                onPressed:
                                    isActionEnabled ? onSendMoneyP2P : null,
                              ),
                            ),
                          ],
                        ),
                      ],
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
}
