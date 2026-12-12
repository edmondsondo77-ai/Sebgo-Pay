import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

class MerchantOnboardingRequestModel extends MerchantOnboardingRequest {
  const MerchantOnboardingRequestModel({
    required super.requestId,
    required super.businessName,
    required super.businessType,
    required super.requestStatus,
    required super.submittedAt,
    super.rejectionReason,
  });

  factory MerchantOnboardingRequestModel.fromMap(
    Map<String, dynamic> map,
  ) {
    String requiredString(String key) {
      final value = map[key];

      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Champ invalide ou absent : $key');
      }

      return value.trim();
    }

    String? optionalString(String key) {
      final value = map[key];

      if (value == null) return null;

      if (value is! String) {
        throw FormatException('Champ invalide : $key');
      }

      return value;
    }

    final submittedAtValue = map['submitted_at'];

    if (submittedAtValue == null) {
      throw const FormatException('Date de soumission absente.');
    }

    final submittedAt = DateTime.tryParse(
      submittedAtValue.toString(),
    );

    if (submittedAt == null) {
      throw const FormatException('Date de soumission invalide.');
    }

    return MerchantOnboardingRequestModel(
      requestId: requiredString('request_id'),
      businessName: requiredString('business_name'),
      businessType: requiredString('business_type'),
      requestStatus: requiredString('request_status'),
      submittedAt: submittedAt,
      rejectionReason: optionalString('rejection_reason'),
    );
  }
}
