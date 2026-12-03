import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';
import 'package:sebgo_pay/features/terminal/domain/errors/phone_number_format_exception.dart';

void main() {
  late PhoneNumberRouterImpl router;

  setUp(() {
    router = PhoneNumberRouterImpl();
  });

  group('PhoneNumberRouterImpl - formats internationaux', () {
    test('convertit un numéro commençant par 00', () {
      final result = router.route('0022670000000');

      expect(result.formattedPhone, '+22670000000');
      expect(result.countryCode, '+226');
      expect(result.countryName, 'Burkina Faso');
    });

    test('accepte un numéro explicitement international avec +', () {
      final result = router.route('+2250546155214');

      expect(result.formattedPhone, '+2250546155214');
      expect(result.countryCode, '+225');
      expect(result.countryName, "Côte d'Ivoire");
    });

    test('reconnaît un indicatif international sans le signe +', () {
      final result = router.route('22670000000');

      expect(result.formattedPhone, '+22670000000');
      expect(result.countryCode, '+226');
      expect(result.countryName, 'Burkina Faso');
    });

    test('rejette un indicatif sans numéro national', () {
      expect(
        () => router.route('226'),
        throwsA(isA<PhoneNumberFormatException>()),
      );
    });
  });
}
