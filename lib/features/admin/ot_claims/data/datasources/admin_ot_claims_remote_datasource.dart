import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:timelay_health/features/admin/ot_claims/data/endpoints/admin_ot_claims_endpoints.dart';
import 'package:timelay_health/features/admin/ot_claims/data/models/admin_ot_claim_model.dart';
import 'package:timelay_health/features/admin/ot_claims/domain/failures/admin_ot_claim_failure.dart';

class AdminOtClaimsRemoteDataSource {
  AdminOtClaimsRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<AdminOtClaimsResponse> getClaims({
    int page = 1,
    int limit = 10,
    String? fromDate,
    String? toDate,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(
              AdminOtClaimsEndpoints.allClaims(
                page: page,
                limit: limit,
                fromDate: fromDate,
                toDate: toDate,
              ),
            ),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const AdminOtClaimFailure(
        'Unable to reach server. Check your internet connection.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) throw const FormatException();
      body = decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      throw const AdminOtClaimFailure(
        'Unexpected response format from server.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminOtClaimFailure(_message(body, 'Failed to load OT claims.'));
    }
    if (body['success'] == false) {
      throw AdminOtClaimFailure(_message(body, 'Failed to load OT claims.'));
    }
    return AdminOtClaimsResponse.fromJson(body);
  }

  Future<void> updateClaimStatus({
    required String claimId,
    required String status,
    String? notes,
  }) async {
    final id = claimId.trim();
    if (id.isEmpty) {
      throw const AdminOtClaimFailure('Claim ID is missing.');
    }
    final payload = <String, dynamic>{
      'status': status.trim().toLowerCase(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    final response = await _write(
      method: 'PUT',
      url: AdminOtClaimsEndpoints.updateClaimStatus(id),
      body: payload,
    );
    _ensureSuccess(response, 'Failed to update claim status.');
  }

  Future<void> deleteClaim({required String claimId}) async {
    final id = claimId.trim();
    if (id.isEmpty) {
      throw const AdminOtClaimFailure('Claim ID is missing.');
    }
    final response = await _write(
      method: 'DELETE',
      url: AdminOtClaimsEndpoints.deleteClaim(id),
    );
    _ensureSuccess(response, 'Failed to delete claim.');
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
      throw AdminOtClaimFailure(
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
        // A successful mutation may have no JSON response.
      }
    }
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        body?['success'] != false) {
      return;
    }
    throw AdminOtClaimFailure(_message(body ?? const {}, fallbackError));
  }

  String _message(Map<String, dynamic> body, String fallback) {
    final message = body['message'] ?? body['error'] ?? body['msg'];
    return message?.toString().trim().isNotEmpty == true
        ? message.toString().trim()
        : fallback;
  }
}
