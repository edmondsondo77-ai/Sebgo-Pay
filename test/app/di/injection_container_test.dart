import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/app/di/injection_container.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';

void main() {
  late SupabaseClient client;
  late InjectionContainer container;

  setUp(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-publishable-key',
    );

    container = InjectionContainer(client);
  });

  group('InjectionContainer', () {
    test('cree le controleur de session', () {
      expect(
        container.createAuthSessionController(),
        isA<AuthSessionController>(),
      );
    });

    test('cree le controleur client', () {
      expect(
        container.createCustomerController(),
        isA<CustomerController>(),
      );
    });

    test('cree le controleur de paiement QR client', () {
      final controller = container.createCustomerQrPaymentController();

      expect(controller, isA<CustomerQrPaymentController>());

      controller.dispose();
    });
    test('cree le controleur onboarding marchand', () {
      expect(
        container.createMerchantOnboardingController(),
        isA<MerchantOnboardingController>(),
      );
    });

    test('cree le use case acces marchand', () {
      expect(
        container.createMerchantAccessUseCase(),
        isA<CheckMerchantAccessUseCase>(),
      );
    });

    test('cree le use case acces client', () {
      expect(
        container.createCustomerAccessUseCase(),
        isA<CheckCustomerAccessUseCase>(),
      );
    });

    test('cree le use case action terminal', () {
      expect(
        container.createTerminalActionUseCase(),
        isA<ProcessTerminalActionUsecase>(),
      );
    });
    test('cree le use case de validation du telephone destinataire', () {
      expect(
        container.createValidateRecipientPhoneUseCase(),
        isA<ValidateRecipientPhoneUseCase>(),
      );
    });

    test('cree le controleur de paiement Escrow', () {
      expect(
        container.createEscrowPaymentController(),
        isA<EscrowPaymentController>(),
      );
    });

    test('cree le use case de verification administrateur', () {
      expect(
        container.createAdminAccessUseCase(),
        isA<CheckAdminAccessUseCase>(),
      );
    });

    test('cree le controleur administrateur', () {
      final controller = container.createAdminController();
      expect(controller, isA<AdminController>());
      controller.dispose();
    });

    test('retourne null sans marchand connecte', () {
      expect(container.getCurrentMerchantId(), isNull);
    });
  });
}
