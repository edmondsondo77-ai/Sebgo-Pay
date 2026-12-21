import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/app/app_router.dart';
import 'package:sebgo_pay/app/sebgo_app_dependencies.dart';
import 'package:sebgo_pay/core/notifications/presentation/controllers/notification_coordinator.dart';
import 'package:sebgo_pay/core/notifications/domain/services/staging_push_test_capability.dart';
import 'package:sebgo_pay/core/config/supabase_config.dart';
import 'package:sebgo_pay/app/di/injection_container.dart';
import 'package:sebgo_pay/core/theme/app_theme_manager.dart';
import 'package:sebgo_pay/core/theme/app_theme.dart';
import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';
import 'package:sebgo_pay/features/admin/presentation/controllers/admin_controller.dart';
import 'package:sebgo_pay/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_qr_payment_controller.dart';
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
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/presentation/navigation/terminal_navigator.dart';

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
  late final NotificationCoordinator _notificationCoordinator;

  late Future<MerchantAccessState> _merchantAccessFuture;
  late Future<CustomerAccessState> _customerAccessFuture;
  late Future<bool> _adminAccessFuture;

  late final AuthSessionController _authSessionController;
  late final CustomerController _customerController;
  late final CustomerQrPaymentController _customerQrPaymentController;
  late final AdminController _adminController;
  late final MerchantOnboardingController _merchantOnboardingController;

  late final ProcessTerminalActionUsecase _terminalActionUseCase;
  late final ValidateRecipientPhoneUseCase _validateRecipientPhoneUseCase;
  late final ContactPicker _contactPicker;
  late final InvoiceSharer _invoiceSharer;
  late final TerminalNavigator _terminalNavigator;
  late final CheckMerchantAccessUseCase _checkMerchantAccessUseCase;
  late final CheckCustomerAccessUseCase _checkCustomerAccessUseCase;
  late final CheckAdminAccessUseCase _checkAdminAccessUseCase;
  late final EscrowPaymentController _escrowPaymentController;

  MerchantAccessState? _merchantAccessState;
  bool _isTerminalUnlocked = false;
  bool _isAdminUnlocked = false;
  int _sessionGeneration = 0;

  int _beginSessionTransition() => ++_sessionGeneration;

  bool _isCurrentSessionGeneration(int generation) =>
      mounted && generation == _sessionGeneration;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();

    _themeMode = widget.initialThemeMode;

    _dependencies =
        widget.dependencies ?? InjectionContainer(SupabaseConfig.client);

    _notificationCoordinator = _dependencies.createNotificationCoordinator();
    _notificationCoordinator.start();

    _authSessionController = _dependencies.createAuthSessionController();
    _customerController = _dependencies.createCustomerController();
    _customerQrPaymentController =
        _dependencies.createCustomerQrPaymentController();
    _adminController = _dependencies.createAdminController();
    _merchantOnboardingController =
        _dependencies.createMerchantOnboardingController();

    _checkMerchantAccessUseCase = _dependencies.createMerchantAccessUseCase();
    _checkCustomerAccessUseCase = _dependencies.createCustomerAccessUseCase();
    _checkAdminAccessUseCase = _dependencies.createAdminAccessUseCase();

    _terminalActionUseCase = _dependencies.createTerminalActionUseCase();
    _validateRecipientPhoneUseCase =
        _dependencies.createValidateRecipientPhoneUseCase();
    _contactPicker = _dependencies.createContactPicker();
    _invoiceSharer = _dependencies.createInvoiceSharer();
    _terminalNavigator = _dependencies.createTerminalNavigator();
    _escrowPaymentController = _dependencies.createEscrowPaymentController();

    _merchantAccessFuture = _checkValidMerchantSession(_sessionGeneration);
    _customerAccessFuture = _checkCustomerAccessSafely();
    _adminAccessFuture = _checkAdminAccessSafely();
  }

  @override
  void dispose() {
    _notificationCoordinator.dispose();
    _adminController.dispose();
    _customerQrPaymentController.dispose();
    _escrowPaymentController.dispose();
    super.dispose();
  }

  Future<void> toggleTheme(ThemeMode mode) async {
    await AppThemeManager.saveThemeMode(mode);
    if (!mounted) return;

    setState(() => _themeMode = mode);
  }

  Future<bool> _checkAdminAccessSafely() async {
    try {
      // Une verification administrateur exige une session authentifiee.
      // Sans session, aucune RPC admin ne doit etre executee.
      if (!await _authSessionController.hasActiveSession()) {
        return false;
      }

      return await _checkAdminAccessUseCase();
    } catch (_) {
      // Une erreur ne donne jamais de droits administrateur.
      // Les parcours client et marchand restent independants.
      return false;
    }
  }

  Future<CustomerAccessState> _checkCustomerAccessSafely() async {
    try {
      return await _checkCustomerAccessUseCase();
    } catch (_) {
      return CustomerAccessState.error;
    }
  }

  Future<MerchantAccessState> _checkValidMerchantSession(
    int generation,
  ) async {
    MerchantAccessState result;

    try {
      result = await _checkMerchantAccessUseCase();
    } catch (_) {
      result = MerchantAccessState.error;
    }

    if (_isCurrentSessionGeneration(generation)) {
      setState(() {
        _merchantAccessState = result;

        if (result != MerchantAccessState.authenticated) {
          _isTerminalUnlocked = false;
        }
      });
    }

    return result;
  }

  /// Relance les deux contrÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â´les d'accÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s aprÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s toute modification de session.
  Future<void> _refreshAccess() async {
    if (!mounted) return;

    final generation = _beginSessionTransition();
    final merchantFuture = _checkValidMerchantSession(generation);
    final customerFuture = _checkCustomerAccessSafely();
    final adminFuture = _checkAdminAccessSafely();

    setState(() {
      _isTerminalUnlocked = false;
      _isAdminUnlocked = false;
      _merchantAccessState = null;
      _merchantAccessFuture = merchantFuture;
      _customerAccessFuture = customerFuture;
      _adminAccessFuture = adminFuture;
    });

    await Future.wait<Object>([
      merchantFuture,
      customerFuture,
      adminFuture,
    ]);
  }

  Future<void> _handleAccessRefreshRequested() => _refreshAccess();

  Future<void> _handleMerchantStatusRefreshed() async {
    if (!mounted) return;

    final generation = _sessionGeneration;

    String? role;

    try {
      role = await _merchantOnboardingController.getCurrentUserRole();
    } catch (_) {
      return;
    }

    if (!_isCurrentSessionGeneration(generation)) return;

    if (role?.trim().toLowerCase() != 'merchant') return;

    await _refreshAccess();
  }

  void _handleTerminalUnlocked(int generation) {
    if (!_isCurrentSessionGeneration(generation)) return;
    setState(() => _isTerminalUnlocked = true);
  }

  void _handleSignedOut() {
    if (!mounted) return;

    final generation = _beginSessionTransition();

    setState(() {
      _isTerminalUnlocked = false;
      _isAdminUnlocked = false;
      _merchantAccessState = null;
      _merchantAccessFuture = _checkValidMerchantSession(generation);
      _customerAccessFuture = _checkCustomerAccessSafely();
      _adminAccessFuture = _checkAdminAccessSafely();
    });
  }

  Future<void> _signOutAndRefresh() async {
    if (!mounted) return;

    final generation = _beginSessionTransition();

    // Ne verrouiller l'espace administrateur qu'après une déconnexion réussie.
    await _authSessionController.signOut();

    if (!_isCurrentSessionGeneration(generation)) return;

    setState(() {
      _isTerminalUnlocked = false;
      _isAdminUnlocked = false;
      _merchantAccessState = null;
    });

    await _refreshAccess();
  }

  /// Ouvre le parcours rÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©servÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â© aux comptes marchands existants.
  Future<void> _completeMerchantLogin(BuildContext routeContext) async {
    if (!mounted || !routeContext.mounted) return;

    final generation = _beginSessionTransition();
    final merchantFuture = _checkValidMerchantSession(generation);
    final customerFuture = _checkCustomerAccessSafely();
    final adminFuture = _checkAdminAccessSafely();

    setState(() {
      _isTerminalUnlocked = false;
      _isAdminUnlocked = false;
      _merchantAccessState = null;
      _merchantAccessFuture = merchantFuture;
      _customerAccessFuture = customerFuture;
      _adminAccessFuture = adminFuture;
    });

    final results = await Future.wait<Object>([
      merchantFuture,
      customerFuture,
      adminFuture,
    ]);

    if (!_isCurrentSessionGeneration(generation) || !routeContext.mounted) {
      return;
    }

    final merchantAccess = results[0] as MerchantAccessState;
    final customerAccess = results[1] as CustomerAccessState;
    final adminAccess = results[2] as bool;

    final hasAuthorizedMerchantAccess =
        customerAccess == CustomerAccessState.merchantAuthenticated &&
            merchantAccess == MerchantAccessState.authenticated;

    // Le PIN a déjà été vérifié par MerchantOnboardingScreen.
    if (adminAccess) {
      setState(() {
        _isAdminUnlocked = true;
        _isTerminalUnlocked = false;
      });

      await WidgetsBinding.instance.endOfFrame;

      if (!_isCurrentSessionGeneration(generation) || !routeContext.mounted) {
        return;
      }

      Navigator.of(routeContext).pop();
      return;
    }

    final merchantId = _dependencies.getCurrentMerchantId()?.trim();

    final canOpenTerminal = hasAuthorizedMerchantAccess &&
        merchantId != null &&
        merchantId.isNotEmpty;

    if (!canOpenTerminal) {
      Navigator.of(routeContext).pop();
      return;
    }

    setState(() => _isTerminalUnlocked = true);

    await WidgetsBinding.instance.endOfFrame;

    if (!_isCurrentSessionGeneration(generation) || !routeContext.mounted) {
      return;
    }

    Navigator.of(routeContext).pushReplacementNamed('/terminal');
  }

  void _openMerchantLogin() {
    _navigatorKey.currentState?.push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => MerchantOnboardingScreen(
          authSessionController: _authSessionController,
          merchantController: _merchantOnboardingController,
          onAccessRefreshRequested: () async {
            await _completeMerchantLogin(routeContext);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeGeneration = _sessionGeneration;
    final tokenFromUrl = AppRouter.getPaymentToken(Uri.base);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'SebGo Pay',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      routes: AppRouter.getRoutes(
        getMerchantId: () => _dependencies.getCurrentMerchantId(),
        onThemeChanged: toggleTheme,
        currentMode: _themeMode,
        processActionUsecase: _terminalActionUseCase,
        validateRecipientPhoneUseCase: _validateRecipientPhoneUseCase,
        contactPicker: _contactPicker,
        invoiceSharer: _invoiceSharer,
        terminalNavigator: _terminalNavigator,
        onboardingController: _merchantOnboardingController,
        merchantAccessState: _merchantAccessState,
        isTerminalUnlocked: _isTerminalUnlocked,
        onUnlocked: () => _handleTerminalUnlocked(routeGeneration),
        isSessionValid: () => _isCurrentSessionGeneration(routeGeneration),
        onSignedOut: _handleSignedOut,
      ),
      onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
        settings,
        createEscrowController: _dependencies.createEscrowPaymentController,
      ),
      home: tokenFromUrl != null && tokenFromUrl.isNotEmpty
          ? EscrowPaymentScreen(
              paymentToken: tokenFromUrl,
              controller: _escrowPaymentController,
              ownsController: false,
            )
          : _buildAdminAccessHome(),
    );
  }

  /// Le rÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â´le client est vÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©rifiÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â© en premier : un client ne passe jamais
  /// par le PIN marchand lors de sa connexion normale.
  /// VÃƒÆ’Ã‚Â©rifie les droits administrateur avant les parcours client et marchand.
  ///
  /// Une erreur de vÃƒÆ’Ã‚Â©rification ne donne jamais accÃƒÆ’Ã‚Â¨s au tableau de bord.
  Widget _buildAdminAccessHome() {
    return FutureBuilder<bool>(
      future: _adminAccessFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildAccessHome();
        }

        if (snapshot.data == true) {
          final adminPinGeneration = _sessionGeneration;

          if (!_isAdminUnlocked) {
            return PinLockScreen(
              onThemeChanged: toggleTheme,
              currentMode: _themeMode,
              controller: _merchantOnboardingController,
              navigateToTerminal: false,
              onBeforeUnlock: () async {
                if (!_isCurrentSessionGeneration(adminPinGeneration)) {
                  return false;
                }

                final adminStillAuthorized = await _checkAdminAccessSafely();

                if (!_isCurrentSessionGeneration(adminPinGeneration)) {
                  return false;
                }

                if (!adminStillAuthorized) {
                  setState(() {
                    _isAdminUnlocked = false;
                    _adminAccessFuture = Future<bool>.value(false);
                  });
                }

                return adminStillAuthorized;
              },
              onUnlocked: () {
                if (!_isCurrentSessionGeneration(adminPinGeneration)) return;

                setState(() => _isAdminUnlocked = true);
              },
              isSessionValid: () =>
                  _isCurrentSessionGeneration(adminPinGeneration),
              onSignedOut: _handleSignedOut,
            );
          }

          final stagingPushCapability =
              _dependencies is StagingPushTestCapability
                  ? _dependencies as StagingPushTestCapability
                  : null;

          return AdminDashboardScreen(
            controller: _adminController,
            onSignOut: _signOutAndRefresh,
            onActivateStagingPushInstallation:
                stagingPushCapability?.isStagingPushTestAvailable == true
                    ? stagingPushCapability!.activateStagingPushInstallation
                    : null,
            onSendStagingPushTest:
                stagingPushCapability?.isStagingPushTestAvailable == true
                    ? stagingPushCapability!.sendStagingPushTest
                    : null,
          );
        }

        return _buildAccessHome();
      },
    );
  }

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
            return _buildCustomerHome();

          case CustomerAccessState.merchantAuthenticated:
            return _buildAuthenticatedHome();
        }
      },
    );
  }

  Widget _buildAuthenticatedHome() {
    final pinGeneration = _sessionGeneration;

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
              onUnlocked: () => _handleTerminalUnlocked(pinGeneration),
              isSessionValid: () => _isCurrentSessionGeneration(pinGeneration),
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
      onLoadMerchantOnboardingRequest:
          _merchantOnboardingController.getMyMerchantOnboardingRequest,
      onMerchantStatusRefreshed: _handleMerchantStatusRefreshed,
      terminalNavigator: _terminalNavigator,
      qrPaymentController: _customerQrPaymentController,
      escrowPaymentController: _escrowPaymentController,
    );
  }
}
