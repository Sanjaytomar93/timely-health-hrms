import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/dashboard/data/endpoints/op_dashboard_endpoints.dart';
import 'package:timelay_health/features/op/dashboard/data/models/op_dashboard_api_response.dart';

class OpDashboardRemoteDataSource {
  OpDashboardRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpDashboardApiResponse> fetchOpDashboardStats({
    required int trendYear,
    String? timeFilter,
    String? search,
  }) async {
    final url = OpDashboardEndpoints.getOpDashboardStats(
      trendYear: trendYear,
      timeFilter: timeFilter,
      search: search,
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
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return OpDashboardApiResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpDashboardRemoteDataSource: failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(
      'Failed to load OP dashboard stats: ${response.statusCode}',
    );
  }
}
