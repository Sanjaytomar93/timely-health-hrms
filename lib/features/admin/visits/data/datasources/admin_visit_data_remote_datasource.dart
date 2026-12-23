import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/visits/data/endpoints/admin_visit_data_endpoints.dart';
import 'package:timelay_health/features/admin/visits/data/models/admin_visit_data_model.dart';
import 'package:timelay_health/features/admin/visits/domain/failures/admin_visit_data_failure.dart';

class AdminVisitDataRemoteDataSource {
  AdminVisitDataRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AdminVisitDataResponse> getVisits({required String month}) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(AdminVisitDataEndpoints.allVisits(month: month)),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminVisitDataFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException();
      body = decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      throw const AdminVisitDataFailure(
        'Unexpected response format from server.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminVisitDataFailure(_message(body, 'Failed to load visit data.'));
    }
    if (body['success'] == false) {
      throw AdminVisitDataFailure(_message(body, 'Failed to load visit data.'));
    }
    return AdminVisitDataResponse.fromJson(body);
  }

  Future<AdminVisitTargetsResponse> getVisitTargets({
    required String month,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(AdminVisitDataEndpoints.allVisitTargets(month: month)),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminVisitDataFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException();
      body = decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      throw const AdminVisitDataFailure('Unexpected target response format.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminVisitDataFailure(
        _message(body, 'Failed to load visit targets.'),
      );
    }
    if (body['success'] == false) {
      throw AdminVisitDataFailure(
        _message(body, 'Failed to load visit targets.'),
      );
    }
    return AdminVisitTargetsResponse.fromJson(body);
  }

  Future<void> setVisitTarget({
    required String employeeId,
    required String employeeName,
    required String month,
    required int target,
  }) async {
    final response = await _write(
      method: 'POST',
      url: AdminVisitDataEndpoints.setVisitTarget,
      body: {
        'employeeId': employeeId,
        'employeeName': employeeName,
        'month': month,
        'target': target,
      },
    );
    _ensureSuccess(response, 'Failed to assign visit target.');
  }

  Future<void> deleteVisit({required String visitId}) async {
    final id = visitId.trim();
    if (id.isEmpty) {
      throw const AdminVisitDataFailure('Visit ID is missing.');
    }
    final response = await _write(
      method: 'DELETE',
      url: AdminVisitDataEndpoints.deleteVisit(id),
    );
    _ensureSuccess(response, 'Failed to delete visit.');
  }

  Future<void> deleteVisitTarget({required String targetId}) async {
    final id = targetId.trim();
    if (id.isEmpty) {
      throw const AdminVisitDataFailure('Target ID is missing.');
    }
    final response = await _write(
      method: 'DELETE',
      url: AdminVisitDataEndpoints.deleteVisitTarget(id),
    );
    _ensureSuccess(response, 'Failed to delete visit target.');
  }

  Future<http.Response> _write({
    required String method,
    required String url,
    Map<String, dynamic>? body,
  }) async {
    try {
      final request = http.Request(method, Uri.parse(url))
        ..headers.addAll(const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        });
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      return await http.Response.fromStream(streamed);
    } catch (_) {
      throw const AdminVisitDataFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }
  }

  void _ensureSuccess(http.Response response, String fallbackError) {
    Map<String, dynamic>? body;
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          body = decoded.map((key, value) => MapEntry(key.toString(), value));
        }
      } catch (_) {
        // Successful mutation responses may not contain JSON.
      }
    }
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        body?['success'] != false) {
      return;
    }
    throw AdminVisitDataFailure(_message(body ?? const {}, fallbackError));
  }

  String _message(Map<String, dynamic> body, String fallback) {
    final message = body['message'] ?? body['error'] ?? body['msg'];
    return message?.toString().trim().isNotEmpty == true
        ? message.toString().trim()
        : fallback;
  }
}
