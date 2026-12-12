import 'package:sebgo_pay/features/admin/domain/entities/merchant_application.dart';
import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';

class ListMerchantApplicationsUseCase {
  final AdminRepository repository;

  const ListMerchantApplicationsUseCase(this.repository);

  Future<List<MerchantApplication>> call({
    String? status,
    int limit = 50,
    int offset = 0,
  }) {
    return repository.listMerchantApplications(
      status: status,
      limit: limit,
      offset: offset,
    );
  }
}
