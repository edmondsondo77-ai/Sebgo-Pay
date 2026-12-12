import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';

/// Convertit les données Supabase en entité CustomerProfile.
class CustomerProfileModel extends CustomerProfile {
  const CustomerProfileModel({
    required super.fullName,
    required super.countryCode,
    required super.currency,
  });

  factory CustomerProfileModel.fromMap(Map<String, dynamic> map) {
    final fullName = map['full_name'];
    final countryCode = map['country_code'];
    final currency = map['currency'];

    if (fullName is! String ||
        fullName.trim().isEmpty ||
        countryCode is! String ||
        countryCode.trim().isEmpty ||
        currency is! String ||
        currency.trim().isEmpty) {
      throw const FormatException(
        'Les informations du profil client sont absentes, invalides ou incomplètes.',
      );
    }

    return CustomerProfileModel(
      fullName: fullName.trim(),
      countryCode: countryCode.trim(),
      currency: currency.trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'full_name': fullName,
      'country_code': countryCode,
      'currency': currency,
    };
  }
}
