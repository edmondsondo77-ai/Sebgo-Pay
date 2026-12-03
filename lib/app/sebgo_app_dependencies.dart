import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

/// Contrat des dépendances nécessaires à l'application SebGo Pay.
///
/// Permet de séparer la composition des dépendances de leur utilisation
/// et de fournir des implémentations simulées pendant les tests.
abstract interface class SebGoAppDependencies {
  AuthSessionController createAuthSessionController();

  CustomerController createCustomerController();

  MerchantOnboardingController createMerchantOnboardingController();

  CheckMerchantAccessUseCase createMerchantAccessUseCase();

  CheckCustomerAccessUseCase createCustomerAccessUseCase();

  ProcessTerminalActionUsecase createTerminalActionUseCase();

  ContactPicker createContactPicker();

  ValidateRecipientPhoneUseCase createValidateRecipientPhoneUseCase();

  String? getCurrentMerchantId();

  EscrowPaymentController createEscrowPaymentController();
}
