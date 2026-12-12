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
    final colorScheme = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.center,
      maxLength: 4,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
      ],
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 28,
            letterSpacing: 16,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
      decoration: decoration.copyWith(
        counterText: '',
        hintText: '....',
      ),
    );
  }
}
