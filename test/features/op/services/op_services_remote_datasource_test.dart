import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/features/op/services/data/datasources/op_services_remote_datasource.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';

class _MockHttpClient extends http.BaseClient {
  _MockHttpClient({required this.handler});

  final Future<http.Response> Function(http.BaseRequest request) handler;

  Uri? lastUri;
  String? lastMethod;
  String? lastBody;
  Map<String, String>? lastHeaders;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastUri = request.url;
    lastMethod = request.method;
    lastHeaders = request.headers;
    if (request is http.Request) {
      lastBody = request.body;
    }
    final resp = await handler(request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(resp.body)),
      resp.statusCode,
      headers: resp.headers,
    );
  }
}

void main() {
  group('OpServicesRemoteDataSource', () {
    test('getAllServices fetches all services successfully', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'services': [
                {
                  '_id': 's1',
                  'name': 'General Consultation',
                  'price': 800,
                  'description': 'Consultation service',
                  'createdAt': '2026-11-28T10:00:00.000Z',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);
      final response = await dataSource.getAllServices();

      expect(client.lastMethod, 'GET');
      expect(client.lastUri?.path, '/api/services/allservices');
      expect(response.services.length, 1);
      expect(response.services.first['name'], 'General Consultation');
      expect(response.services.first['price'], 800);
    });

    test('addService sends POST with correct payload and returns data', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Service added successfully',
              'data': {
                '_id': '674abc123456789',
                'name': 'General Consultation',
                'price': 800,
                'description': 'General doctor consultation service for patients',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);
      final result = await dataSource.addService(
        name: 'General Consultation',
        price: 800,
        description: 'General doctor consultation service for patients',
      );

      expect(client.lastMethod, 'POST');
      expect(client.lastUri?.path, '/api/services/addservice');
      expect(client.lastHeaders?['content-type'], contains('application/json'));
      expect(jsonDecode(client.lastBody!), {
        'name': 'General Consultation',
        'price': 800,
        'description': 'General doctor consultation service for patients',
      });
      expect(result['_id'], '674abc123456789');
      expect(result['name'], 'General Consultation');
      expect(result['price'], 800);
    });

    test('updateService sends PUT with correct payload and returns updated data', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Service updated successfully',
              'data': {
                '_id': '674abc123456789',
                'name': 'Updated Consultation',
                'price': 900,
                'description': 'Updated description',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);
      final result = await dataSource.updateService(
        id: '674abc123456789',
        name: 'Updated Consultation',
        price: 900,
        description: 'Updated description',
      );

      expect(client.lastMethod, 'PUT');
      expect(
        client.lastUri?.path,
        '/api/services/updateservice/674abc123456789',
      );
      expect(client.lastHeaders?['content-type'], contains('application/json'));
      expect(jsonDecode(client.lastBody!), {
        'name': 'Updated Consultation',
        'price': 900,
        'description': 'Updated description',
      });
      expect(result['_id'], '674abc123456789');
      expect(result['name'], 'Updated Consultation');
      expect(result['price'], 900);
    });

    test('deleteService sends DELETE to correct endpoint', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Service deleted successfully',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);
      await dataSource.deleteService('674abc123456789');

      expect(client.lastMethod, 'DELETE');
      expect(
        client.lastUri?.path,
        '/api/services/deleteservice/674abc123456789',
      );
    });

    test('addService throws custom exception message on failure response', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Service with this name already exists',
            }),
            400,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);

      expect(
        () => dataSource.addService(name: 'Duplicate', price: 100),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Service with this name already exists'),
          ),
        ),
      );
    });

    test('deleteService throws custom exception message on error', () async {
      late _MockHttpClient client;
      client = _MockHttpClient(
        handler: (req) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Service not found',
            }),
            404,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final dataSource = OpServicesRemoteDataSource(client: client);

      expect(
        () => dataSource.deleteService('invalid_id'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Service not found'),
          ),
        ),
      );
    });
  });

  group('OpServiceUi model', () {
    test('parses from direct JSON and nested data JSON', () {
      final direct = OpServiceUi.fromJson({
        '_id': 's1',
        'name': 'Consultation',
        'price': 500,
        'description': 'General consultation',
      });

      expect(direct.id, 's1');
      expect(direct.name, 'Consultation');
      expect(direct.price, 500);
      expect(direct.priceLabel, '₹ 500');

      final nested = OpServiceUi.fromJson({
        'success': true,
        'data': {
          '_id': 's2',
          'name': 'ECG',
          'price': '300',
          'description': 'Heart check',
        },
      });

      expect(nested.id, 's2');
      expect(nested.name, 'ECG');
      expect(nested.price, 300);
      expect(nested.description, 'Heart check');
    });
  });
}
