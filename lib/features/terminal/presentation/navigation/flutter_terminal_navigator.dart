import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';

import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/p2p_recipient_screen.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/qr_scanner_screen.dart';

class FlutterTerminalNavigator implements TerminalNavigator {
  const FlutterTerminalNavigator();

  @override
  Future<String?> scanQr(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(),
      ),
    );
  }

  @override
  Future<PhoneRoutingResult?> openP2pRecipient(
    BuildContext context, {
    required double amount,
    required ContactPicker contactPicker,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
  }) {
    return Navigator.of(context).push<PhoneRoutingResult>(
      MaterialPageRoute(
        builder: (_) => P2pRecipientScreen(
          amount: amount,
          contactPicker: contactPicker,
          validateRecipientPhoneUseCase: validateRecipientPhoneUseCase,
        ),
      ),
    );
  }
}
