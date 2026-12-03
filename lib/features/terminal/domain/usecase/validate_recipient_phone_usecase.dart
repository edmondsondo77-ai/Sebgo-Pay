import '../entities/phone_routing_result.dart';
import '../services/phone_number_router.dart';

class ValidateRecipientPhoneUseCase {
  final PhoneNumberRouter router;

  const ValidateRecipientPhoneUseCase({
    required this.router,
  });

  PhoneRoutingResult execute(
    String input, {
    String defaultCountryCode = '+226',
  }) {
    return router.route(
      input,
      defaultCountryCode: defaultCountryCode,
    );
  }
}
