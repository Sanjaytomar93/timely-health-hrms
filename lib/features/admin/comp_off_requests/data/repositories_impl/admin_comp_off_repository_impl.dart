import 'package:timelay_health/features/admin/comp_off_requests/data/datasources/admin_comp_off_remote_datasource.dart';
import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';
import 'package:timelay_health/features/admin/comp_off_requests/domain/repositories/admin_comp_off_repository.dart';

class AdminCompOffRepositoryImpl implements AdminCompOffRepository {
  AdminCompOffRepositoryImpl({AdminCompOffRemoteDataSource? remote})
    : _remote = remote ?? AdminCompOffRemoteDataSource();

  final AdminCompOffRemoteDataSource _remote;

  @override
  Future<AdminCompOffRequestsResponse> getCompOffRequests({
    required String status,
    required String month,
  }) {
    return _remote.getCompOffRequests(status: status, month: month);
  }
}
