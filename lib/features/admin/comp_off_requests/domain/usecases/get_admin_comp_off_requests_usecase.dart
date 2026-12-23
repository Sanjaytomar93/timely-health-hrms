import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';
import 'package:timelay_health/features/admin/comp_off_requests/domain/repositories/admin_comp_off_repository.dart';

class GetAdminCompOffRequestsUseCase {
  const GetAdminCompOffRequestsUseCase(this._repository);

  final AdminCompOffRepository _repository;

  Future<AdminCompOffRequestsResponse> call({
    required String status,
    required String month,
  }) => _repository.getCompOffRequests(status: status, month: month);
}
