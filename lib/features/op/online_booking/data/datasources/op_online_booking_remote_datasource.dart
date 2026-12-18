import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/online_booking/data/endpoints/op_online_booking_endpoints.dart';

class OpOnlineBookingRemoteDataSource {
  OpOnlineBookingRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static final Map<String, Map<String, dynamic>> _bookingsCache = {};

  static void clearCache() => _bookingsCache.clear();

  Future<void> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    final response = await _client
        .put(
          Uri.parse(OpOnlineBookingEndpoints.updateBookingStatus(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['success'] != false) return;
      final message = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(message ?? 'Failed to update booking status');
    }

    throw Exception('Failed to update booking status: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getOnlineBookings({
    String? apptFrom,
    String? apptTo,
    String? revenueCategory,
    bool summary = true,
  }) async {
    final url = OpOnlineBookingEndpoints.getOnlineBookings(
      apptFrom: apptFrom,
      apptTo: apptTo,
      revenueCategory: revenueCategory,
      summary: summary,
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
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] != false) {
          _bookingsCache[url] = decoded;
          return decoded;
        }
        final msg = decoded['message']?.toString();
        throw Exception(
          msg?.trim().isNotEmpty == true
              ? msg
              : 'Failed to load online bookings',
        );
      }
    } else if (response.statusCode == 304 && _bookingsCache.containsKey(url)) {
      return _bookingsCache[url]!;
    }
    if (_bookingsCache.containsKey(url)) {
      return _bookingsCache[url]!;
    }
    debugPrint(
      'OpOnlineBookingRemoteDataSource: failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to load online bookings: ${response.statusCode}');
  }
}
