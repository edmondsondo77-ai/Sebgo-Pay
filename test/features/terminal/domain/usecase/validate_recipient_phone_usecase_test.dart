import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/phone_routing_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/phone_number_router.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';

class FakePhoneNumberRouter implements PhoneNumberRouter {
  String? receivedInput;
  String? receivedCountryCode;

  final PhoneRoutingResult result = const PhoneRoutingResult(
    formattedPhone: '+22670123456',
    countryName: 'Burkina Faso',
    countryCode: '+226',
    flagEmoji: '🇧🇫',
  );

  @override
  PhoneRoutingResult route(
    String input, {
    String defaultCountryCode = '+226',
  }) {
    receivedInput = input;
    receivedCountryCode = defaultCountryCode;
    return result;
  }
}

void main() {
  group('ValidateRecipientPhoneUseCase', () {
    late FakePhoneNumberRouter router;
    late ValidateRecipientPhoneUseCase useCase;

    setUp(() {
      router = FakePhoneNumberRouter();
      useCase = ValidateRecipientPhoneUseCase(router: router);
    });

    test('transmet le numéro au routeur', () {
      useCase.execute('70123456');

      expect(router.receivedInput, '70123456');
    });

    test('utilise le Burkina Faso par défaut', () {
      useCase.execute('70123456');

      expect(router.receivedCountryCode, '+226');
    });

    test('transmet un indicatif personnalisé', () {
      useCase.execute(
        '77123456',
        defaultCountryCode: '+221',
      );

      expect(router.receivedInput, '77123456');
      expect(router.receivedCountryCode, '+221');
    });

    test('retourne le résultat fourni par le routeur', () {
      final result = useCase.execute('70123456');

      expect(identical(result, router.result), isTrue);
      expect(result.formattedPhone, '+22670123456');
    });
  });
}
