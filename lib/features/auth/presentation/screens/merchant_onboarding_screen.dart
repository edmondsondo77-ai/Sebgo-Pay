import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/country_picker.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/otp_input.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/phone_input.dart';
import 'package:sebgo_pay/features/auth/presentation/widgets/pin_input.dart';

/// Écran exclusivement réservé à l'authentification des comptes marchands.
///
/// Un compte client ne peut ni accéder à cet écran comme marchand,
/// ni y créer ou modifier son rôle. L'onboarding commercial d'un client
/// reste réalisé depuis son espace client.
class MerchantOnboardingScreen extends StatefulWidget {
  final AuthSessionController authSessionController;
  final MerchantOnboardingController merchantController;
  final Future<void> Function()? onAccessRefreshRequested;

  const MerchantOnboardingScreen({
    super.key,
    required this.authSessionController,
    required this.merchantController,
    this.onAccessRefreshRequested,
  });

  @override
  State<MerchantOnboardingScreen> createState() =>
      _MerchantOnboardingScreenState();
}

class _MerchantOnboardingScreenState extends State<MerchantOnboardingScreen> {
  static const Map<String, Map<String, dynamic>> _supportedCountries = {
    'BF': {
      'name': 'Burkina Faso',
      'dial': '+226',
      'flag': '🇧🇫',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8
    },
    'CI': {
      'name': "Côte d'Ivoire",
      'dial': '+225',
      'flag': '🇨🇮',
      'currency': 'XOF',
      'minLength': 10,
      'maxLength': 10
    },
    'SN': {
      'name': 'Sénégal',
      'dial': '+221',
      'flag': '🇸🇳',
      'currency': 'XOF',
      'minLength': 9,
      'maxLength': 9
    },
    'ML': {
      'name': 'Mali',
      'dial': '+223',
      'flag': '🇲🇱',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8
    },
    'BJ': {
      'name': 'Bénin',
      'dial': '+229',
      'flag': '🇧🇯',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8
    },
    'TG': {
      'name': 'Togo',
      'dial': '+228',
      'flag': '🇹🇬',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8
    },
    'NE': {
      'name': 'Niger',
      'dial': '+227',
      'flag': '🇳🇪',
      'currency': 'XOF',
      'minLength': 8,
      'maxLength': 8
    },
    'GW': {
      'name': 'Guinée-Bissau',
      'dial': '+245',
      'flag': '🇬🇼',
      'currency': 'XOF',
      'minLength': 7,
      'maxLength': 7
    },
    'GH': {
      'name': 'Ghana',
      'dial': '+233',
      'flag': '🇬🇭',
      'currency': 'GHS',
      'minLength': 9,
      'maxLength': 9
    },
    'NG': {
      'name': 'Nigeria',
      'dial': '+234',
      'flag': '🇳🇬',
      'currency': 'NGN',
      'minLength': 10,
      'maxLength': 10
    },
    'GN': {
      'name': 'Guinée',
      'dial': '+224',
      'flag': '🇬🇳',
      'currency': 'GNF',
      'minLength': 9,
      'maxLength': 9
    },
    'GM': {
      'name': 'Gambie',
      'dial': '+220',
      'flag': '🇬🇲',
      'currency': 'GMD',
      'minLength': 7,
      'maxLength': 7
    },
    'LR': {
      'name': 'Libéria',
      'dial': '+231',
      'flag': '🇱🇷',
      'currency': 'LRD',
      'minLength': 7,
      'maxLength': 8
    },
    'SL': {
      'name': 'Sierra Leone',
      'dial': '+232',
      'flag': '🇸🇱',
      'currency': 'SLL',
      'minLength': 8,
      'maxLength': 8
    },
    'CV': {
      'name': 'Cap-Vert',
      'dial': '+238',
      'flag': '🇨🇻',
      'currency': 'CVE',
      'minLength': 7,
      'maxLength': 7
    },
  };

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _pinController = TextEditingController();

  int _currentStep = 0;
  bool _isLoading = false;
  String _selectedCountryCode = 'BF';
  String _detectedOperator = '';

  Map<String, dynamic> get _selectedCountry =>
      _supportedCountries[_selectedCountryCode]!;

  String _buildFullPhoneNumber() =>
      '${_selectedCountry['dial']}${_phoneController.text.trim()}';

  bool _isPhoneNumberValid() {
    final phone = _phoneController.text.trim();
    final minLength = _selectedCountry['minLength'] as int;
    final maxLength = _selectedCountry['maxLength'] as int;
    return RegExp(r'^\d+$').hasMatch(phone) &&
        phone.length >= minLength &&
        phone.length <= maxLength &&
        RegExp(r'[1-9]').hasMatch(phone);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _pinController.dispose();
    super.dispose();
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
          _detectedOperator = '';
        });
      },
    );
  }

  void _detectMobileOperator(String value) {
    if (_selectedCountryCode != 'BF' || value.length < 2) {
      if (_detectedOperator.isNotEmpty) {
        setState(() => _detectedOperator = '');
      }
      return;
    }

    final prefix = value.substring(0, 2);
    String operator = '';
    if (['06', '07', '54', '55', '56', '74', '75', '76', '77', '78', '79']
        .contains(prefix)) {
      operator = 'Orange Money';
    } else if ([
      '01',
      '02',
      '03',
      '50',
      '51',
      '52',
      '53',
      '60',
      '61',
      '62',
      '63',
      '64',
      '65',
      '66',
      '67',
      '68',
      '69'
    ].contains(prefix)) {
      operator = 'Moov Money';
    } else if (['04', '05', '70', '71', '72', '73'].contains(prefix)) {
      operator = 'Telecel Faso';
    }

    if (_detectedOperator != operator) {
      setState(() => _detectedOperator = operator);
    }
  }

  void _goToPreviousStep() {
    if (_isLoading) return;
    setState(() {
      if (_currentStep == 1) {
        _currentStep = 0;
        _otpController.clear();
      } else if (_currentStep == 2) {
        _currentStep = 1;
        _pinController.clear();
        _otpController.clear();
      }
    });
  }

  Future<void> _submitPhone() async {
    if (!_isPhoneNumberValid()) {
      _showMessage(
        'Numéro invalide pour ${_selectedCountry['name']}. '
        'Saisissez entre ${_selectedCountry['minLength']} et '
        '${_selectedCountry['maxLength']} chiffres.',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Accès marchand = compte existant : aucun signup depuis cet écran.
      await widget.authSessionController.sendOtp(
        phone: _buildFullPhoneNumber(),
        shouldCreateUser: false,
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
      final verified = await widget.authSessionController.verifyOtp(
        phone: _buildFullPhoneNumber(),
        token: otp,
      );
      if (!mounted) return;
      if (!verified) {
        _showMessage('Code OTP incorrect ou expiré.');
        return;
      }

      final hasSession = await widget.authSessionController.hasActiveSession();
      if (!mounted) return;
      if (!hasSession) {
        _showMessage('Session invalide. Recommencez la vérification.');
        return;
      }

      final role = (await widget.authSessionController.getCurrentUserRole())
          ?.trim()
          .toLowerCase();
      if (!mounted) return;

      if (role != 'merchant') {
        _showMessage(
          role == 'customer'
              ? 'Ce numéro appartient à un compte client. '
                  'Connectez-vous depuis l’espace client.'
              : 'Aucun profil marchand valide n’est associé à ce numéro.',
        );
        await widget.authSessionController.signOut();
        if (!mounted) return;
        setState(() {
          _currentStep = 0;
          _phoneController.clear();
          _otpController.clear();
          _pinController.clear();
        });
        return;
      }

      setState(() {
        _pinController.clear();
        _currentStep = 2;
      });
    } catch (_) {
      _showMessage(
        'La vérification a échoué. Vérifiez le code SMS ou réessayez.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyAccountPin() async {
    final pin = _pinController.text.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      _showMessage('Votre PIN doit contenir exactement 4 chiffres.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final hasSession = await widget.authSessionController.hasActiveSession();
      if (!mounted) return;
      if (!hasSession) {
        _showMessage('Votre session a expiré. Recommencez par SMS.');
        setState(() {
          _currentStep = 0;
          _otpController.clear();
          _pinController.clear();
        });
        return;
      }

      final role = (await widget.authSessionController.getCurrentUserRole())
          ?.trim()
          .toLowerCase();
      if (!mounted) return;
      if (role != 'merchant') {
        _showMessage('Accès refusé : ce compte n’est pas un compte marchand.');

        await widget.authSessionController.signOut();

        if (!mounted) return;

        setState(() {
          _currentStep = 0;
          _phoneController.clear();
          _otpController.clear();
          _pinController.clear();
          _detectedOperator = '';
        });

        return;
      }

      final valid = await widget.merchantController.verifyAccountPin(pin: pin);
      if (!mounted) return;
      if (!valid) {
        _showMessage('PIN incorrect ou accès marchand indisponible.');
        return;
      }

      await widget.onAccessRefreshRequested?.call();
      if (mounted) {
        _showMessage('Authentification marchand réussie.', isError: false);
      }
    } catch (_) {
      _showMessage('Impossible de vérifier le PIN marchand. Réessayez.');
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
          borderSide: const BorderSide(color: Color(0xFF1677FF), width: 2),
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
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1677FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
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
        const Text(
          'Accès marchand',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Saisissez le numéro associé à votre compte marchand.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 28),
        PhoneInput(
          controller: _phoneController,
          countryFlag: country['flag'] as String,
          dialCode: country['dial'] as String,
          maxLength: country['maxLength'] as int,
          onCountryTap: _openCountryPicker,
          onChanged: _detectMobileOperator,
        ),
        if (_detectedOperator.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Opérateur détecté : $_detectedOperator',
            style: const TextStyle(
              color: Color(0xFF1677FF),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Recevoir mon code SMS',
          onPressed: _submitPhone,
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
        OtpInput(controller: _otpController, decoration: _inputDecoration),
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

  Widget _buildPinStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sécurité de votre compte',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Saisissez le PIN de votre compte à 4 chiffres pour accéder à votre espace marchand.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 28),
        PinInput(controller: _pinController, decoration: _inputDecoration),
        const SizedBox(height: 28),
        _primaryButton(
          label: 'Accéder à mon espace marchand',
          onPressed: _verifyAccountPin,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget step;
    switch (_currentStep) {
      case 0:
        step = _buildPhoneStep();
        break;
      case 1:
        step = _buildOtpStep();
        break;
      case 2:
        step = _buildPinStep();
        break;
      default:
        step = const SizedBox.shrink();
    }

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
                tooltip: 'Étape précédente',
                onPressed: _isLoading ? null : _goToPreviousStep,
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                            Icons.storefront_outlined,
                            color: Color(0xFF1677FF),
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'SebGo Pay — Marchand',
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    step,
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
