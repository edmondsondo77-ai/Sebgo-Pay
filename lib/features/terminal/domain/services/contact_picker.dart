import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';

/// Contrat de sélection d'un numéro depuis les contacts.
abstract interface class ContactPicker {
  Future<ContactSelectionResult> pickPhoneNumber();
}
