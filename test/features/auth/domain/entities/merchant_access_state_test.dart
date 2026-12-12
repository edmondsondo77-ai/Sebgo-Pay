import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';

void main() {
  group('MerchantAccessState', () {
    test('expose tous les états d’accès marchand attendus', () {
      expect(
        MerchantAccessState.values,
        [
          MerchantAccessState.authenticated,
          MerchantAccessState.unauthenticated,
          MerchantAccessState.profileMissing,
          MerchantAccessState.onboardingIncomplete,
          MerchantAccessState.unauthorizedRole,
          MerchantAccessState.inactive,
          MerchantAccessState.error,
        ],
      );
    });
  });
}
