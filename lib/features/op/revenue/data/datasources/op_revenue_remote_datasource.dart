import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/revenue/data/endpoints/op_revenue_endpoints.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_targets_api_response.dart';

class OpRevenueRemoteDataSource {
  OpRevenueRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpRevenueAnalyticsApiResponse> fetchRevenueAnalytics({
    required String from,
    required String to,
  }) async {
    final url = OpRevenueEndpoints.getRevenueAnalytics(from: from, to: to);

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
      if (decoded is Map<String, dynamic>) {
        return OpRevenueAnalyticsApiResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpRevenueRemoteDataSource: Request failed [$url] -> status ${response.statusCode}: ${response.body}',
    );

    throw Exception(
      'Failed to load revenue analytics: ${response.statusCode}',
    );
  }

  Future<OpRevenueTargetsApiResponse> fetchRevenueTargets() async {
    final url = OpRevenueEndpoints.getRevenueTargets();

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
      if (decoded is Map<String, dynamic>) {
        return OpRevenueTargetsApiResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpRevenueRemoteDataSource: fetchRevenueTargets failed [$url] -> status ${response.statusCode}: ${response.body}',
    );

    throw Exception(
      'Failed to load revenue targets: ${response.statusCode}',
    );
  }

  Future<bool> saveBankCredit({
    required String fromDate,
    required String toDate,
    required String rowKey,
    required num bankCredit,
    required num cashReceived,
    required num grandTotal,
    required num creditedDiff,
    required String diffStatus,
    required String savedBy,
    required num retailCash,
    required num retailOnline,
    required num retailFootFall,
    required num retailTotal,
  }) async {
    final url = OpRevenueEndpoints.saveBankCredit();
    final payload = <String, dynamic>{
      'fromDate': fromDate,
      'toDate': toDate,
      'rowKey': rowKey,
      'bankCredit': bankCredit,
      'cashReceived': cashReceived,
      'grandTotal': grandTotal,
      'creditedDiff': creditedDiff,
      'diffStatus': diffStatus,
      'savedBy': savedBy,
      'retailPharmacy': {
        'cash': retailCash,
        'online': retailOnline,
        'footFall': retailFootFall,
        'total': retailTotal,
      },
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
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == true) return true;
        throw Exception(
          decoded['message']?.toString() ?? 'Failed to save Total Pharmacy',
        );
      }
      return true;
    }

    debugPrint(
      'OpRevenueRemoteDataSource: saveBankCredit failed [$url] -> status ${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to save Total Pharmacy: ${response.statusCode}');
  }
}
