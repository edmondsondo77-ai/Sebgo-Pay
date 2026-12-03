import 'package:flutter_contacts/flutter_contacts.dart';

import 'package:sebgo_pay/features/terminal/domain/entities/contact_selection_result.dart';
import 'package:sebgo_pay/features/terminal/domain/services/contact_picker.dart';

/// Implémentation native du sélecteur de contacts.
class FlutterContactPicker implements ContactPicker {
  const FlutterContactPicker();

  @override
  Future<ContactSelectionResult> pickPhoneNumber() async {
    final hasPermission =
        await FlutterContacts.requestPermission(readonly: true);

    if (!hasPermission) {
      return const ContactSelectionResult.permissionDenied();
    }

    final contact = await FlutterContacts.openExternalPick();

    if (contact == null) {
      return const ContactSelectionResult.cancelled();
    }

    if (contact.phones.isEmpty) {
      return const ContactSelectionResult.noPhoneNumber();
    }

    final phoneNumber = contact.phones.first.number.replaceAll(
      RegExp(r'[^\d+]'),
      '',
    );

    if (phoneNumber.isEmpty) {
      return const ContactSelectionResult.noPhoneNumber();
    }

    return ContactSelectionResult.selected(phoneNumber);
  }
}
