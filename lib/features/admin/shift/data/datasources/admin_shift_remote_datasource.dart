import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/shift/data/endpoints/admin_shift_endpoints.dart';
import 'package:timelay_health/features/admin/shift/domain/failures/admin_shift_failure.dart';

class AdminShiftRemoteDataSource {
  AdminShiftRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> getAssignments() =>
      _get(AdminShiftEndpoints.assignments, 'shift assignments');

  Future<Map<String, dynamic>> getWorkspaceData() =>
      _get(AdminShiftEndpoints.workspaceData, 'work types');

  Future<void> assignShift(Map<String, dynamic> payload) => _post(
        AdminShiftEndpoints.assign,
        payload,
        'Could not confirm assignment. Check the roster before retrying.',
        'Unable to assign shift.',
      );

  Future<void> createShift(Map<String, dynamic> payload) => _post(
        AdminShiftEndpoints.create,
        payload,
        'Could not create shift. Please check your internet connection.',
        'Unable to create shift.',
      );

  Future<void> deleteShift(String id) => _delete(
        AdminShiftEndpoints.master(id),
        'Could not delete shift. Please check your internet connection.',
        'Unable to delete shift.',
      );

  Future<void> _post(
    String endpoint,
    Map<String, dynamic> payload,
    String networkError,
    String fallbackError,
  ) async {
    late final http.Response response;
    try {
      response = await _client.post(
        Uri.parse(endpoint),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 30));
    } catch (_) {
      throw AdminShiftFailure(networkError);
    }

    if (response.statusCode == 204) return;
    final body = response.body.trim();
    final decoded = body.isEmpty ? null : _decodeResponse(body);
    if (response.statusCode < 200 || response.statusCode >= 300 ||
        decoded?['success'] == false || decoded?['error'] != null && decoded?['error'] != false) {
      final message = decoded?['message'] ?? decoded?['error'];
      throw AdminShiftFailure(
        message is String && message.trim().isNotEmpty
            ? message.trim()
            : fallbackError,
      );
    }
  }

  Future<void> _delete(
    String endpoint,
    String networkError,
    String fallbackError,
  ) async {
    late final http.Response response;
    try {
      response = await _client
          .delete(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw AdminShiftFailure(networkError);
    }

    if (response.statusCode == 204) return;
    final body = response.body.trim();
    final decoded = body.isEmpty ? null : _decodeResponse(body);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded?['success'] == false ||
        decoded?['error'] != null && decoded?['error'] != false) {
      final message = decoded?['message'] ?? decoded?['error'];
      throw AdminShiftFailure(
        message is String && message.trim().isNotEmpty
            ? message.trim()
            : fallbackError,
      );
    }
  }

  Future<Map<String, dynamic>> _get(String endpoint, String resource) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminShiftFailure(
        'Unable to reach server. Please check your internet connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminShiftFailure('Failed to load $resource.');
    }

    return _decodeResponse(response.body);
  }

  Map<String, dynamic> _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const AdminShiftFailure(
        'Unexpected response format from server.',
      );
    } catch (e) {
      if (e is AdminShiftFailure) rethrow;
      throw const AdminShiftFailure('Invalid JSON response from server.');
    }
  }
}
