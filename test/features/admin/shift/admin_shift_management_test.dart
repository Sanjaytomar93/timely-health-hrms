import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timelay_health/features/admin/shift/domain/repositories/admin_shift_repository.dart';
import 'package:timelay_health/features/admin/shift/presentation/bloc/admin_shift_cubit.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';
import 'package:timelay_health/features/admin/shift/presentation/screens/admin_shift_management_screen.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_calendar_and_distribution.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_header_and_kpis.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_overview_card.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_quick_assignment_card.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_roster_card.dart';

class _FakeAdminShiftRepository implements AdminShiftRepository {
  _FakeAdminShiftRepository(this.ui);

  final AdminShiftUi ui;

  @override
  Future<AdminShiftUi> getAssignments() async => ui;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final sampleJson = <String, dynamic>{
    'stats': {
      'totalEmployees': 5,
      'activeShifts': 3,
      'assignedShifts': 4,
      'onShiftToday': 4,
    },
    'data': [
      {
        '_id': '1',
        'shiftType': 'A',
        'shiftName': 'Afternoon',
        'isActive': true,
        'employeeAssignment': {
          'employeeId': 'TH001',
          'employeeName': 'G NARESH KUMAR',
          'selectedTimeRange': '01:00 PM - 07:00 PM',
          'workAssignment': 'Pharmacy',
        },
      },
      {
        '_id': '2',
        'shiftType': 'E',
        'shiftName': 'Brake Shift',
        'isActive': true,
        'isBrakeShift': true,
        'employeeAssignment': {
          'employeeId': 'TH005',
          'employeeName': 'Dara Gowthami',
          'selectedTimeRange': '07:00 AM - 01:30 PM - 05:00 PM - 09:30 PM',
          'fromDate': '2026-11-01T00:00:00.000Z',
          'toDate': '2026-11-30T00:00:00.000Z',
          'monthlySchedules': [],
          'rangeSchedules': [
            {
              'fromDate': '2026-11-01',
              'toDate': '2026-11-30',
              'shiftType': 'E',
              'shiftName': 'Brake Shift',
              'selectedTimeRange': '07:00 AM - 01:30 PM - 05:00 PM - 09:30 PM',
              'isBrakeShift': true,
            },
          ],
          'weekOffDay': 'Sunday',
        },
      },
      {
        '_id': '3',
        'shiftType': 'M',
        'shiftName': 'Morning Shift',
        'isActive': true,
        'employeeAssignment': {
          'employeeId': 'TH006',
          'employeeName': 'K Akhil Kumar',
          'selectedTimeRange': '07:00 AM - 05:00 PM',
          'assignedLocations': ['Reception', 'Lab'],
        },
      },
      {
        '_id': '4',
        'shiftType': 'G',
        'shiftName': 'General Day Shift',
        'isActive': true,
        'employeeAssignment': {
          'employeeId': 'TH012',
          'employeeName': 'KARDAM KUMAR',
          'selectedTimeRange': '10:00 AM - 07:00 PM',
          'weekOffDay': 'Sunday',
        },
      },
      {
        '_id': '5',
        'shiftType': 'B',
        'shiftName': 'Brake Shift',
        'isActive': true,
        'isBrakeShift': true,
        'timeSlots': [
          {'timeRange': '07:00 AM - 01:30 PM'},
          {'timeRange': '05:00 PM - 09:30 PM'},
        ],
        'employeeAssignment': {
          'employeeId': 'TH099',
          'employeeName': 'Unassigned Staff Member',
          'selectedTimeRange': '',
        },
      },
    ],
  };

  final employeeMap = <String, Map<String, dynamic>>{
    'th001': {
      'employeeId': 'TH001',
      'name': 'G NARESH KUMAR',
      'department': 'Consultant',
      'role': 'Phlebotomist',
    },
    'th005': {
      'employeeId': 'TH005',
      'name': 'Dara Gowthami',
      'department': 'Nursing',
      'role': 'Phlebotomist',
    },
    'th099': {
      'employeeId': 'TH099',
      'name': 'Unassigned Staff Member',
      'department': 'Nursing',
      'role': 'Staff',
    },
  };

  test('AdminShiftUi.fromJson resolves expired Nov range schedule as Unassigned in Dec', () {
    final decUi = AdminShiftUi.fromJson(
      sampleJson,
      employeeMap: employeeMap,
      targetMonth: DateTime(2026, 12),
    );

    expect(decUi.records.length, 5);
    expect(decUi.stats.totalEmployees, 5);
    expect(decUi.stats.activeShifts, 3);
    expect(decUi.stats.assignedShifts, 4);
    expect(decUi.stats.onShiftToday, 4);

    final first = decUi.records[0];
    expect(first.isAssigned, isTrue);
    expect(first.workAssignment, 'Pharmacy');
    expect(first.weekOffDay, '');
    expect(first.timeRange, '01:00 PM - 07:00 PM');
    expect(first.assignedPeriodLabel, '');

    final daraDec = decUi.records[1];
    expect(daraDec.isAssigned, isFalse);
    expect(daraDec.isBrakeShift, isFalse);
    expect(daraDec.shiftName, 'Unassigned');
    expect(daraDec.timeRange, 'Not assigned');
    expect(daraDec.weekOffDay, 'Sunday');

    final novUi = decUi.resolveForPeriod(targetMonth: DateTime(2026, 11));
    final daraNov = novUi.records[1];
    expect(daraNov.isAssigned, isTrue);
    expect(daraNov.isBrakeShift, isTrue);
    expect(daraNov.shiftName, 'Brake Shift');
    expect(daraNov.timeRange, '07:00 AM - 01:30 PM - 05:00 PM - 09:30 PM');

    final multiLoc = decUi.records[2];
    expect(multiLoc.workAssignment, 'Reception');
    expect(multiLoc.extraAssignmentsCount, 1);

    final unassignedBrake = decUi.records[4];
    expect(unassignedBrake.isAssigned, isFalse);
    expect(unassignedBrake.isBrakeShift, isFalse);
    expect(unassignedBrake.shiftName, 'Unassigned');
    expect(unassignedBrake.timeRange, 'Not assigned');
  });

  test('AdminShiftCubit supports createShift, assignShift, updateAssignment, and unassignEmployee', () async {
    final initialUi = AdminShiftUi.fromJson(sampleJson, employeeMap: employeeMap);
    final cubit = AdminShiftCubit(
      repository: _FakeAdminShiftRepository(initialUi),
    );
    await cubit.load();

    cubit.createShift(
      const AdminShiftDefinition(
        id: 'custom-1',
        shiftType: 'N',
        shiftName: 'Night Shift',
        timeRange: '09:00 PM - 06:00 AM',
      ),
    );
    expect(cubit.state.ui.stats.activeShifts, 4);
    expect(
      cubit.state.ui.availableShifts.any((s) => s.shiftName == 'Night Shift'),
      isTrue,
    );

    cubit.unassignEmployee('1');
    expect(cubit.state.ui.stats.assignedShifts, 3);

    cubit.assignShift(
      employeeId: 'TH001',
      shift: const AdminShiftDefinition(
        id: 'custom-1',
        shiftType: 'N',
        shiftName: 'Night Shift',
        timeRange: '09:00 PM - 06:00 AM',
      ),
      periodLabel: 'Dec 2026',
      workAssignment: 'OPD',
      weekOffDay: 'Monday',
    );
    expect(cubit.state.ui.stats.assignedShifts, 4);
    final updated = cubit.state.ui.records.firstWhere((e) => e.id == '1');
    expect(updated.shiftName, 'Night Shift');
    expect(updated.workAssignment, 'OPD');
    expect(updated.weekOffDay, 'Monday');

    await cubit.close();
  });

  testWidgets('Shift Management widgets render cleanly without overflow on 360px screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ui = AdminShiftUi.fromJson(sampleJson, employeeMap: employeeMap);
    final searchCtrl = TextEditingController();
    addTearDown(searchCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                ShiftActionHeaderButtons(onAssignTap: () {}, onCreateTap: () {}),
                const SizedBox(height: 10),
                ShiftSearchField(controller: searchCtrl, onChanged: (_) {}),
                const SizedBox(height: 8),
                ShiftFilterPillsRow(
                  deptLabel: 'All Departments',
                  roleLabel: 'All Designations',
                  shiftLabel: 'All Shifts',
                  onDeptTap: () {},
                  onRoleTap: () {},
                  onShiftTap: () {},
                  onDeptClear: () {},
                  onRoleClear: () {},
                  onShiftClear: () {},
                ),
                const SizedBox(height: 10),
                ShiftKpiGrid(stats: ui.stats),
                const SizedBox(height: 10),
                ShiftQuickAssignmentCard(
                  employees: ui.allEmployees,
                  shifts: ui.availableShifts,
                  workAssignments: ui.workAssignments,
                  selectedMonth: DateTime(2026, 12),
                  highlighted: false,
                  onAssign: ({
                    required String employeeId,
                    required AdminShiftDefinition shift,
                    required String periodLabel,
                    required String workAssignment,
                    required String weekOffDay,
                  }) {},
                ),
                const SizedBox(height: 10),
                ShiftOverviewCard(records: ui.records),
                const SizedBox(height: 10),
                ShiftViewTabsAndPeriodBar(
                  activeTab: ShiftManagementTab.schedule,
                  onTabChanged: (_) {},
                  periodLabel: 'December 2026',
                  isMonthly: true,
                  onModeChanged: (_) {},
                  onPrevPeriod: () {},
                  onNextPeriod: () {},
                ),
                const SizedBox(height: 10),
                for (final item in ui.records) ...[
                  ShiftRosterCard(
                    item: item,
                    onEditTap: () {},
                    onMoreTap: () {},
                  ),
                  const SizedBox(height: 8),
                ],
                ShiftCalendarSection(
                  month: DateTime(2026, 12),
                  records: ui.records,
                ),
                const SizedBox(height: 10),
                ShiftDistributionSection(records: ui.records),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOTAL EMPLOYEES'), findsOneWidget);
    expect(find.text('ACTIVE SHIFTS'), findsOneWidget);
    expect(find.text('ASSIGNED SHIFTS'), findsOneWidget);
    expect(find.text('ON SHIFT TODAY'), findsOneWidget);
    expect(find.text('Quick Assignment'), findsOneWidget);
    expect(find.text('Shift Overview'), findsOneWidget);
    expect(find.text('Shift Timing'), findsWidgets);
    expect(find.text('Unassigned'), findsWidgets);
  });

  testWidgets('AdminShiftManagementScreen keeps existing topbar/bottom nav and switches tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ui = AdminShiftUi.fromJson(sampleJson, employeeMap: employeeMap);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminShiftManagementScreen(
          repository: _FakeAdminShiftRepository(ui),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shift Management'), findsOneWidget);
    expect(find.text('Monitoring & Schedules'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);

    expect(find.text('TOTAL EMPLOYEES'), findsOneWidget);
    expect(find.text('ACTIVE SHIFTS'), findsOneWidget);
    expect(find.text('ASSIGNED SHIFTS'), findsOneWidget);
    expect(find.text('ON SHIFT TODAY'), findsOneWidget);
    expect(find.text('Quick Assignment'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Shift Distribution'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Staff Roster'), findsOneWidget);

    await tester.tap(find.text('Shift Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('W/O (Week Off)'), findsOneWidget);
    expect(find.text('Shift / Work Code'), findsOneWidget);

    await tester.tap(find.text('Shift Distribution'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 Staff (20%)'), findsWidgets);
  });
}
