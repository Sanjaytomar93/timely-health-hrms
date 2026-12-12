import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/doctors/data/endpoints/op_doctors_endpoints.dart';
import 'package:timelay_health/features/op/doctors/data/models/op_doctors_response.dart';

class OpDoctorsRemoteDataSource {
  OpDoctorsRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpDoctorsResponse> getAllDoctors({
    int page = 1,
    int limit = 100,
  }) async {
    final url = OpDoctorsEndpoints.getAllDoctors(page: page, limit: limit);
    return _fetchDoctors(url);
  }

  Future<OpDoctorsResponse> getAllDoctorsForOp({
    int page = 1,
    int limit = 100,
  }) async {
    final url = OpDoctorsEndpoints.getAllDoctorsForOp(page: page, limit: limit);
    return _fetchDoctors(url);
  }

  Future<OpDoctorsResponse> _fetchDoctors(String url) async {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return OpDoctorsResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpDoctorsRemoteDataSource: request failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to load doctors: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> addDoctor(Map<String, dynamic> payload) async {
    final url = OpDoctorsEndpoints.addDoctor();
    final response = await _client
        .post(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        final data = decoded['data'];
        if (data is Map<String, dynamic>) return data;
        if (data is Map) return Map<String, dynamic>.from(data);
        return decoded;
      }
      final message = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(message ?? 'Failed to add doctor');
    }

    debugPrint(
      'OpDoctorsRemoteDataSource: add doctor failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to add doctor: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> updateDoctor(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final url = OpDoctorsEndpoints.updateDoctor(id);
    final response = await _client
        .put(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        final data = decoded['data'];
        if (data is Map<String, dynamic>) return data;
        if (data is Map) return Map<String, dynamic>.from(data);
        return {...payload, '_id': id};
      }
      final message = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(message ?? 'Failed to update doctor');
    }

    debugPrint(
      'OpDoctorsRemoteDataSource: update doctor failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to update doctor: ${response.statusCode}');
  }

  Future<void> deleteDoctor(String id) async {
    final url = OpDoctorsEndpoints.deleteDoctor(id);
    final response = await _client
        .delete(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      if (decoded is! Map || decoded['success'] != false) return;
      throw Exception(decoded['message']?.toString() ?? 'Failed to delete doctor');
    }

    debugPrint(
      'OpDoctorsRemoteDataSource: delete doctor failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to delete doctor: ${response.statusCode}');
  }
}
