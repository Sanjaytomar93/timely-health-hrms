import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/employees/domain/repositories/employee_list_repository.dart';
import 'package:timelay_health/features/admin/employees/presentation/models/employee_list_ui.dart';
import 'package:timelay_health/features/admin/employees/presentation/screens/employee_list_screen.dart';

class _FakeEmployeeListRepository implements EmployeeListRepository {
  _FakeEmployeeListRepository(this.ui);

  final EmployeeListUi ui;

  @override
  Future<EmployeeListUi> getEmployees() async => ui;
}

class _PendingEmployeeListRepository implements EmployeeListRepository {
  final Completer<EmployeeListUi> completer = Completer<EmployeeListUi>();

  @override
  Future<EmployeeListUi> getEmployees() => completer.future;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final sampleUi = EmployeeListUi(
    stats: const EmployeeListStats(
      total: 124,
      active: 108,
      inactive: 16,
      departments: 9,
      workLocations: 5,
    ),
    employees: const [
      EmployeeListItem(
        name: 'Aarav Sharma',
        employeeId: 'TH001',
        status: 'ACTIVE',
        role: 'Nurse',
        department: 'Clinical',
        phone: '9876543210',
        salary: '₹35,000',
        shiftOff: 'Sunday',
        joiningDate: '12 Jan 2024',
        location: 'Main Clinic',
        trackingId: 'TRK001',
        avatarColor: Color(0xFF26204A),
      ),
      EmployeeListItem(
        name: 'Priya Nair',
        employeeId: 'TH002',
        status: 'ACTIVE',
        role: 'Doctor',
        department: 'OPD',
        phone: '9876543211',
        salary: '₹75,000',
        shiftOff: 'Sunday',
        joiningDate: '04 Mar 2023',
        location: 'Branch 2',
        trackingId: 'TRK002',
        avatarColor: Color(0xFF4B4285),
      ),
      EmployeeListItem(
        name: 'Rohit Verma',
        employeeId: 'TH003',
        status: 'INACTIVE',
        role: 'Pharmacist',
        department: 'Pharmacy',
        phone: '9876543212',
        salary: '₹28,000',
        shiftOff: 'Monday',
        joiningDate: '18 Jul 2022',
        location: 'Main Clinic',
        trackingId: 'TRK003',
        avatarColor: Color(0xFF059669),
      ),
    ],
  );

  for (final width in [390.0, 412.0]) {
    testWidgets(
      'EmployeeListScreen renders Digital Leads style stats with original labels and filters at width $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: EmployeeListScreen(
              repository: _FakeEmployeeListRepository(sampleUi),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('TOTAL EMPLOYEES'), findsOneWidget);
        expect(find.text('124'), findsOneWidget);
        expect(find.text('all registered staff'), findsOneWidget);

        expect(find.text('ACTIVE EMPLOYEES'), findsOneWidget);
        expect(find.text('108'), findsOneWidget);
        expect(find.text('currently working'), findsOneWidget);

        expect(find.text('INACTIVE EMPLOYEES'), findsOneWidget);
        expect(find.text('16'), findsOneWidget);
        expect(find.text('hidden from reports'), findsOneWidget);

        expect(find.text('DEPARTMENTS'), findsOneWidget);
        expect(find.text('9'), findsOneWidget);
        expect(find.text('unique dept. units'), findsOneWidget);

        expect(find.text('WORK LOCATIONS'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('assigned office sites'), findsOneWidget);

        final activeCardRect = tester.getRect(
          find.ancestor(
            of: find.text('ACTIVE EMPLOYEES'),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(activeCardRect.height, lessThanOrEqualTo(85.0));

        final activeValueRect = tester.getRect(find.text('108'));
        final activeSubRect = tester.getRect(find.text('currently working'));
        expect(activeValueRect.left - activeCardRect.left, closeTo(21.0, 2.0));
        expect(activeSubRect.left - activeValueRect.right, closeTo(6.0, 1.0));

        expect(find.text('SHOWING 3 RECORDS'), findsOneWidget);

        await tester.tap(find.text('ACTIVE EMPLOYEES'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 2 RECORDS'), findsOneWidget);

        await tester.tap(find.text('ACTIVE EMPLOYEES'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 3 RECORDS'), findsOneWidget);

        await tester.tap(find.text('INACTIVE EMPLOYEES'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 1 RECORDS'), findsOneWidget);

        await tester.tap(find.text('TOTAL EMPLOYEES'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 3 RECORDS'), findsOneWidget);

        await tester.tap(find.text('DEPARTMENTS'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 3 RECORDS'), findsOneWidget);

        await tester.tap(find.text('WORK LOCATIONS'));
        await tester.pumpAndSettle();
        expect(find.text('SHOWING 3 RECORDS'), findsOneWidget);
      },
    );
  }

  testWidgets('EmployeeListScreen renders EmployeeListShimmer while loading', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pendingRepo = _PendingEmployeeListRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: EmployeeListScreen(repository: pendingRepo),
      ),
    );
    await tester.pump();

    expect(find.byType(EmployeeListShimmer), findsOneWidget);

    pendingRepo.completer.complete(sampleUi);
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeListShimmer), findsNothing);
    expect(find.text('TOTAL EMPLOYEES'), findsOneWidget);
  });
}
