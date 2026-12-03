import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Champ masqué dédié à la saisie d'un PIN à quatre chiffres.
class PinInput extends StatelessWidget {
  final TextEditingController controller;
  final InputDecoration decoration;

  const PinInput({
    super.key,
    required this.controller,
    required this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.center,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 28,
        letterSpacing: 16,
        fontWeight: FontWeight.bold,
      ),
      decoration: decoration.copyWith(counterText: '', hintText: '....'),
    );
  }
}
