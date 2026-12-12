import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/appointments/data/endpoints/op_slots_endpoints.dart';
import 'package:timelay_health/features/op/appointments/data/models/op_slots_response.dart';

class OpSlotsRemoteDataSource {
  OpSlotsRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpSlotsResponse> getAppointmentSlots({
    String? date,
    String? doctorId,
    String? dayOfWeek,
    String? status,
    String? shift,
    bool today = false,
  }) async {
    final url = OpSlotsEndpoints.getAppointmentSlots(
      date: date,
      doctorId: doctorId,
      dayOfWeek: dayOfWeek,
      status: status,
      shift: shift,
      today: today,
    );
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
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return OpSlotsResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpSlotsRemoteDataSource: request failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to load slots: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createAppointmentSlot(
    Map<String, dynamic> payload,
  ) async {
    final url = OpSlotsEndpoints.createSlotUrl();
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
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == true || decoded['status'] == 'success') {
          final data = decoded['data'] ?? decoded['slot'];
          if (data is Map<String, dynamic>) return data;
          if (data is Map) return Map<String, dynamic>.from(data);
          return decoded;
        }
        return decoded;
      }
      return {'success': true};
    }

    debugPrint(
      'OpSlotsRemoteDataSource: create slot failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );

    final decoded = jsonDecode(response.body);
    final message = decoded is Map ? decoded['message']?.toString() : null;
    throw Exception(
      message ?? 'Failed to create slot: ${response.statusCode}',
    );
  }

  Future<void> deleteAppointmentSlot(String id) async {
    final url = OpSlotsEndpoints.deleteSlot(id.trim());
    final response = await _client
        .delete(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    String message = 'Failed to delete slot';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        message = decoded['message'].toString();
      }
    } catch (_) {}
    debugPrint(
      'OpSlotsRemoteDataSource: delete slot failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(message);
  }
}
