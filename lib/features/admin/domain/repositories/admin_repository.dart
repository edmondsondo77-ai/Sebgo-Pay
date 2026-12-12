import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';

abstract class AdminRepository {
  Future<bool> isCurrentUserAdmin();

  Future<List<MerchantApplication>> listMerchantApplications({
    String? status,
    int limit = 50,
    int offset = 0,
  });

  Future<void> reviewMerchantApplication({
    required String requestId,
    required String decision,
    String? rejectionReason,
  });
}
