import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

class AppRouter {
  AppRouter._();

  static List<String> _getSegments(String path) {
    return path.split('/').where((segment) => segment.isNotEmpty).toList();
  }

  static List<String> _getHashSegments(String fragment) {
    if (fragment.isEmpty) return [];

    return _getSegments(Uri.parse(fragment).path);
  }

  /// Prend en charge :
  /// - /pay/{token}
  /// - #/pay/{token}
  static String? getPaymentToken(Uri uri) {
    final pathSegments = _getSegments(uri.path);
    final hashSegments = _getHashSegments(uri.fragment);

    if (pathSegments.isNotEmpty && pathSegments.first == 'pay') {
      if (pathSegments.length < 2) return null;

      final token = pathSegments[1].trim();
      return token.isEmpty ? null : token;
    }

    if (hashSegments.isNotEmpty && hashSegments.first == 'pay') {
      if (hashSegments.length < 2) return null;

      final token = hashSegments[1].trim();
      return token.isEmpty ? null : token;
    }

    return null;
  }

  /// Routes statiques protÃƒÂ©gÃƒÂ©es par l'accÃƒÂ¨s marchand
  /// et le verrouillage PIN.
  static Map<String, WidgetBuilder> getRoutes({
    required String? Function() getMerchantId,
    required ValueChanged<ThemeMode> onThemeChanged,
    required ThemeMode currentMode,
    required ProcessTerminalActionUsecase processActionUsecase,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
    required ContactPicker contactPicker,
    required InvoiceSharer invoiceSharer,
    required TerminalNavigator terminalNavigator,
    required MerchantOnboardingController onboardingController,
    required MerchantAccessState? merchantAccessState,
    required bool isTerminalUnlocked,
    required VoidCallback onUnlocked,
    required bool Function() isSessionValid,
    required VoidCallback onSignedOut,
  }) {
    return {
      '/terminal': (context) {
        final merchantId = getMerchantId();

        if (merchantId == null || merchantId.isEmpty) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Session marchand absente. Veuillez vous reconnecter.',
              ),
            ),
          );
        }

        if (merchantAccessState != MerchantAccessState.authenticated) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Acc\u00E8s marchand non autoris\u00E9. '
                'Veuillez revenir \u00E0 l\u2019\u00E9cran de connexion.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!isTerminalUnlocked) {
          return PinLockScreen(
            onThemeChanged: onThemeChanged,
            currentMode: currentMode,
            controller: onboardingController,
            onUnlocked: onUnlocked,
            isSessionValid: isSessionValid,
            onSignedOut: onSignedOut,
          );
        }

        return MerchantTerminalController(
          onThemeChanged: onThemeChanged,
          currentMode: currentMode,
          processActionUsecase: processActionUsecase,
          validateRecipientPhoneUseCase: validateRecipientPhoneUseCase,
          contactPicker: contactPicker,
          invoiceSharer: invoiceSharer,
          terminalNavigator: terminalNavigator,
          merchantId: merchantId,
        );
      },
    };
  }

  /// Route dynamique des liens de paiement publics.
  ///
  /// Cette route crÃƒÂ©e son propre contrÃƒÂ´leur.
  /// L'ÃƒÂ©cran Escrow en devient donc propriÃƒÂ©taire.
  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    required EscrowPaymentController Function() createEscrowController,
  }) {
    final routeName = settings.name;

    if (routeName == null || routeName.isEmpty) {
      return null;
    }

    final token = getPaymentToken(Uri.parse(routeName));

    if (token == null) {
      return null;
    }

    final escrowController = createEscrowController();

    return MaterialPageRoute<void>(
      builder: (_) => EscrowPaymentScreen(
        paymentToken: token,
        controller: escrowController,
        ownsController: true,
      ),
      settings: settings,
    );
  }
}
