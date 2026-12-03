/// Gère la saisie du montant sur le pavé numérique du terminal.
///
/// Cette classe ne dépend pas de Flutter et ne contient aucune règle métier.
class TerminalAmountInput {
  String _value = '0';

  String get value => _value;

  static const int maxDigits = 9;

  static final RegExp _digitPattern = RegExp(r'^[0-9]$');

  void handleKey(String key) {
    if (key == 'C') {
      reset();
      return;
    }

    if (key == 'X') {
      if (_value.length > 1) {
        _value = _value.substring(0, _value.length - 1);
      } else {
        reset();
      }
      return;
    }

    if (!_digitPattern.hasMatch(key)) return;

    if (_value == '0') {
      _value = key;
    } else if (_value.length < maxDigits) {
      _value += key;
    }
  }

  void reset() {
    _value = '0';
  }
}
