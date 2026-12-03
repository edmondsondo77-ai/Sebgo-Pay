/// Résultat d'une tentative de sélection d'un contact.
enum ContactSelectionStatus {
  selected,
  permissionDenied,
  cancelled,
  noPhoneNumber,
}

/// Résultat indépendant du plugin natif.
class ContactSelectionResult {
  final ContactSelectionStatus status;
  final String? phoneNumber;

  const ContactSelectionResult({
    required this.status,
    this.phoneNumber,
  });

  const ContactSelectionResult.selected(String phoneNumber)
      : this(
          status: ContactSelectionStatus.selected,
          phoneNumber: phoneNumber,
        );

  const ContactSelectionResult.permissionDenied()
      : this(status: ContactSelectionStatus.permissionDenied);

  const ContactSelectionResult.cancelled()
      : this(status: ContactSelectionStatus.cancelled);

  const ContactSelectionResult.noPhoneNumber()
      : this(status: ContactSelectionStatus.noPhoneNumber);
}
