import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/app/app_router.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';
import 'package:sebgo_pay/core/config/supabase_config.dart';
import 'package:sebgo_pay/core/di/injection_container.dart';
import 'package:sebgo_pay/core/theme/app_theme_manager.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/access_denied_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/access_error_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/customer_auth_screen.dart';
import 'package:sebgo_pay/features/customer/presentation/screens/customer_home_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/merchant_onboarding_screen.dart';
import 'package:sebgo_pay/features/auth/presentation/screens/pin_lock_screen.dart';
import 'package:sebgo_pay/features/escrow/presentation/controllers/escrow_payment_controller.dart';
import 'package:sebgo_pay/features/escrow/presentation/screens/escrow_payment_screen.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/validate_recipient_phone_usecase.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

class SebGoApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  final SebGoAppDependencies? dependencies;

  const SebGoApp({
    super.key,
    required this.initialThemeMode,
    this.dependencies,
  });

  @override
  State<SebGoApp> createState() => _SebGoAppState();
}

class _SebGoAppState extends State<SebGoApp> {
  late ThemeMode _themeMode;
  late final SebGoAppDependencies _dependencies;

  late Future<MerchantAccessState> _merchantAccessFuture;
  late Future<CustomerAccessState> _customerAccessFuture;

  late final AuthSessionController _authSessionController;
  late final CustomerController _customerController;
  late final MerchantOnboardingController _merchantOnboardingController;

  late final ProcessTerminalActionUsecase _terminalActionUseCase;
  late final ValidateRecipientPhoneUseCase _validateRecipientPhoneUseCase;
  late final ContactPicker _contactPicker;
  late final CheckMerchantAccessUseCase _checkMerchantAccessUseCase;
  late final CheckCustomerAccessUseCase _checkCustomerAccessUseCase;
  late final EscrowPaymentController _escrowPaymentController;

  MerchantAccessState? _merchantAccessState;
  bool _isTerminalUnlocked = false;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();

    _themeMode = widget.initialThemeMode;

    _dependencies =
        widget.dependencies ?? InjectionContainer(SupabaseConfig.client);

    _authSessionController = _dependencies.createAuthSessionController();
    _customerController = _dependencies.createCustomerController();
    _merchantOnboardingController =
        _dependencies.createMerchantOnboardingController();

    _checkMerchantAccessUseCase = _dependencies.createMerchantAccessUseCase();
    _checkCustomerAccessUseCase = _dependencies.createCustomerAccessUseCase();

    _terminalActionUseCase = _dependencies.createTerminalActionUseCase();
    _validateRecipientPhoneUseCase =
        _dependencies.createValidateRecipientPhoneUseCase();
    _contactPicker = _dependencies.createContactPicker();
    _escrowPaymentController = _dependencies.createEscrowPaymentController();

    _merchantAccessFuture = _checkValidMerchantSession();
    _customerAccessFuture = _checkCustomerAccessUseCase();
  }

  @override
  void dispose() {
    _escrowPaymentController.dispose();
    super.dispose();
  }

  Future<void> toggleTheme(ThemeMode mode) async {
    await AppThemeManager.saveThemeMode(mode);
    if (!mounted) return;

    setState(() => _themeMode = mode);
  }

  Future<MerchantAccessState> _checkValidMerchantSession() async {
    try {
      final result = await _checkMerchantAccessUseCase();
      _merchantAccessState = result;

      if (result != MerchantAccessState.authenticated) {
        _isTerminalUnlocked = false;
      }

      return result;
    } catch (_) {
      _merchantAccessState = MerchantAccessState.error;
      _isTerminalUnlocked = false;
      return MerchantAccessState.error;
    }
  }

  /// Relance les deux contrôles d'accès après toute modification de session.
  Future<void> _refreshAccess() async {
    if (!mounted) return;

    final merchantFuture = _checkValidMerchantSession();
    final customerFuture = _checkCustomerAccessUseCase();

    setState(() {
      _isTerminalUnlocked = false;
      _merchantAccessState = null;
      _merchantAccessFuture = merchantFuture;
      _customerAccessFuture = customerFuture;
    });

    await Future.wait<Object>([merchantFuture, customerFuture]);
  }

  Future<void> _handleAccessRefreshRequested() => _refreshAccess();

  void _handleTerminalUnlocked() {
    if (!mounted) return;
    setState(() => _isTerminalUnlocked = true);
  }

  void _handleSignedOut() {
    if (!mounted) return;

    setState(() {
      _isTerminalUnlocked = false;
      _merchantAccessState = null;
      _merchantAccessFuture = _checkValidMerchantSession();
      _customerAccessFuture = _checkCustomerAccessUseCase();
    });
  }

  Future<void> _signOutAndRefresh() async {
    await _authSessionController.signOut();
    if (!mounted) return;
    await _refreshAccess();
  }

  /// Ouvre le parcours réservé aux comptes marchands existants.
  void _openMerchantLogin() {
    _navigatorKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => MerchantOnboardingScreen(
          authSessionController: _authSessionController,
          merchantController: _merchantOnboardingController,
          onAccessRefreshRequested: () async {
            await _refreshAccess();

            if (routeContext.mounted) {
              Navigator.of(routeContext).pop();
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokenFromUrl = AppRouter.getPaymentToken(Uri.base);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'SebGo Pay',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0061FF),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0061FF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      routes: AppRouter.getRoutes(
        getMerchantId: () => _dependencies.getCurrentMerchantId(),
        onThemeChanged: toggleTheme,
        currentMode: _themeMode,
        processActionUsecase: _terminalActionUseCase,
        validateRecipientPhoneUseCase: _validateRecipientPhoneUseCase,
        contactPicker: _contactPicker,
        onboardingController: _merchantOnboardingController,
        merchantAccessState: _merchantAccessState,
        isTerminalUnlocked: _isTerminalUnlocked,
        onUnlocked: _handleTerminalUnlocked,
        onSignedOut: _handleSignedOut,
      ),
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: tokenFromUrl != null && tokenFromUrl.isNotEmpty
          ? EscrowPaymentScreen(
              paymentToken: tokenFromUrl,
              controller: _escrowPaymentController,
              ownsController: false,
            )
          : _buildAccessHome(),
    );
  }

  /// Le rôle client est vérifié en premier : un client ne passe jamais
  /// par le PIN marchand lors de sa connexion normale.
  Widget _buildAccessHome() {
    return FutureBuilder<CustomerAccessState>(
      future: _customerAccessFuture,
      builder: (context, customerSnapshot) {
        if (customerSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (customerSnapshot.hasError || !customerSnapshot.hasData) {
          return AccessErrorScreen(onRetry: _refreshAccess);
        }

        switch (customerSnapshot.data!) {
          case CustomerAccessState.unauthenticated:
          case CustomerAccessState.profileMissing:
            return CustomerAuthScreen(
              authSessionController: _authSessionController,
              customerController: _customerController,
              onAccessRefreshRequested: _handleAccessRefreshRequested,
              onMerchantLoginRequested: _openMerchantLogin,
            );

          case CustomerAccessState.pinSetupRequired:
            return CustomerAuthScreen(
              authSessionController: _authSessionController,
              customerController: _customerController,
              onAccessRefreshRequested: _handleAccessRefreshRequested,
              onMerchantLoginRequested: _openMerchantLogin,
              initialCustomerPinSetup: true,
            );

          case CustomerAccessState.inactive:
          case CustomerAccessState.unauthorizedRole:
            return AccessDeniedScreen(onSignOut: _signOutAndRefresh);

          case CustomerAccessState.error:
            return AccessErrorScreen(onRetry: _refreshAccess);

          case CustomerAccessState.authenticated:
            return _buildAuthenticatedHome();
        }
      },
    );
  }

  Widget _buildAuthenticatedHome() {
    return FutureBuilder<MerchantAccessState>(
      future: _merchantAccessFuture,
      builder: (context, merchantSnapshot) {
        if (merchantSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (merchantSnapshot.hasError || !merchantSnapshot.hasData) {
          return AccessErrorScreen(onRetry: _refreshAccess);
        }

        switch (merchantSnapshot.data!) {
          case MerchantAccessState.authenticated:
            return PinLockScreen(
              onThemeChanged: toggleTheme,
              currentMode: _themeMode,
              controller: _merchantOnboardingController,
              onUnlocked: _handleTerminalUnlocked,
              onSignedOut: _handleSignedOut,
            );

          case MerchantAccessState.unauthorizedRole:
          case MerchantAccessState.onboardingIncomplete:
            return _buildCustomerHome();

          case MerchantAccessState.inactive:
            return AccessDeniedScreen(onSignOut: _signOutAndRefresh);

          case MerchantAccessState.unauthenticated:
          case MerchantAccessState.profileMissing:
          case MerchantAccessState.error:
            return AccessErrorScreen(onRetry: _refreshAccess);
        }
      },
    );
  }

  Widget _buildCustomerHome() {
    return CustomerHomeScreen(
      onSubmitMerchantApplication: ({
        required String businessName,
        required String businessType,
        String? registrationNumber,
        String? businessDescription,
      }) {
        return _merchantOnboardingController.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        );
      },
      onSignOut: _signOutAndRefresh,
    );
  }
}
