import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/country_picker.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/otp_input.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/phone_input.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/pin_input.dart';

/// Ã‰cran dÃ©diÃ© Ã  l'inscription et Ã  la connexion des clients SebGo Pay.
///
/// Le parcours marchand reste dans MerchantOnboardingScreen.
class CustomerAuthScreen extends StatefulWidget {
  final AuthSessionController authSessionController;
  final CustomerController customerController;
  final Future<void> Function()? onAccessRefreshRequested;
  final VoidCallback? onMerchantLoginRequested;
  final bool initialCustomerPinSetup;

  const CustomerAuthScreen({
    super.key,
    required this.authSessionController,
    required this.customerController,
    this.onAccessRefreshRequested,
    this.onMerchantLoginRequested,
    this.initialCustomerPinSetup = false,
  });

  @override
  State<CustomerAuthScreen> createState() => _CustomerAuthScreenState();
}

class _CustomerAuthScreenState extends State<CustomerAuthScreen> {
  static const Map<String, Map<String, dynamic>> _supportedCountries = {
    'BF': {
      'name': 'Burkina Faso',
      'dial': '+226',
      'flag': 'ðŸ‡§ðŸ‡«',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8,
    },
    'CI': {
      'name': "Côte d'Ivoire",
      'dial': '+225',
      'flag': 'ðŸ‡¨ðŸ‡®',
      'currency': 'XOF',
      'minLength': 10,
      'maxLength': 10,
    },
    'SN': {
      'name': 'Sénégal',
      'dial': '+221',
      'flag': 'ðŸ‡¸ðŸ‡³',
      'currency': 'XOF',
      'minLength': 9,
      'maxLength': 9,
    },
    'ML': {
      'name': 'Mali',
      'dial': '+223',
      'flag': 'ðŸ‡²ðŸ‡±',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8,
    },
    'BJ': {
      'name': 'Bénin',
      'dial': '+229',
      'flag': 'ðŸ‡§ðŸ‡¯',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8,
    },
    'TG': {
      'name': 'Togo',
      'dial': '+228',
      'flag': 'ðŸ‡¹ðŸ‡¬',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8,
    },
    'NE': {
      'name': 'Niger',
      'dial': '+227',
      'flag': 'ðŸ‡³ðŸ‡ª',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8,
    },
    'GW': {
      'name': 'Guinée-Bissau',
      'dial': '+245',
      'flag': 'ðŸ‡¬ðŸ‡¼',
      'currency': 'XOF',
      'minLength': 7,
      'maxLength': 7,
    },
    'GH': {
      'name': 'Ghana',
      'dial': '+233',
      'flag': 'ðŸ‡¬ðŸ‡­',
      'currency': 'GHS',
      'minLength': 9,
      'maxLength': 9,
    },
    'NG': {
      'name': 'Nigeria',
      'dial': '+234',
      'flag': 'ðŸ‡³ðŸ‡¬',
      'currency': 'NGN',
      'minLength': 10,
      'maxLength': 10,
    },
    'GN': {
      'name': 'Guinée',
      'dial': '+224',
      'flag': 'ðŸ‡¬ðŸ‡³',
      'currency': 'GNF',
      'minLength': 9,
      'maxLength': 9,
    },
    'GM': {
      'name': 'Gambie',
      'dial': '+220',
      'flag': 'ðŸ‡¬ðŸ‡²',
      'currency': 'GMD',
      'minLength': 7,
      'maxLength': 7,
    },
    'LR': {
      'name': 'Libéria',
      'dial': '+231',
      'flag': 'ðŸ‡±ðŸ‡·',
      'currency': 'LRD',
      'minLength': 7,
      'maxLength': 8,
    },
    'SL': {
      'name': 'Sierra Leone',
      'dial': '+232',
      'flag': 'ðŸ‡¸ðŸ‡±',
      'currency': 'SLL',
      'minLength': 8,
      'maxLength': 8,
    },
    'CV': {
      'name': 'Cap-Vert',
      'dial': '+238',
      'flag': 'ðŸ‡¨ðŸ‡»',
      'currency': 'CVE',
      'minLength': 7,
      'maxLength': 7,
    },
  };

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _pinController = TextEditingController();

  int _currentStep = 0;
  bool _isSignUpMode = true;
  bool _isLoading = false;
  bool _isExistingCustomerWithoutPin = false;
  CustomerProfile? _existingCustomerProfile;

  String _selectedCountryCode = 'BF';

  @override
  void initState() {
    super.initState();

    if (widget.initialCustomerPinSetup) {
      // Le client doit confirmer son numéro par OTP avant de configurer son PIN.
      _isSignUpMode = false;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _lastNameController.dispose();
    _firstNameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _selectedCountry =>
      _supportedCountries[_selectedCountryCode]!;

  String _buildFullPhoneNumber() {
    return '${_selectedCountry['dial']}${_phoneController.text.trim()}';
  }

  bool _isPhoneNumberValid() {
    final phone = _phoneController.text.trim();
    final minLength = _selectedCountry['minLength'] as int;
    final maxLength = _selectedCountry['maxLength'] as int;

    return RegExp(r'^\d+$').hasMatch(phone) &&
        phone.length >= minLength &&
        phone.length <= maxLength &&
        RegExp(r'[1-9]').hasMatch(phone);
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? Colors.red.shade700 : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openCountryPicker() {
    CountryPicker.show(
      context,
      countries: _supportedCountries,
      onSelected: (countryCode) {
        if (!mounted) return;

        setState(() {
          _selectedCountryCode = countryCode;
          _phoneController.clear();
          _otpController.clear();
        });
      },
    );
  }

  void _goToPreviousStep() {
    if (_isLoading) return;

    setState(() {
      switch (_currentStep) {
        case 1:
          _currentStep = 0;
          _otpController.clear();
          break;
        case 2:
          _currentStep = 1;
          break;
        case 3:
          _currentStep = _isExistingCustomerWithoutPin ? 1 : 2;
          _pinController.clear();
          break;
        default:
          break;
      }
    });
  }

  Future<void> _submitPhone() async {
    if (!_isPhoneNumberValid()) {
      final minLength = _selectedCountry['minLength'];
      final maxLength = _selectedCountry['maxLength'];
      _showMessage(
        'Numéro invalide pour ${_selectedCountry['name']}. '
        'Saisissez entre $minLength et $maxLength chiffres.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await widget.authSessionController.sendOtp(
        phone: _buildFullPhoneNumber(),
        shouldCreateUser: _isSignUpMode,
      );

      if (!mounted) return;

      setState(() {
        _otpController.clear();
        _currentStep = 1;
      });
    } catch (_) {
      _showMessage(
        "Impossible d'envoyer le code SMS. Vérifiez le numéro et réessayez.",
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      _showMessage('Veuillez saisir le code SMS à 6 chiffres.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final isVerified = await widget.authSessionController.verifyOtp(
        phone: _buildFullPhoneNumber(),
        token: otp,
      );

      if (!mounted) return;

      if (!isVerified) {
        _showMessage('Code OTP incorrect ou expiré.');
        return;
      }

      final hasSession = await widget.authSessionController.hasActiveSession();

      if (!mounted) return;

      if (!hasSession) {
        _showMessage('La session est invalide. Recommencez la vérification.');
        return;
      }

      final role = await widget.authSessionController.getCurrentUserRole();

      if (!mounted) return;

      if (role?.trim().toLowerCase() != 'customer') {
        _showMessage(
          role?.trim().toLowerCase() == 'merchant'
              ? 'Ce numéro est associé à un compte marchand. '
                  'Utilisez le parcours marchand.'
              : 'Profil client introuvable ou rôle non reconnu.',
        );
        return;
      }

      final hasPin =
          await widget.authSessionController.hasAccountPinConfigured();

      if (!mounted) return;

      if (hasPin) {
        await widget.onAccessRefreshRequested?.call();
        return;
      }

      final profile =
          await widget.customerController.getCurrentCustomerProfile();

      if (!mounted) return;

      setState(() {
        _existingCustomerProfile = profile;
        _isExistingCustomerWithoutPin = profile != null;
        _pinController.clear();

        if (profile == null) {
          _lastNameController.clear();
          _firstNameController.clear();
          _currentStep = 2;
        } else {
          _currentStep = 3;
        }
      });
    } catch (_) {
      _showMessage(
        'La vérification a échoué. Vérifiez le code SMS ou réessayez.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeCustomerRegistration() async {
    final pin = _pinController.text.trim();

    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      _showMessage('Le PIN doit contenir exactement 4 chiffres.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final hasSession = await widget.authSessionController.hasActiveSession();

      if (!mounted) return;

      if (!hasSession) {
        _showMessage('Votre session a expiré. Recommencez par le code SMS.');
        setState(() {
          _currentStep = 0;
          _otpController.clear();
          _pinController.clear();
        });
        return;
      }

      late final String fullName;
      late final String countryCode;
      late final String currency;

      if (_isExistingCustomerWithoutPin) {
        final profile = _existingCustomerProfile;

        if (profile == null) {
          _showMessage(
            'Votre profil client est indisponible. Recommencez la vérification.',
          );
          return;
        }

        // Les informations du profil existant ne sont jamais écrasées.
        fullName = profile.fullName;
        countryCode = profile.countryCode;
        currency = profile.currency;
      } else {
        final lastName = _lastNameController.text.trim().toUpperCase();
        final firstName = _firstNameController.text.trim();

        if (lastName.isEmpty || firstName.isEmpty) {
          _showMessage('Le nom et le prénom sont obligatoires.');
          setState(() => _currentStep = 2);
          return;
        }

        fullName = '$lastName $firstName';
        countryCode = _selectedCountryCode;
        currency = _selectedCountry['currency'] as String;
      }

      await widget.customerController.completeCustomerRegistration(
        fullName: fullName,
        countryCode: countryCode,
        currency: currency,
        pin: pin,
      );

      if (!mounted) return;

      _showMessage(
        _isExistingCustomerWithoutPin
            ? 'Votre PIN client a été configuré avec succès.'
            : 'Votre compte SebGo Pay a été créé. Bienvenue !',
        isError: false,
      );

      await widget.onAccessRefreshRequested?.call();
    } catch (_) {
      _showMessage(
        'Impossible de finaliser votre compte. Vérifiez votre connexion.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration get _inputDecoration => InputDecoration(
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF1677FF),
            width: 2,
          ),
        ),
      );

  Widget _primaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1677FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: _isLoading ? null : onPressed,
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildPhoneStep() {
    final country = _selectedCountry;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isSignUpMode ? 'Créer un compte client' : 'Connexion client',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Entrez votre numéro de téléphone pour accéder à SebGo Pay.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 28),
        PhoneInput(
          controller: _phoneController,
          countryFlag: country['flag'] as String,
          dialCode: country['dial'] as String,
          maxLength: country['maxLength'] as int,
          onCountryTap: _openCountryPicker,
          onChanged: (_) {},
        ),
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Envoyer le code SMS',
          onPressed: _submitPhone,
        ),
        const SizedBox(height: 20),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Text(
                _isSignUpMode
                    ? 'Déjà inscrit ?'
                    : 'Vous n’avez pas encore de compte ?',
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _isSignUpMode = !_isSignUpMode;
                          _otpController.clear();
                          _pinController.clear();
                          _lastNameController.clear();
                          _firstNameController.clear();
                          _existingCustomerProfile = null;
                          _isExistingCustomerWithoutPin = false;
                        });
                      },
                child: Text(
                  _isSignUpMode ? 'Se connecter' : 'Créer un compte',
                  style: const TextStyle(
                    inherit: false,
                    color: Color(0xFF1677FF),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: _isLoading ? null : widget.onMerchantLoginRequested,
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Vous êtes marchand ? Accès marchand'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF1677FF),
              textStyle: const TextStyle(
                inherit: false,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vérification SMS',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Entrez le code à 6 chiffres envoyé au '
          '${_selectedCountry['dial']} ${_phoneController.text}.',
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 28),
        OtpInput(
          controller: _otpController,
          decoration: _inputDecoration,
        ),
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Valider le code OTP',
          onPressed: _verifyOtp,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _isLoading ? null : _submitPhone,
            child: const Text('Renvoyer le code SMS'),
          ),
        ),
      ],
    );
  }

  Widget _buildIdentityStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Votre identité',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Renseignez votre nom et votre prénom pour créer votre compte client.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _lastNameController,
          textCapitalization: TextCapitalization.characters,
          decoration: _inputDecoration.copyWith(labelText: 'Nom'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _firstNameController,
          textCapitalization: TextCapitalization.words,
          decoration: _inputDecoration.copyWith(labelText: 'Prénom(s)'),
        ),
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Continuer',
          onPressed: () {
            if (_lastNameController.text.trim().isEmpty ||
                _firstNameController.text.trim().isEmpty) {
              _showMessage('Le nom et le prénom sont obligatoires.');
              return;
            }

            setState(() {
              _pinController.clear();
              _currentStep = 3;
            });
          },
        ),
      ],
    );
  }

  Widget _buildPinStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isExistingCustomerWithoutPin
              ? 'Configurer mon PIN client'
              : 'Créer mon PIN SebGo Pay',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _isExistingCustomerWithoutPin
              ? 'Votre profil existe déjà. Choisissez uniquement votre PIN à 4 chiffres.'
              : 'Choisissez un PIN personnel à 4 chiffres pour sécuriser votre compte.',
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 28),
        PinInput(
          controller: _pinController,
          decoration: _inputDecoration,
        ),
        const SizedBox(height: 28),
        _primaryButton(
          label: _isExistingCustomerWithoutPin
              ? 'Configurer mon PIN'
              : 'Créer mon compte',
          onPressed: _completeCustomerRegistration,
        ),
      ],
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildPhoneStep();
      case 1:
        return _buildOtpStep();
      case 2:
        return _buildIdentityStep();
      case 3:
        return _buildPinStep();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.black87,
                ),
                tooltip: 'Ã‰tape prÃ©cÃ©dente',
                onPressed: _isLoading ? null : _goToPreviousStep,
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF1677FF).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Color(0xFF1677FF),
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'SebGo Pay',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _buildStepContent(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
