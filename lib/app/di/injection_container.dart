import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';

import 'package:sebgo_pay/features/admin/data/datasources/admin_remote_datasource.dart';
import 'package:sebgo_pay/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/list_merchant_applications_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/review_merchant_application_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';

// ============================================================
// AUTH - DATA
// ============================================================

import 'package:sebgo_pay/features/auth/data/datasources/auth_session_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/datasources/account_pin_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';

import 'package:sebgo_pay/features/auth/data/repositories/auth_session_repository_impl.dart';
import 'package:sebgo_pay/features/auth/data/repositories/account_pin_repository_impl.dart';
import 'package:sebgo_pay/features/auth/data/repositories/merchant_onboarding_repository_impl.dart';

// ============================================================
// AUTH - DOMAIN
// ============================================================

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

import 'package:sebgo_pay/features/auth/domain/usecase/send_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_my_merchant_onboarding_request_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_account_pin_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/complete_merchant_onboarding_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_profile_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/has_account_pin_configured_usecase.dart';

// ============================================================
// AUTH - PRESENTATION
// ============================================================

import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';

// ============================================================
// CUSTOMER - DATA / DOMAIN / PRESENTATION
// ============================================================

import 'package:sebgo_pay/features/customer/data/datasources/customer_remote_datasource.dart';
import 'package:sebgo_pay/features/customer/data/repositories/customer_repository_impl.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_current_customer_profile_usecase.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/complete_customer_registration_usecase.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';

// ============================================================
// TERMINAL - DATA
// ============================================================

import 'package:sebgo_pay/features/terminal/data/datasources/terminal_remote_datasource.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/terminal_attempt_local_datasource.dart';
import 'package:sebgo_pay/features/terminal/data/repositories/terminal_repository_impl.dart';
import 'package:sebgo_pay/features/terminal/data/repositories/terminal_attempt_repository_impl.dart';

// ============================================================
// TERMINAL - DOMAIN
// ============================================================

import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_attempt_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';

// ============================================================
// TERMINAL - SERVICES
// ============================================================

import 'package:sebgo_pay/features/terminal/data/datasources/flutter_contact_picker.dart';
import 'package:sebgo_pay/features/terminal/data/services/share_plus_invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/flutter_terminal_navigator.dart';
import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';

// ============================================================
// ESCROW - DATA / DOMAIN / PRESENTATION
// ============================================================

import 'package:sebgo_pay/features/escrow/data/datasources/escrow_remote_datasource.dart';
import 'package:sebgo_pay/features/escrow/data/repositories/escrow_repository_impl.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';

/// Assemble les dÃƒÆ’Ã‚Â©pendances utilisÃƒÆ’Ã‚Â©es par l'application.
///
/// Les implÃƒÆ’Ã‚Â©mentations concrÃƒÆ’Ã‚Â¨tes sont construites ici.
/// Les UseCases dÃƒÆ’Ã‚Â©pendent uniquement des contrats Domain.
class InjectionContainer implements SebGoAppDependencies {
  final SupabaseClient _client;

  // AUTH
  final AuthSessionRepository _authSessionRepository;
  final AccountPinRepository _accountPinRepository;
  final MerchantOnboardingRepository _merchantOnboardingRepository;

  // CUSTOMER
  final CustomerRepository _customerRepository;

  // TERMINAL
  final TerminalRepository _terminalRepository;
  final TerminalAttemptRepository _terminalAttemptRepository;

  // ESCROW
  final EscrowRepository _escrowRepository;

  // ADMIN
  final AdminRepository _adminRepository;

  /// Initialise les repositories et leurs sources de donnÃƒÆ’Ã‚Â©es.
  InjectionContainer(SupabaseClient client)
      : _client = client,
        _authSessionRepository = AuthSessionRepositoryImpl(
          AuthSessionRemoteDataSource(client),
        ),
        _accountPinRepository = AccountPinRepositoryImpl(
          AccountPinRemoteDataSource(client),
        ),
        _merchantOnboardingRepository = MerchantOnboardingRepositoryImpl(
          MerchantOnboardingRemoteDataSource(client),
        ),
        _customerRepository = CustomerRepositoryImpl(
          CustomerRemoteDataSource(client),
        ),
        _terminalRepository = TerminalRepositoryImpl(
          TerminalRemoteDataSource(client),
        ),
        _terminalAttemptRepository = TerminalAttemptRepositoryImpl(
          TerminalAttemptLocalDataSource(
            storage: const FlutterSecureStorage(),
          ),
        ),
        _escrowRepository = EscrowRepositoryImpl(
          EscrowRemoteDataSource(client),
        ),
        _adminRepository = AdminRepositoryImpl(
          AdminRemoteDataSource(client),
        );

  // ==========================================================
  // AUTH - CONTROLLERS
  // ==========================================================

  /// Construit le contrÃƒÆ’Ã‚Â´leur partagÃƒÆ’Ã‚Â© de session et d'authentification.
  @override
  AuthSessionController createAuthSessionController() {
    return AuthSessionController(
      sendOtpUseCase: SendOtpUseCase(_authSessionRepository),
      verifyOtpUseCase: VerifyOtpUseCase(_authSessionRepository),
      checkActiveSessionUseCase:
          CheckActiveSessionUseCase(_authSessionRepository),
      getCurrentUserRoleUseCase:
          GetCurrentUserRoleUseCase(_authSessionRepository),
      hasAccountPinConfiguredUseCase:
          HasAccountPinConfiguredUseCase(_accountPinRepository),
      signOutUseCase: SignOutUseCase(_authSessionRepository),
    );
  }

  /// Construit le contrÃƒÆ’Ã‚Â´leur d'authentification client.
  @override
  CustomerController createCustomerController() {
    return CustomerController(
      getCurrentCustomerProfileUseCase:
          GetCurrentCustomerProfileUseCase(_customerRepository),
      completeCustomerRegistrationUseCase:
          CompleteCustomerRegistrationUseCase(_customerRepository),
    );
  }

  /// Construit le contrÃƒÆ’Ã‚Â´leur d'authentification marchand.
  @override
  MerchantOnboardingController createMerchantOnboardingController() {
    return MerchantOnboardingController(
      checkMerchantAccessUseCase: createMerchantAccessUseCase(),
      checkOnboardingStatusUseCase:
          CheckOnboardingStatusUseCase(_merchantOnboardingRepository),
      getMyMerchantOnboardingRequestUseCase:
          GetMyMerchantOnboardingRequestUseCase(_merchantOnboardingRepository),
      verifyAccountPinUseCase: VerifyAccountPinUseCase(_accountPinRepository),
      completeMerchantOnboardingUseCase:
          CompleteMerchantOnboardingUseCase(_merchantOnboardingRepository),
      getCurrentUserRoleUseCase:
          GetCurrentUserRoleUseCase(_authSessionRepository),
      signOutUseCase: SignOutUseCase(_authSessionRepository),
    );
  }

  /// Construit le cas d'utilisation de vÃƒÆ’Ã‚Â©rification de l'accÃƒÆ’Ã‚Â¨s marchand.
  @override
  CheckMerchantAccessUseCase createMerchantAccessUseCase() {
    return CheckMerchantAccessUseCase(
      checkActiveSessionUseCase:
          CheckActiveSessionUseCase(_authSessionRepository),
      getCurrentUserRoleUseCase:
          GetCurrentUserRoleUseCase(_authSessionRepository),
      checkOnboardingStatusUseCase:
          CheckOnboardingStatusUseCase(_merchantOnboardingRepository),
      checkActiveProfileUseCase:
          CheckActiveProfileUseCase(_authSessionRepository),
    );
  }

  /// Construit le contrÃƒÆ’Ã‚Â´le d'accÃƒÆ’Ã‚Â¨s client.
  @override
  CheckCustomerAccessUseCase createCustomerAccessUseCase() {
    return CheckCustomerAccessUseCase(
      _authSessionRepository,
      _accountPinRepository,
    );
  }

  // ==========================================================
  // TERMINAL - USE CASES
  // ==========================================================

  /// Construit le cas d'utilisation du terminal marchand.
  @override
  ProcessTerminalActionUsecase createTerminalActionUseCase() {
    return ProcessTerminalActionUsecase(
      repository: _terminalRepository,
      attemptRepository: _terminalAttemptRepository,
    );
  }

  @override
  ContactPicker createContactPicker() => const FlutterContactPicker();

  @override
  InvoiceSharer createInvoiceSharer() => const SharePlusInvoiceSharer();

  @override
  TerminalNavigator createTerminalNavigator() =>
      const FlutterTerminalNavigator();

  @override
  ValidateRecipientPhoneUseCase createValidateRecipientPhoneUseCase() {
    return ValidateRecipientPhoneUseCase(
      router: PhoneNumberRouterImpl(),
    );
  }

  // ==========================================================
  // ESCROW - CONTROLLERS
  // ==========================================================

  /// Construit le contrÃƒÆ’Ã‚Â´leur de paiement Escrow.
  @override
  EscrowPaymentController createEscrowPaymentController() {
    return EscrowPaymentController(
      getPublicEscrow: GetPublicEscrow(_escrowRepository),
      initiateEscrowPayment: InitiateEscrowPayment(_escrowRepository),
    );
  }

  // ==========================================================
  // ADMIN - USE CASES AND CONTROLLER
  // ==========================================================

  @override
  CheckAdminAccessUseCase createAdminAccessUseCase() {
    return CheckAdminAccessUseCase(_adminRepository);
  }

  @override
  AdminController createAdminController() {
    return AdminController(
      listApplicationsUseCase:
          ListMerchantApplicationsUseCase(_adminRepository),
      reviewApplicationUseCase:
          ReviewMerchantApplicationUseCase(_adminRepository),
    );
  }

  @override
  String? getCurrentMerchantId() => _client.auth.currentUser?.id;
}
