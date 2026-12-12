import 'package:sebgo_pay/features/admin/data/datasources/admin_remote_datasource.dart';
import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  final AdminRemoteDataSource _remoteDataSource;

  AdminRepositoryImpl(this._remoteDataSource);

  @override
  Future<bool> isCurrentUserAdmin() {
    return _remoteDataSource.isCurrentUserAdmin();
  }

  @override
  Future<List<MerchantApplication>> listMerchantApplications({
    String? status,
    int limit = 50,
    int offset = 0,
  }) {
    return _remoteDataSource.listMerchantApplications(
      status: status,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<void> reviewMerchantApplication({
    required String requestId,
    required String decision,
    String? rejectionReason,
  }) {
    return _remoteDataSource.reviewMerchantApplication(
      requestId: requestId,
      decision: decision,
      rejectionReason: rejectionReason,
    );
  }
}
