class MerchantApplication {
  final String requestId;
  final String userId;
  final String businessName;
  final String businessType;
  final String? registrationNumber;
  final String? businessDescription;
  final String requestStatus;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionReason;

  const MerchantApplication({
    required this.requestId,
    required this.userId,
    required this.businessName,
    required this.businessType,
    this.registrationNumber,
    this.businessDescription,
    required this.requestStatus,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
  });
}
