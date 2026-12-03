import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';

// ============================================================
// AUTH - DATA
// ============================================================

import 'package:sebgo_pay/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/auth_repository_impl.dart';

import 'package:sebgo_pay/features/customer/data/datasources/customer_remote_datasource.dart';
import 'package:sebgo_pay/features/customer/data/repositories/customer_repository_impl.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_current_customer_profile_usecase.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/complete_customer_registration_usecase.dart';

// ============================================================
// AUTH - DOMAIN
// ============================================================

import 'package:sebgo_pay/features/auth/domain/repositories/auth_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/send_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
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

// ============================================================
// ESCROW - DATA
// ============================================================

import 'package:sebgo_pay/features/escrow/data/datasources/escrow_remote_datasource.dart';
import 'package:sebgo_pay/features/escrow/data/repositories/escrow_repository_impl.dart';

// ============================================================
// ESCROW - DOMAIN
// ============================================================

import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/get_public_escrow.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';

// ============================================================
// ESCROW - PRESENTATION
// ============================================================

import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/data/datasources/flutter_contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/data/services/phone_number_router_impl.dart';

/// Assemble les dÃ©pendances utilisÃ©es par l'application.
///
/// Les implÃ©mentations concrÃ¨tes sont construites ici.
/// Les UseCases dÃ©pendent uniquement des contrats Domain.
class InjectionContainer implements SebGoAppDependencies {
  final SupabaseClient _client;
  final AuthRepository _authRepository;
  final CustomerRepository _customerRepository;
  final TerminalRepository _terminalRepository;
  final TerminalAttemptRepository _terminalAttemptRepository;
  final EscrowRepository _escrowRepository;

  /// Initialise les repositories et leurs sources de donnÃ©es.
  InjectionContainer(SupabaseClient client)
      : _client = client,
        _authRepository = AuthRepositoryImpl(
          AuthRemoteDataSource(client),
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
        );

  // ==========================================================
  // AUTH - CONTROLLERS
  // ==========================================================

  /// Construit le contrÃ´leur partagÃ© de session et d'authentification.
  @override
  AuthSessionController createAuthSessionController() {
    final repository = _authRepository;

    return AuthSessionController(
      sendOtpUseCase: SendOtpUseCase(repository),
      verifyOtpUseCase: VerifyOtpUseCase(repository),
      checkActiveSessionUseCase: CheckActiveSessionUseCase(repository),
      getCurrentUserRoleUseCase: GetCurrentUserRoleUseCase(repository),
      hasAccountPinConfiguredUseCase:
          HasAccountPinConfiguredUseCase(repository),
      signOutUseCase: SignOutUseCase(repository),
    );
  }

  /// Construit le contrÃ´leur d'authentification client.
  @override
  CustomerController createCustomerController() {
    final repository = _customerRepository;

    return CustomerController(
      getCurrentCustomerProfileUseCase:
          GetCurrentCustomerProfileUseCase(repository),
      completeCustomerRegistrationUseCase:
          CompleteCustomerRegistrationUseCase(repository),
    );
  }

  /// Construit le contrÃ´leur d'authentification marchand.
  @override
  MerchantOnboardingController createMerchantOnboardingController() {
    final repository = _authRepository;

    return MerchantOnboardingController(
      checkMerchantAccessUseCase: createMerchantAccessUseCase(),
      checkOnboardingStatusUseCase: CheckOnboardingStatusUseCase(repository),
      verifyAccountPinUseCase: VerifyAccountPinUseCase(repository),
      completeMerchantOnboardingUseCase:
          CompleteMerchantOnboardingUseCase(repository),
      getCurrentUserRoleUseCase: GetCurrentUserRoleUseCase(repository),
      signOutUseCase: SignOutUseCase(repository),
    );
  }

  /// Construit le cas d'utilisation de vÃ©rification
  /// de l'accÃ¨s marchand.
  @override
  CheckMerchantAccessUseCase createMerchantAccessUseCase() {
    return CheckMerchantAccessUseCase(
      checkActiveSessionUseCase: CheckActiveSessionUseCase(_authRepository),
      getCurrentUserRoleUseCase: GetCurrentUserRoleUseCase(_authRepository),
      checkOnboardingStatusUseCase:
          CheckOnboardingStatusUseCase(_authRepository),
      checkActiveProfileUseCase: CheckActiveProfileUseCase(_authRepository),
    );
  }

  /// Construit le contrÃ´le d'accÃ¨s client.
  @override
  CheckCustomerAccessUseCase createCustomerAccessUseCase() {
    return CheckCustomerAccessUseCase(
      _authRepository,
      _authRepository,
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
  ValidateRecipientPhoneUseCase createValidateRecipientPhoneUseCase() {
    return ValidateRecipientPhoneUseCase(
      router: PhoneNumberRouterImpl(),
    );
  }

  // ==========================================================
  // ESCROW - CONTROLLERS
  // ==========================================================

  /// Construit le contrÃ´leur de paiement Escrow.
  @override
  EscrowPaymentController createEscrowPaymentController() {
    final repository = _escrowRepository;

    return EscrowPaymentController(
      getPublicEscrow: GetPublicEscrow(repository),
      initiateEscrowPayment: InitiateEscrowPayment(repository),
    );
  }

  @override
  String? getCurrentMerchantId() => _client.auth.currentUser?.id;
}
