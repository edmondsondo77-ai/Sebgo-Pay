import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';

abstract interface class TerminalNavigator {
  Future<String?> scanQr(BuildContext context);

  Future<PhoneRoutingResult?> openP2pRecipient(
    BuildContext context, {
    required double amount,
    required ContactPicker contactPicker,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
  });
}
