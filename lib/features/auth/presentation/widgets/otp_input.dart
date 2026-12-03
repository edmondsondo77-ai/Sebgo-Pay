import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Champ dédié à la saisie du code OTP à six chiffres.
class OtpInput extends StatelessWidget {
  final TextEditingController controller;
  final InputDecoration decoration;

  const OtpInput({
    super.key,
    required this.controller,
    required this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      maxLength: 6,
      textAlign: TextAlign.center,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 28,
        letterSpacing: 12,
        fontWeight: FontWeight.bold,
      ),
      decoration: decoration.copyWith(counterText: '', hintText: '......'),
    );
  }
}
