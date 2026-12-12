class MerchantOnboardingRequest {
  final String requestId;
  final String businessName;
  final String businessType;
  final String requestStatus;
  final DateTime submittedAt;
  final String? rejectionReason;

  const MerchantOnboardingRequest({
    required this.requestId,
    required this.businessName,
    required this.businessType,
    required this.requestStatus,
    required this.submittedAt,
    this.rejectionReason,
  });
}
