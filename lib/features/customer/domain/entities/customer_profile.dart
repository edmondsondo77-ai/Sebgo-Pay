/// Entité métier représentant le profil d'un client.
class CustomerProfile {
  final String fullName;
  final String countryCode;
  final String currency;

  const CustomerProfile({
    required this.fullName,
    required this.countryCode,
    required this.currency,
  });
}
