import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/core/config/supabase_config.dart';
import 'package:sebgo_pay/core/di/injection_container.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/merchant_terminal_controller.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';
import 'package:sebgo_pay/features/terminal/data/services/share_plus_invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/flutter_terminal_navigator.dart';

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

  /// Routes statiques protÃ©gÃ©es par l'accÃ¨s marchand
  /// et le verrouillage PIN.
  static Map<String, WidgetBuilder> getRoutes({
    required String? Function() getMerchantId,
    required ValueChanged<ThemeMode> onThemeChanged,
    required ThemeMode currentMode,
    required ProcessTerminalActionUsecase processActionUsecase,
    required ValidateRecipientPhoneUseCase validateRecipientPhoneUseCase,
    required ContactPicker contactPicker,
    required MerchantOnboardingController onboardingController,
    required MerchantAccessState? merchantAccessState,
    required bool isTerminalUnlocked,
    required VoidCallback onUnlocked,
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
                'AccÃ¨s marchand non autorisÃ©. '
                'Veuillez revenir Ã  lâ€™Ã©cran de connexion.',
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
            onSignedOut: onSignedOut,
          );
        }

        return MerchantTerminalController(
          onThemeChanged: onThemeChanged,
          currentMode: currentMode,
          processActionUsecase: processActionUsecase,
          validateRecipientPhoneUseCase: validateRecipientPhoneUseCase,
          contactPicker: contactPicker,
          invoiceSharer: const SharePlusInvoiceSharer(),
          terminalNavigator: const FlutterTerminalNavigator(),
          merchantId: merchantId,
        );
      },
    };
  }

  /// Route dynamique des liens de paiement publics.
  ///
  /// Cette route crÃ©e son propre contrÃ´leur.
  /// L'Ã©cran Escrow en devient donc propriÃ©taire.
  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    EscrowPaymentController Function()? createEscrowController,
  }) {
    final routeName = settings.name;

    if (routeName == null || routeName.isEmpty) {
      return null;
    }

    final token = getPaymentToken(Uri.parse(routeName));

    if (token == null) {
      return null;
    }

    final escrowController = createEscrowController?.call() ??
        InjectionContainer(
          SupabaseConfig.client,
        ).createEscrowPaymentController();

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
