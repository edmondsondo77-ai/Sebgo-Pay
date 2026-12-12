import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';

class MerchantApplicationModel extends MerchantApplication {
  const MerchantApplicationModel({
    required super.requestId,
    required super.userId,
    required super.businessName,
    required super.businessType,
    super.registrationNumber,
    super.businessDescription,
    required super.requestStatus,
    required super.submittedAt,
    super.reviewedAt,
    super.reviewedBy,
    super.rejectionReason,
  });

  factory MerchantApplicationModel.fromMap(Map<String, dynamic> map) {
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

    DateTime requiredDate(String key) {
      final value = map[key];
      if (value == null) {
        throw FormatException('Date absente : $key');
      }
      return DateTime.parse(value.toString());
    }

    DateTime? optionalDate(String key) {
      final value = map[key];
      if (value == null) return null;
      return DateTime.parse(value.toString());
    }

    return MerchantApplicationModel(
      requestId: requiredString('request_id'),
      userId: requiredString('user_id'),
      businessName: requiredString('business_name'),
      businessType: requiredString('business_type'),
      registrationNumber: optionalString('registration_number'),
      businessDescription: optionalString('business_description'),
      requestStatus: requiredString('request_status'),
      submittedAt: requiredDate('submitted_at'),
      reviewedAt: optionalDate('reviewed_at'),
      reviewedBy: optionalString('reviewed_by'),
      rejectionReason: optionalString('rejection_reason'),
    );
  }
}
