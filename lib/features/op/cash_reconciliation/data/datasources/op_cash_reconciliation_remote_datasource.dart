import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/cash_reconciliation/data/endpoints/op_cash_reconciliation_endpoints.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/models/op_cash_reconciliation_api_response.dart';

class OpCashReconciliationRemoteDataSource {
  OpCashReconciliationRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpCashReconciliationApiResponse> fetchRevenueAnalytics({
    required String from,
    required String to,
  }) async {
    final url = OpCashReconciliationEndpoints.getRevenueAnalytics(
      from: from,
      to: to,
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
        final parsed = OpCashReconciliationApiResponse.fromJson(decoded);
        if (parsed.success) return parsed;
        throw Exception(
          parsed.message.isNotEmpty
              ? parsed.message
              : 'Failed to fetch analytics',
        );
      }
    }

    debugPrint(
      'OpCashReconciliationRemoteDataSource: fetch failed [$url] -> '
      'status ${response.statusCode}: ${response.body}',
    );
    throw Exception(
      'Failed to fetch cash reconciliation analytics: ${response.statusCode}',
    );
  }

  Future<bool> saveRow({
    required String rowDate,
    required num bankCredit,
    required num cashReceived,
    required num grandTotal,
    required num cashDiff,
    required String cashStatus,
    required List<OpDenominationEntry> cashDenominations,
    required List<OpDenominationEntry> rcvdCashDenominations,
    required String savedBy,
    required num retailCash,
    required num retailOnline,
    required int retailFootFall,
  }) {
    return _postSaveBankCredit({
      'fromDate': rowDate,
      'toDate': rowDate,
      'rowKey': rowDate,
      'bankCredit': bankCredit,
      'cashReceived': cashReceived,
      'grandTotal': grandTotal,
      'cashDiff': cashDiff,
      'cashStatus': cashStatus,
      'cashDenominations': cashDenominations.map((e) => e.toJson()).toList(),
      'rcvdCashDenominations':
          rcvdCashDenominations.map((e) => e.toJson()).toList(),
      'savedBy': savedBy,
      'retailPharmacy': {
        'cash': retailCash,
        'online': retailOnline,
        'footFall': retailFootFall,
        'total': retailCash + retailOnline,
      },
    });
  }

  Future<bool> saveReconciliation({
    required String rowKey,
    required num bankCredit,
    required num cashReceived,
    required num grandTotal,
    required num cashDiff,
    required String cashStatus,
    required List<OpDenominationEntry> pharmEmpBreakdown,
    required List<OpDenominationEntry> pharmRcvdBreakdown,
    required List<OpDenominationEntry> clinicBreakdown,
    required List<OpDenominationEntry> labBreakdown,
    required List<OpDenominationEntry> clinicRcvdBreakdown,
    required List<OpDenominationEntry> labRcvdBreakdown,
    required String reconciledBy,
    required num retailCash,
    required num retailOnline,
    required int retailFootFall,
  }) {
    return _postSaveBankCredit({
      'fromDate': rowKey,
      'toDate': rowKey,
      'rowKey': rowKey,
      'bankCredit': bankCredit,
      'cashReceived': cashReceived,
      'grandTotal': grandTotal,
      'cashDiff': cashDiff,
      'cashStatus': cashStatus,
      'cashDenominations': pharmEmpBreakdown.map((e) => e.toJson()).toList(),
      'rcvdCashDenominations':
          pharmRcvdBreakdown.map((e) => e.toJson()).toList(),
      'clinicCashDenominations':
          clinicBreakdown.map((e) => e.toJson()).toList(),
      'labCashDenominations': labBreakdown.map((e) => e.toJson()).toList(),
      'clinicRcvdCashDenominations':
          clinicRcvdBreakdown.map((e) => e.toJson()).toList(),
      'labRcvdCashDenominations':
          labRcvdBreakdown.map((e) => e.toJson()).toList(),
      'clinicCashReceived': OpDenominationEntry.sumAmount(clinicBreakdown),
      'labCashReceived': OpDenominationEntry.sumAmount(labBreakdown),
      'clinicRcvdCashReceived':
          OpDenominationEntry.sumAmount(clinicRcvdBreakdown),
      'labRcvdCashReceived': OpDenominationEntry.sumAmount(labRcvdBreakdown),
      'reconciledBy': reconciledBy,
      'retailPharmacy': {
        'cash': retailCash,
        'online': retailOnline,
        'footFall': retailFootFall,
        'total': retailCash + retailOnline,
      },
    });
  }

  Future<bool> _postSaveBankCredit(Map<String, dynamic> payload) async {
    final url = OpCashReconciliationEndpoints.saveBankCredit();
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
          decoded['message']?.toString() ?? 'Failed to save record',
        );
      }
      return true;
    }

    debugPrint(
      'OpCashReconciliationRemoteDataSource: saveBankCredit failed [$url] -> '
      'status ${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to save record: ${response.statusCode}');
  }
}
