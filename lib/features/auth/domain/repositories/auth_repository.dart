import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

/// Contrat principal des responsabilités du module Auth.
abstract class AuthRepository
    implements
        AuthSessionRepository,
        MerchantOnboardingRepository,
        AccountPinRepository {}
