import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:local_auth/local_auth.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';

class PinLockScreen extends StatefulWidget {
  final Function(ThemeMode) onThemeChanged;
  final ThemeMode currentMode;
  final MerchantOnboardingController controller;

  final VoidCallback onUnlocked;
  final Future<bool> Function()? onBeforeUnlock;
  final bool Function()? isSessionValid;
  final VoidCallback onSignedOut;

  /// Permet de déverrouiller un espace sans ouvrir le terminal.
  /// Le comportement marchand reste activé par défaut.
  final bool navigateToTerminal;

  const PinLockScreen({
    super.key,
    required this.onThemeChanged,
    required this.currentMode,
    required this.controller,
    required this.onUnlocked,
    this.onBeforeUnlock,
    this.isSessionValid,
    required this.onSignedOut,
    this.navigateToTerminal = true,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  bool get _isCurrentSession =>
      mounted && (widget.isSessionValid?.call() ?? true);

  String _pin = '';
  String? _message;

  final LocalAuthentication _auth = LocalAuthentication();

  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!kIsWeb && mounted) {
        _authenticateBiometrics();
      }
    });
  }

  /// Vérifie l'autorisation complète avant de déverrouiller le terminal.
  ///
  /// Cette méthode est commune au PIN et à la biométrie.
  Future<void> _authorizeAndNavigateToTerminal() async {
    if (!_isCurrentSession) return;

    final accessState = await widget.controller.checkMerchantAccess();

    if (!_isCurrentSession) return;

    if (accessState == MerchantAccessState.authenticated) {
      if (!widget.navigateToTerminal && widget.onBeforeUnlock != null) {
        final authorized = await widget.onBeforeUnlock!();

        if (!_isCurrentSession) return;

        if (!authorized) {
          setState(() {
            _pin = '';
            _message = 'Vos droits administrateur ne sont plus valides. '
                'Veuillez vous reconnecter ou contacter le support.';
          });
          return;
        }
      }

      _navigateToTerminal();
      return;
    }

    setState(() {
      _pin = '';
      _message = 'Votre compte marchand n’est plus autorisé. '
          'Veuillez vous reconnecter ou contacter le support.';
    });
  }

  Future<void> _authenticateBiometrics() async {
    if (kIsWeb || _isAuthenticating || !_isCurrentSession) return;

    setState(() {
      _isAuthenticating = true;
      _message = null;
    });

    try {
      final canCheck =
          await _auth.canCheckBiometrics || await _auth.isDeviceSupported();

      if (!_isCurrentSession) return;

      if (!canCheck) {
        setState(() {
          _message = 'Biométrie indisponible. Utilisez votre PIN SebGo Pay.';
        });
        return;
      }

      final authenticated = await _auth.authenticate(
        localizedReason: 'Authentifiez-vous pour ouvrir SebGo Pay.',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (!_isCurrentSession) return;

      if (authenticated) {
        await _authorizeAndNavigateToTerminal();
      }
    } catch (e, stackTrace) {
      debugPrint('Erreur biométrique : $e');
      debugPrintStack(stackTrace: stackTrace);

      if (_isCurrentSession) {
        setState(() {
          _message =
              'Biométrie indisponible ou non validée. Utilisez votre PIN.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  Future<void> _verifyPin(String enteredPin) async {
    if (_isAuthenticating || !_isCurrentSession) return;

    if (!RegExp(r'^[0-9]{4}$').hasMatch(enteredPin)) {
      setState(() {
        _pin = '';
        _message = 'Veuillez saisir un PIN de 4 chiffres.';
      });
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _message = null;
    });

    try {
      final result = await widget.controller.verifyAccountPin(
        pin: enteredPin,
      );

      if (!_isCurrentSession) return;

      if (!result) {
        setState(() {
          _pin = '';
          _message =
              'PIN incorrect ou accès temporairement bloqué. Réessayez plus tard.';
        });
        return;
      }

      _pin = '';

      await _authorizeAndNavigateToTerminal();
    } catch (e, stackTrace) {
      debugPrint('Erreur de vérification du PIN : $e');
      debugPrintStack(stackTrace: stackTrace);

      if (_isCurrentSession) {
        setState(() {
          _pin = '';
          _message =
              'Vérification indisponible. Vérifiez votre connexion et réessayez.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  void _onNum(int number) {
    if (_isAuthenticating || !mounted || _pin.length >= 4) return;

    final nextPin = '$_pin$number';

    setState(() {
      _pin = nextPin;
      _message = null;
    });

    if (nextPin.length == 4) {
      _verifyPin(nextPin);
    }
  }

  void _clearPin() {
    if (_isAuthenticating) return;

    setState(() {
      _pin = '';
      _message = null;
    });
  }

  void _navigateToTerminal() {
    if (!_isCurrentSession) return;

    widget.onUnlocked();

    // L'espace administrateur ne doit pas ouvrir le terminal.
    if (!widget.navigateToTerminal) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isCurrentSession) return;

      Navigator.pushReplacementNamed(context, '/terminal');
    });
  }

  Future<void> _signOut() async {
    if (_isAuthenticating) return;

    setState(() {
      _isAuthenticating = true;
      _message = null;
    });

    try {
      await widget.controller.signOut();

      if (!mounted || !_isCurrentSession) return;

// SebGoApp réinitialise les droits et reconstruit automatiquement
      // l'écran d'accueil après la déconnexion.
      widget.onSignedOut();
    } catch (e, stackTrace) {
      debugPrint('Erreur de déconnexion : $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted && _isCurrentSession) {
        setState(() {
          _message = 'Déconnexion impossible. Réessayez.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.currentMode == ThemeMode.dark;
    final inputDisabled = _isAuthenticating;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFF0061FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              vertical: 24,
              horizontal: 16,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'SebGo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'FINTECH INTERNATIONALE SÉCURISÉE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (i) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length ? Colors.white : Colors.white24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                if (_isAuthenticating)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.3,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      if (index == 9) {
                        return TextButton(
                          onPressed: inputDisabled ? null : _clearPin,
                          child: const Text(
                            'C',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.redAccent,
                            ),
                          ),
                        );
                      }

                      if (index == 11) {
                        if (kIsWeb) {
                          return const SizedBox.shrink();
                        }

                        return IconButton(
                          onPressed:
                              inputDisabled ? null : _authenticateBiometrics,
                          icon: const Icon(
                            Icons.fingerprint,
                            color: Colors.white,
                            size: 32,
                          ),
                        );
                      }

                      final number = index == 10 ? 0 : index + 1;

                      return ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isDark ? Colors.black54 : Colors.white24,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: inputDisabled ? null : () => _onNum(number),
                        child: Text(
                          number.toString(),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: inputDisabled ? null : _signOut,
                  child: const Text(
                    'Changer de compte / Se déconnecter',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
