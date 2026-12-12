import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';

/// Contrat des dÃ©pendances nÃ©cessaires Ã  l'application SebGo Pay.
///
/// Permet de sÃ©parer la composition des dÃ©pendances de leur utilisation
/// et de fournir des implÃ©mentations simulÃ©es pendant les tests.
abstract interface class SebGoAppDependencies {
  AuthSessionController createAuthSessionController();

  CustomerController createCustomerController();

  MerchantOnboardingController createMerchantOnboardingController();

  CheckMerchantAccessUseCase createMerchantAccessUseCase();

  CheckCustomerAccessUseCase createCustomerAccessUseCase();

  ProcessTerminalActionUsecase createTerminalActionUseCase();

  ContactPicker createContactPicker();

  InvoiceSharer createInvoiceSharer();

  TerminalNavigator createTerminalNavigator();

  ValidateRecipientPhoneUseCase createValidateRecipientPhoneUseCase();

  String? getCurrentMerchantId();

  EscrowPaymentController createEscrowPaymentController();

  CheckAdminAccessUseCase createAdminAccessUseCase();

  AdminController createAdminController();
}
