import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';

class CheckAdminAccessUseCase {
  final AdminRepository _repository;

  const CheckAdminAccessUseCase(this._repository);

  Future<bool> call() {
    return _repository.isCurrentUserAdmin();
  }
}
