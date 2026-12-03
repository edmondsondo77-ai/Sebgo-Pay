import '../entities/phone_routing_result.dart';

abstract interface class PhoneNumberRouter {
  PhoneRoutingResult route(
    String input, {
    String defaultCountryCode = '+226',
  });
}
