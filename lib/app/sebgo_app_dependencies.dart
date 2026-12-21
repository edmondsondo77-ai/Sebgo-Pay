import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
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
import 'package:sebgo_pay/core/notifications/presentation/controllers/notification_coordinator.dart';

/// Contrat des dÃƒÂ©pendances nÃƒÂ©cessaires ÃƒÂ  l'application SebGo Pay.
///
/// Permet de sÃƒÂ©parer la composition des dÃƒÂ©pendances de leur utilisation
/// et de fournir des implÃƒÂ©mentations simulÃƒÂ©es pendant les tests.
abstract interface class SebGoAppDependencies {
  NotificationCoordinator createNotificationCoordinator();
  AuthSessionController createAuthSessionController();

  CustomerController createCustomerController();

  CustomerQrPaymentController createCustomerQrPaymentController();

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
