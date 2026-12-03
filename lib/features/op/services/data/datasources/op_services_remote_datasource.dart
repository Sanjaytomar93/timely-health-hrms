import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/services/data/endpoints/op_services_endpoints.dart';
import 'package:timelay_health/features/op/services/data/models/op_services_response.dart';

class OpServicesRemoteDataSource {
  OpServicesRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpServicesResponse> getAllServices() async {
    final url = OpServicesEndpoints.allServices();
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
        return OpServicesResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpServicesRemoteDataSource: request failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to load services: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> addService({
    required String name,
    required int price,
    String description = '',
  }) async {
    final url = OpServicesEndpoints.addService();
    final payload = <String, dynamic>{
      'name': name.trim(),
      'price': price,
      'description': description.trim(),
    };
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
      throw Exception(message ?? 'Failed to add service');
    }

    String errorMessage = 'Failed to add service: ${response.statusCode}';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        errorMessage = decoded['message'].toString();
      }
    } catch (_) {}
    debugPrint(
      'OpServicesRemoteDataSource: add service failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(errorMessage);
  }

  Future<Map<String, dynamic>> updateService({
    required String id,
    required String name,
    required int price,
    String description = '',
  }) async {
    final cleanId = id.trim();
    final url = OpServicesEndpoints.updateService(cleanId);
    final payload = <String, dynamic>{
      'name': name.trim(),
      'price': price,
      'description': description.trim(),
    };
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
        return {...payload, '_id': cleanId};
      }
      final message = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(message ?? 'Failed to update service');
    }

    String errorMessage = 'Failed to update service: ${response.statusCode}';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        errorMessage = decoded['message'].toString();
      }
    } catch (_) {}
    debugPrint(
      'OpServicesRemoteDataSource: update service failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(errorMessage);
  }

  Future<void> deleteService(String id) async {
    final cleanId = id.trim();
    final url = OpServicesEndpoints.deleteService(cleanId);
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
      throw Exception(
        decoded['message']?.toString() ?? 'Failed to delete service',
      );
    }

    String errorMessage = 'Failed to delete service: ${response.statusCode}';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        errorMessage = decoded['message'].toString();
      }
    } catch (_) {}
    debugPrint(
      'OpServicesRemoteDataSource: delete service failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(errorMessage);
  }
}
