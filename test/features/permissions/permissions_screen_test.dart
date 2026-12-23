import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/auth/domain/entities/employee.dart';
import 'package:timelay_health/features/permissions/data/datasources/permission_remote_datasource.dart';
import 'package:timelay_health/features/permissions/presentation/screens/permissions_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDown(() {
    AuthSession.currentEmployee = null;
  });

  testWidgets(
    'PermissionsScreen shows Approved by Admin and Rejected by Admin on decision cards',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      AuthSession.currentEmployee = const Employee(
        id: '1',
        name: 'Test Employee',
        email: 'test@example.com',
        role: 'Nurse',
        department: 'Nursing',
        employeeId: 'TH001',
      );

      final now = DateTime.now();
      final createdAt = DateTime(now.year, now.month, now.day, 10, 0);
      final startTime = DateTime(now.year, now.month, now.day, 11, 0);
      final endTime = DateTime(now.year, now.month, now.day, 11, 30);

      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'data': [
              {
                '_id': 'p1',
                'employeeId': 'TH001',
                'employeeName': 'Test Employee',
                'reason': 'Medical visit',
                'duration': 30,
                'status': 'APPROVED',
                'createdAt': createdAt.toIso8601String(),
                'startTime': startTime.toIso8601String(),
                'endTime': endTime.toIso8601String(),
              },
              {
                '_id': 'p2',
                'employeeId': 'TH001',
                'employeeName': 'Test Employee',
                'reason': 'Personal work',
                'duration': 45,
                'status': 'REJECTED',
                'createdAt': createdAt.toIso8601String(),
                'startTime': startTime.toIso8601String(),
                'endTime': endTime.toIso8601String(),
              },
              {
                '_id': 'p3',
                'employeeId': 'TH001',
                'employeeName': 'Test Employee',
                'reason': 'Bank errand',
                'duration': 15,
                'status': 'PENDING',
                'createdAt': createdAt.toIso8601String(),
              },
            ],
          }),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: PermissionsScreen(
            dataSource: PermissionRemoteDataSource(client: client),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Medical visit'), findsOneWidget);
      expect(find.text('Approved by Admin'), findsOneWidget);
      expect(find.text('11:00 am - 11:30 am'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Rejected by Admin'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Personal work'), findsOneWidget);
      expect(find.text('Rejected by Admin'), findsOneWidget);

      final rejectedText = tester.widget<Text>(find.text('Rejected by Admin'));
      expect(rejectedText.style?.color, const Color(0xFFBD4B08));

      await tester.scrollUntilVisible(
        find.text('Bank errand'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bank errand'), findsOneWidget);
      expect(find.text('Approved by Admin'), findsOneWidget);
      expect(find.text('Rejected by Admin'), findsOneWidget);
      expect(find.text('11:00 am - 11:30 am'), findsOneWidget);
    },
  );
}
