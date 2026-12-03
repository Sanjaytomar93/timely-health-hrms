import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:timelay_health/features/op/customer/data/endpoints/op_customer_endpoints.dart';
import 'package:timelay_health/features/op/customer/data/models/op_customer_bookings_response.dart';
import 'package:timelay_health/features/op/customer/data/models/op_customer_contacts_response.dart';

class OpCustomerRemoteDataSource {
  OpCustomerRemoteDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<OpCustomerContactsResponse> getReferralContacts({
    required String type,
    int page = 1,
    int limit = 10,
    String search = '',
    String status = '',
    String month = '',
  }) async {
    final url = OpCustomerEndpoints.getAllReferralContacts(
      type: type,
      page: page,
      limit: limit,
      search: search,
      status: status,
      month: month,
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
      if (decoded is Map<String, dynamic> && decoded['success'] == true) {
        return OpCustomerContactsResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpCustomerRemoteDataSource: request failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to load customer contacts: ${response.statusCode}');
  }

  Future<OpCustomerBookingsResponse> getAllReferralBookings({
    String? apptFrom,
    String? apptTo,
  }) async {
    final url = OpCustomerEndpoints.getAllReferralBookings(
      apptFrom: apptFrom,
      apptTo: apptTo,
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
        return OpCustomerBookingsResponse.fromJson(decoded);
      }
    }

    debugPrint(
      'OpCustomerRemoteDataSource: customer bookings failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(
      'Failed to load customer bookings: ${response.statusCode}',
    );
  }

  Future<void> updateCustomerPayment({
    required String bookingId,
    required String customerPaymentStatus,
    required num customerReferralPaidAmount,
    required String paymentType,
  }) async {
    await _putJson(
      OpCustomerEndpoints.updateCustomerPayment(bookingId),
      {
        'customerPaymentStatus': customerPaymentStatus,
        'customerReferralPaidAmount': customerReferralPaidAmount,
        'paymentType': paymentType,
      },
      action: 'update customer payment',
    );
  }

  Future<void> updateDoctorPayment({
    required String bookingId,
    required String doctorPaymentStatus,
    required num doctorReferralPaidAmount,
    required String paymentType,
  }) async {
    await _putJson(
      OpCustomerEndpoints.updateDoctorPayment(bookingId),
      {
        'doctorPaymentStatus': doctorPaymentStatus,
        'doctorReferralPaidAmount': doctorReferralPaidAmount,
        'paymentType': paymentType,
      },
      action: 'update doctor payment',
    );
  }

  Future<void> _putJson(
    String url,
    Map<String, dynamic> body, {
    required String action,
  }) async {
    final response = await _client
        .put(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != false) {
        return;
      }
    }

    debugPrint(
      'OpCustomerRemoteDataSource: $action failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to $action: ${response.statusCode}');
  }

  Future<void> updateReferralContactStatus({
    required String referralContactId,
    required String status,
  }) async {
    final url = OpCustomerEndpoints.updateReferralContact(referralContactId);
    final response = await _client
        .put(
          Uri.parse(url),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'status': status}),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != false) {
        return;
      }
    }

    debugPrint(
      'OpCustomerRemoteDataSource: status update failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception('Failed to update referral status: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> addReferralContact({
    required Map<String, String> fields,
    List<int>? paymentQrBytes,
    String paymentQrFilename = 'payment-qr.jpg',
  }) {
    return _sendReferralContact(
      method: 'POST',
      url: OpCustomerEndpoints.addReferralContact(),
      fields: fields,
      paymentQrBytes: paymentQrBytes,
      paymentQrFilename: paymentQrFilename,
      action: 'add',
    );
  }

  Future<Map<String, dynamic>> updateReferralContact({
    required String referralContactId,
    required Map<String, String> fields,
    List<int>? paymentQrBytes,
    String paymentQrFilename = 'payment-qr.jpg',
  }) {
    return _sendReferralContact(
      method: 'PUT',
      url: OpCustomerEndpoints.updateReferralContact(referralContactId),
      fields: fields,
      paymentQrBytes: paymentQrBytes,
      paymentQrFilename: paymentQrFilename,
      action: 'update',
    );
  }

  Future<Map<String, dynamic>> _sendReferralContact({
    required String method,
    required String url,
    required Map<String, String> fields,
    List<int>? paymentQrBytes,
    String paymentQrFilename = 'payment-qr.jpg',
    required String action,
  }) async {
    final request = http.MultipartRequest(method, Uri.parse(url));
    request.headers['Accept'] = 'application/json';
    request.fields.addAll(fields);

    if (paymentQrBytes != null && paymentQrBytes.isNotEmpty) {
      final media = _detectImageMedia(paymentQrBytes);
      request.files.add(
        http.MultipartFile.fromBytes(
          'paymentQrImage',
          paymentQrBytes,
          filename: paymentQrFilename.endsWith('.${media.extension}')
              ? paymentQrFilename
              : 'payment-qr.${media.extension}',
          contentType: media.type,
        ),
      );
    }

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) return const {};
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['success'] != false) {
        final data = decoded['data'];
        if (data is Map<String, dynamic>) return data;
        return decoded;
      }
    }

    debugPrint(
      'OpCustomerRemoteDataSource: $action referral failed [$url] -> '
      '${response.statusCode}: ${response.body}',
    );
    throw Exception(
      'Failed to $action customer contact: ${response.statusCode}',
    );
  }

  ({MediaType type, String extension}) _detectImageMedia(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return (type: MediaType('image', 'jpeg'), extension: 'jpg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return (type: MediaType('image', 'png'), extension: 'png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (type: MediaType('image', 'webp'), extension: 'webp');
    }
    return (type: MediaType('image', 'jpeg'), extension: 'jpg');
  }
}
