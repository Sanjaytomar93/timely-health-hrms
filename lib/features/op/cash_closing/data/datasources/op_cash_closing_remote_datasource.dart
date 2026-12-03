import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/cash_closing/data/endpoints/op_cash_closing_endpoints.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';

class OpCashClosingRemoteDataSource {
  OpCashClosingRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpRevenueAnalyticsApiResponse> fetchRevenueAnalytics({
    required String from,
    required String to,
  }) async {
    final url = OpCashClosingEndpoints.getRevenueAnalytics(from: from, to: to);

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
      'OpCashClosingRemoteDataSource: Request failed [$url] -> '
      'status ${response.statusCode}: ${response.body}',
    );

    throw Exception(
      'Failed to load cash closing analytics: ${response.statusCode}',
    );
  }
}
