import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/permissions/data/endpoints/admin_permission_endpoints.dart';
import 'package:timelay_health/features/admin/permissions/data/models/admin_permission_model.dart';
import 'package:timelay_health/features/admin/permissions/domain/failures/admin_permission_failure.dart';

class AdminPermissionRemoteDataSource {
  AdminPermissionRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AdminPermissionResponse> getPermissions({
    required String month,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(AdminPermissionEndpoints.allPermissions(month: month)),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminPermissionFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    final body = _decodeBody(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminPermissionFailure(
        _message(body, 'Failed to load permissions.'),
      );
    }
    if (body['success'] == false) {
      throw AdminPermissionFailure(
        _message(body, 'Failed to load permissions.'),
      );
    }
    return AdminPermissionResponse.fromJson(body);
  }

  Future<void> submitDecision({
    required String permissionId,
    required PermissionDecision decision,
  }) async {
    final id = permissionId.trim();
    if (id.isEmpty) {
      throw const AdminPermissionFailure('Permission ID is missing.');
    }
    late final http.Response response;
    try {
      response = await _client
          .put(
            Uri.parse(AdminPermissionEndpoints.decision(id, decision)),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminPermissionFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    final body = _decodeBody(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        body['success'] != false) {
      return;
    }
    throw AdminPermissionFailure(
      _message(body, 'Failed to ${decision.name} permission.'),
    );
  }

  Map<String, dynamic> _decodeBody(String body) {
    if (body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {
      // Error responses can be non-JSON.
    }
    return const {};
  }

  String _message(Map<String, dynamic> body, String fallback) {
    final message = body['message'] ?? body['error'] ?? body['msg'];
    return message?.toString().trim().isNotEmpty == true
        ? message.toString().trim()
        : fallback;
  }
}
