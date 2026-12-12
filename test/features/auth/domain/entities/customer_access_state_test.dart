import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';

void main() {
  group('CustomerAccessState', () {
    test('expose tous les états d’accès client attendus', () {
      expect(
        CustomerAccessState.values,
        [
          CustomerAccessState.authenticated,
          CustomerAccessState.merchantAuthenticated,
          CustomerAccessState.unauthenticated,
          CustomerAccessState.profileMissing,
          CustomerAccessState.unauthorizedRole,
          CustomerAccessState.inactive,
          CustomerAccessState.pinSetupRequired,
          CustomerAccessState.error,
        ],
      );
    });
  });
}
