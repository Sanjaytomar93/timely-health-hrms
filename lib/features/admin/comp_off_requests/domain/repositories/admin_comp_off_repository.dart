import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';

abstract class AdminCompOffRepository {
  Future<AdminCompOffRequestsResponse> getCompOffRequests({
    required String status,
    required String month,
  });
}
