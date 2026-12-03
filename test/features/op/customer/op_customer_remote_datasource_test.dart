import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/customer/data/datasources/op_customer_remote_datasource.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_ui.dart';

class _RecordingClient extends http.BaseClient {
  Uri? lastUri;
  String? lastMethod;
  String? lastBody;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastUri = request.url;
    lastMethod = request.method;
    if (request is http.Request) lastBody = request.body;
    return http.StreamedResponse(
      Stream.value(
        utf8.encode(
          '{"success":true,"data":[{"_id":"1"}],'
          '"stats":{"total":1,"active":1,"inactive":0},'
          '"pagination":{"total":1}}',
        ),
      ),
      200,
      headers: const {'content-type': 'application/json'},
    );
  }
}

void main() {
  test('sends the Postman customer-referrals request parameters', () async {
    final client = _RecordingClient();
    final dataSource = OpCustomerRemoteDataSource(client: client);

    final response = await dataSource.getReferralContacts(
      type: 'customer',
      status: 'active',
    );

    expect(
      client.lastUri?.path,
      '/api/referralcontacts/getallreferralcontacts',
    );
    expect(client.lastUri?.queryParameters, {
      'type': 'customer',
      'page': '1',
      'limit': '10',
      'search': '',
      'status': 'active',
      'month': '',
      'tzOffset': '-330',
    });
    expect(response.contacts.single.json['_id'], '1');
    expect(response.stats.active, 1);
    expect(response.total, 1);
  });

  test('sends the Postman doctor-referrals request parameters', () async {
    final client = _RecordingClient();
    final dataSource = OpCustomerRemoteDataSource(client: client);

    await dataSource.getReferralContacts(type: 'doctor', status: 'active');

    expect(
      client.lastUri?.path,
      '/api/referralcontacts/getallreferralcontacts',
    );
    expect(client.lastUri?.queryParameters, {
      'type': 'doctor',
      'page': '1',
      'limit': '10',
      'search': '',
      'status': 'active',
      'month': '',
      'tzOffset': '-330',
    });
  });

  test('requests subsequent referral pages', () async {
    final client = _RecordingClient();
    final dataSource = OpCustomerRemoteDataSource(client: client);

    await dataSource.getReferralContacts(
      type: 'customer',
      page: 2,
      limit: 10,
      status: 'active',
    );

    expect(client.lastUri?.queryParameters['page'], '2');
    expect(client.lastUri?.queryParameters['limit'], '10');
  });

  test('sends the selected inactive status filter', () async {
    final client = _RecordingClient();
    final dataSource = OpCustomerRemoteDataSource(client: client);

    await dataSource.getReferralContacts(type: 'customer', status: 'inactive');

    expect(client.lastUri?.queryParameters['status'], 'inactive');
  });

  test(
    'updates a customer contact status with the supplied PUT payload',
    () async {
      final client = _RecordingClient();
      final dataSource = OpCustomerRemoteDataSource(client: client);

      await dataSource.updateReferralContactStatus(
        referralContactId: '6b017b909bb71fdab6395acc',
        status: 'inactive',
      );

      expect(client.lastMethod, 'PUT');
      expect(
        client.lastUri?.path,
        '/api/referralcontacts/updatereferralcontact/6b017b909bb71fdab6395acc',
      );
      expect(jsonDecode(client.lastBody!), {'status': 'inactive'});
    },
  );

  test('updates a customer contact with multipart form fields', () async {
    final client = _RecordingClient();
    final dataSource = OpCustomerRemoteDataSource(client: client);

    await dataSource.updateReferralContact(
      referralContactId: '6b017b909bb71fdab6395acc',
      fields: {
        'customerName': 'Rahul Updated',
        'customerPhone': '9999999999',
        'customerAddress': 'Madhapur, Hyderabad',
        'customerOrganization': 'XYZ Healthcare',
        'serviceCommission': '12',
        'serviceCommissionType': '%',
        'consultationFee': '600',
        'status': 'active',
        'referralNotes': 'Updated customer notes',
        'offers': '[]',
      },
    );

    expect(client.lastMethod, 'PUT');
    expect(
      client.lastUri?.path,
      '/api/referralcontacts/updatereferralcontact/6b017b909bb71fdab6395acc',
    );
  });

  test('maps the customer payment QR fields from the API response', () {
    final customer = OpManagedCustomerUi.fromJson({
      '_id': 'customer-1',
      'customerName': 'Julee',
      'status': 'active',
      'hasPaymentQr': true,
      'paymentQrImage': '/uploads/paymentqr/customer-1.png',
    });

    expect(customer.hasPaymentQr, isTrue);
    expect(customer.paymentQrImage, '/uploads/paymentqr/customer-1.png');
  });

  test('maps the doctor payment QR fields from the API response', () {
    final doctor = OpManagedDoctorUi.fromJson({
      '_id': 'doctor-1',
      'doctorName': 'Dr. Kumar',
      'status': 'active',
      'hasPaymentQr': true,
      'paymentQrImage': '/uploads/paymentqr/doctor-1.png',
    });

    expect(doctor.hasPaymentQr, isTrue);
    expect(doctor.paymentQrImage, '/uploads/paymentqr/doctor-1.png');
  });
}
