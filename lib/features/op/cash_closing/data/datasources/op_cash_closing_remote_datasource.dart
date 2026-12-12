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

  /// Employee cash closing save (denominations + clinic/lab/retail).
  Future<bool> saveBankCredit({
    required String fromDate,
    required String toDate,
    required String rowKey,
    required num grandTotal,
    required num clinicCashReceived,
    required num labCashReceived,
    required String savedBy,
    required num retailCash,
    required num retailOnline,
    required num retailFootFall,
    required num retailTotal,
    required List<Map<String, num>> cashDenominations,
    required List<Map<String, num>> clinicCashDenominations,
    required List<Map<String, num>> labCashDenominations,
  }) async {
    final url = OpCashClosingEndpoints.saveBankCredit();
    final payload = <String, dynamic>{
      'fromDate': fromDate,
      'toDate': toDate,
      'rowKey': rowKey,
      'bankCredit': 0,
      'grandTotal': grandTotal,
      'cashDenominations': cashDenominations,
      'clinicCashDenominations': clinicCashDenominations,
      'clinicCashReceived': clinicCashReceived,
      'creditedDiff': 0,
      'diffStatus': '—',
      'labCashDenominations': labCashDenominations,
      'labCashReceived': labCashReceived,
      'retailPharmacy': {
        'cash': retailCash,
        'online': retailOnline,
        'footFall': retailFootFall,
        'total': retailTotal,
      },
      'savedBy': savedBy,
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
          decoded['message']?.toString() ??
              'Failed to save cash closing details',
        );
      }
      return true;
    }

    debugPrint(
      'OpCashClosingRemoteDataSource: saveBankCredit failed [$url] -> '
      'status ${response.statusCode}: ${response.body}',
    );
    throw Exception(
      'Failed to save cash closing details: ${response.statusCode}',
    );
  }
}
