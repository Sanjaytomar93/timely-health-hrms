import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_inactive_patient_ui.dart';

class OpWalkinRemoteDataSource {
  OpWalkinRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  static final Map<String, Map<String, dynamic>> _bookingsCache = {};

  Future<List<OpInactivePatientUi>> getInactiveBookings() async {
    final response = await _client
        .get(
          Uri.parse(OpWalkinEndpoints.getAllInactiveBookings()),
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
      if (decoded is Map<String, dynamic> && decoded['bookings'] is List) {
        final list = decoded['bookings'] as List;
        return list
            .whereType<Map<String, dynamic>>()
            .map(OpInactivePatientUi.fromJson)
            .toList();
      }
    }
    throw Exception('Failed to load inactive bookings: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getAllBookings({
    String? apptFrom,
    String? apptTo,
    String? revenueCategory,
    bool summary = true,
  }) async {
    final url = OpWalkinEndpoints.getAllBookings(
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
        _bookingsCache[url] = decoded;
        return decoded;
      }
    } else if (response.statusCode == 304 && _bookingsCache.containsKey(url)) {
      // If 304 Not Modified is returned, serve cached response safely
      return _bookingsCache[url]!;
    }
    if (_bookingsCache.containsKey(url)) {
      return _bookingsCache[url]!;
    }
    throw Exception('Failed to load bookings: ${response.statusCode}');
  }

  /// React: POST /appointment-slots/save-invoice { bookingId, html }
  Future<String> saveInvoice({
    required String bookingId,
    required String html,
  }) async {
    final response = await _client
        .post(
          Uri.parse(OpWalkinEndpoints.saveInvoice()),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'bookingId': bookingId, 'html': html}),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        final url = (decoded['invoiceUrl']?.toString() ?? '').trim();
        if (url.isNotEmpty) return OpWalkinEndpoints.resolveInvoiceUrl(url);
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to save invoice');
    }
    throw Exception('Failed to save invoice: ${response.statusCode}');
  }

  /// React: POST /appointment-slots/send-invoice { bookingId }
  Future<void> sendInvoice({required String bookingId}) async {
    final response = await _client
        .post(
          Uri.parse(OpWalkinEndpoints.sendInvoice()),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'bookingId': bookingId}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to send invoice');
    }
    throw Exception('Failed to send invoice: ${response.statusCode}');
  }

  /// React: POST multipart /appointment-slots/upload-prescription/{id}
  Future<({String url, String uploadedAt})> uploadPrescription({
    required String bookingId,
    required List<int> fileBytes,
    required String filename,
    String remarks = '',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(OpWalkinEndpoints.uploadPrescription(bookingId)),
    );
    request.headers['Accept'] = 'application/json';
    request.fields['bookingId'] = bookingId;
    request.fields['prescriptionRemarks'] = remarks;
    request.files.add(
      http.MultipartFile.fromBytes(
        'prescription',
        fileBytes,
        filename: filename,
      ),
    );

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 90));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        final data = decoded['data'];
        final url =
            (decoded['url']?.toString() ??
                    (data is Map
                        ? data['prescriptionUrl']?.toString()
                        : null) ??
                    '')
                .trim();
        final uploadedAt =
            (data is Map ? data['prescriptionUploadedAt']?.toString() : null) ??
            DateTime.now().toIso8601String();
        return (
          url: OpWalkinEndpoints.resolveFileUrl(url),
          uploadedAt: uploadedAt,
        );
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to upload prescription');
    }
    throw Exception('Failed to upload prescription: ${response.statusCode}');
  }

  Future<void> saveVitals({
    required String bookingId,
    required String vitalsTemp,
    required String vitalsBp,
    required String vitalsPr,
    required String vitalsWeight,
    required String vitalsGlucose,
  }) async {
    final response = await _client
        .put(
          Uri.parse(OpWalkinEndpoints.saveVitals(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'vitalsTemp': vitalsTemp,
            'vitalsBp': vitalsBp,
            'vitalsPr': vitalsPr,
            'vitalsWeight': vitalsWeight,
            'vitalsGlucose': vitalsGlucose,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to save vitals');
    }
    throw Exception('Failed to save vitals: ${response.statusCode}');
  }

  Future<void> toggleActive({
    required String bookingId,
    required bool isActive,
  }) async {
    final response = await _client
        .put(
          Uri.parse(OpWalkinEndpoints.toggleActive(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'isActive': isActive}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to update status');
    }
    throw Exception('Failed to update status: ${response.statusCode}');
  }

  Future<void> deleteBooking({required String bookingId}) async {
    final response = await _client
        .delete(
          Uri.parse(OpWalkinEndpoints.deleteBooking(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to delete booking');
    }
    throw Exception('Failed to delete booking: ${response.statusCode}');
  }

  Future<List<Map<String, dynamic>>> getBookingsByPhone(String phone) async {
    final response = await _client
        .get(
          Uri.parse(OpWalkinEndpoints.getBookingsByPhone(phone)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['bookings'] is List) {
        return (decoded['bookings'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    }
    throw Exception('Failed to load patient history: ${response.statusCode}');
  }

  Future<void> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    final response = await _client
        .put(
          Uri.parse(OpWalkinEndpoints.updateBooking(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to update status');
    }
    throw Exception('Failed to update status: ${response.statusCode}');
  }

  Future<void> updateOp({
    required String bookingId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client
        .put(
          Uri.parse(OpWalkinEndpoints.updateOp(bookingId)),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return;
      }
      final msg = decoded is Map ? decoded['message']?.toString() : null;
      throw Exception(msg ?? 'Failed to update appointment');
    }
    throw Exception('Failed to update appointment: ${response.statusCode}');
  }

  Future<Map<String, dynamic>?> bookOp({
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client
        .post(
          Uri.parse(OpWalkinEndpoints.book()),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == true) {
          final booking = decoded['booking'] ?? decoded['data'] ?? decoded;
          if (booking is Map) return Map<String, dynamic>.from(booking);
          return decoded;
        }
        final msg = decoded['message']?.toString();
        throw Exception(msg ?? 'Failed to book appointment');
      }
      return null;
    }

    String? serverMsg;
    if (decoded is Map) {
      serverMsg =
          decoded['message']?.toString() ??
          decoded['error']?.toString() ??
          decoded['msg']?.toString();
    }
    debugPrint(
      'OpWalkinRemoteDataSource.bookOp failed '
      '[${response.statusCode}]: ${response.body}',
    );
    throw Exception(
      serverMsg?.trim().isNotEmpty == true
          ? serverMsg
          : 'Failed to book appointment: ${response.statusCode}',
    );
  }
}
