import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/comp_off_requests/data/endpoints/admin_comp_off_endpoints.dart';
import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';
import 'package:timelay_health/features/admin/comp_off_requests/domain/failures/admin_comp_off_failure.dart';

class AdminCompOffRemoteDataSource {
  AdminCompOffRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AdminCompOffRequestsResponse> getCompOffRequests({
    required String status,
    required String month,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(
              AdminCompOffEndpoints.compOffRequests(
                status: status,
                month: month,
              ),
            ),
            headers: const {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminCompOffFailure(
        'Unable to reach server. Please check your internet connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const AdminCompOffFailure('Failed to load comp-off requests.');
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return AdminCompOffRequestsResponse.fromJson(decoded);
      }
      return const AdminCompOffRequestsResponse.empty();
    } catch (e) {
      if (e is AdminCompOffFailure) rethrow;
      throw const AdminCompOffFailure(
        'Unexpected response format from server.',
      );
    }
  }
}
