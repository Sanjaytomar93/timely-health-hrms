import 'package:timelay_health/features/admin/employees/data/datasources/employee_list_remote_datasource.dart';
import 'package:timelay_health/features/admin/location_management/data/datasources/location_remote_datasource.dart';
import 'package:timelay_health/features/admin/payroll/data/datasources/bulk_payroll_remote_datasource.dart';
import 'package:timelay_health/features/admin/shift/data/datasources/admin_shift_remote_datasource.dart';
import 'package:timelay_health/features/admin/shift/domain/failures/admin_shift_failure.dart';
import 'package:timelay_health/features/admin/shift/domain/repositories/admin_shift_repository.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';
import 'package:timelay_health/features/roster/data/datasources/roster_remote_datasource.dart';
import 'package:timelay_health/features/roster/data/models/work_assignment_model.dart';
import 'package:timelay_health/features/roster/domain/entities/work_assignment.dart';

class MonthWeekOffSnapshot {
  const MonthWeekOffSnapshot({
    this.weekOffDatesByEmp = const {},
    this.weekOffDaysByEmp = const {},
    this.employeesById = const {},
  });

  final Map<String, List<String>> weekOffDatesByEmp;
  final Map<String, String> weekOffDaysByEmp;
  final Map<String, Map<String, dynamic>> employeesById;
}

class AdminShiftRepositoryImpl implements AdminShiftRepository {
  AdminShiftRepositoryImpl({
    AdminShiftRemoteDataSource? remote,
    EmployeeListRemoteDataSource? employeeRemote,
    LocationRemoteDataSource? locationRemote,
    BulkPayrollRemoteDataSource? bulkPayrollRemote,
    RosterRemoteDataSource? rosterRemote,
  })  : _remote = remote ?? AdminShiftRemoteDataSource(),
        _employeeRemote = employeeRemote ?? EmployeeListRemoteDataSource(),
        _locationRemote = locationRemote ?? LocationRemoteDataSource(),
        _bulkPayrollRemote = bulkPayrollRemote ?? BulkPayrollRemoteDataSource(),
        _rosterRemote = rosterRemote ?? RosterRemoteDataSource();

  final AdminShiftRemoteDataSource _remote;
  final EmployeeListRemoteDataSource _employeeRemote;
  final LocationRemoteDataSource _locationRemote;
  final BulkPayrollRemoteDataSource _bulkPayrollRemote;
  final RosterRemoteDataSource _rosterRemote;
  Map<String, List<WorkAssignment>> _workSchedules = const {};
  List<AdminShiftDefinition>? _masterShifts = const [];
  Map<String, Map<String, dynamic>>? _employeeCache;
  List<String>? _locationCache;
  MonthWeekOffSnapshot? _weekOffCache;
  String? _weekOffCacheMonth;
  List<String>? _workTypeCache;

  bool get hasSupportCache => _employeeCache != null;

  static String monthKeyFor(DateTime month) =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  Future<Map<String, Map<String, dynamic>>> _getEmployeeMap() async {
    try {
      final list = await _employeeRemote.getEmployees();
      final map = <String, Map<String, dynamic>>{};
      for (final e in list) {
        final empId =
            (e['employeeId'] ?? e['id'] ?? '').toString().trim().toLowerCase();
        final docId = (e['_id'] ?? '').toString().trim().toLowerCase();
        if (empId.isNotEmpty) map[empId] = e;
        if (docId.isNotEmpty) map.putIfAbsent(docId, () => e);
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<List<String>> _getLocationNames() async {
    try {
      final locations = await _locationRemote.getAllLocations();
      return locations
          .where((l) => l.isActive && l.name.trim().isNotEmpty)
          .map((l) => l.name.trim())
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<MonthWeekOffSnapshot> _fetchBulkPayrollWeekOffs(
    DateTime month,
  ) async {
    try {
      final decoded = await _bulkPayrollRemote
          .getBulkPayroll(month: monthKeyFor(month))
          .timeout(const Duration(seconds: 6));
      final data = decoded['data'] is Map
          ? Map<String, dynamic>.from(decoded['data'] as Map)
          : const <String, dynamic>{};

      final datesByEmp = <String, List<String>>{};
      final rawWeekOffMap = data['weekOffDatesMap'] ?? decoded['weekOffDatesMap'];
      if (rawWeekOffMap is Map) {
        rawWeekOffMap.forEach((key, value) {
          final id = key.toString().trim().toLowerCase();
          if (id.isEmpty || value is! List) return;
          final list = value
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList();
          if (list.isNotEmpty) {
            datesByEmp[id] = list;
          }
        });
      }

      final empById = <String, Map<String, dynamic>>{};
      final daysByEmp = <String, String>{};
      final rawEmployees = data['employees'];
      if (rawEmployees is List) {
        for (final item in rawEmployees.whereType<Map>()) {
          final emp = Map<String, dynamic>.from(item);
          final empId =
              (emp['employeeId'] ?? emp['id'] ?? '').toString().trim().toLowerCase();
          if (empId.isEmpty) continue;
          empById[empId] = emp;
          final rawOff = emp['weekOffDay'] ??
              emp['weekOffDays'] ??
              emp['weekOff'] ??
              emp['weeklyOff'];
          final offStr = rawOff is List
              ? rawOff
                  .map((e) => e?.toString().trim() ?? '')
                  .where((e) => e.isNotEmpty)
                  .join(', ')
              : (rawOff ?? '').toString().trim();
          if (offStr.isNotEmpty) {
            daysByEmp[empId] = offStr;
          }
        }
      }

      final rawRecords = decoded['records'];
      if (rawRecords is List) {
        for (final r in rawRecords.whereType<Map>()) {
          final recEmp = r['employee'];
          final empId = (r['employeeId'] ??
                  (recEmp is Map ? recEmp['employeeId'] : null) ??
                  '')
              .toString()
              .trim()
              .toLowerCase();
          if (empId.isEmpty) continue;
          if (recEmp is Map) {
            empById.putIfAbsent(empId, () => Map<String, dynamic>.from(recEmp));
          }
        }
      }

      return MonthWeekOffSnapshot(
        weekOffDatesByEmp: datesByEmp,
        weekOffDaysByEmp: daysByEmp,
        employeesById: empById,
      );
    } catch (_) {
      return const MonthWeekOffSnapshot();
    }
  }

  /// Fetches `/api/shifts/my-week-off` for [employeeIds] that still lack
  /// week-off data in [month]. Safe against per-employee errors or timeouts.
  Future<MonthWeekOffSnapshot> fetchEmployeeWeekOffs({
    required List<String> employeeIds,
    required DateTime month,
  }) async {
    if (employeeIds.isEmpty) return const MonthWeekOffSnapshot();
    final key = monthKeyFor(month);
    final datesByEmp = <String, List<String>>{};
    final daysByEmp = <String, String>{};

    await Future.wait(
      employeeIds.map((empId) async {
        final trimmed = empId.trim();
        if (trimmed.isEmpty) return;
        try {
          final model = await _rosterRemote
              .getMyWeekOff(employeeId: trimmed, month: key)
              .timeout(const Duration(seconds: 6));
          final lower = trimmed.toLowerCase();
          if (model.weekOffDates.isNotEmpty) {
            datesByEmp[lower] = model.weekOffDates;
          }
          if (model.weekOffDays.isNotEmpty) {
            daysByEmp[lower] = model.weekOffDays.join(', ');
          }
        } catch (_) {}
      }),
    );

    return MonthWeekOffSnapshot(
      weekOffDatesByEmp: datesByEmp,
      weekOffDaysByEmp: daysByEmp,
    );
  }

  Future<MonthWeekOffSnapshot> fetchMonthWeekOffSnapshot(
    DateTime month, {
    List<String> fallbackEmployeeIds = const [],
  }) async {
    final bulk = await _fetchBulkPayrollWeekOffs(month);
    if (fallbackEmployeeIds.isEmpty) return bulk;

    final missing = fallbackEmployeeIds
        .where((id) {
          final lower = id.trim().toLowerCase();
          if (lower.isEmpty) return false;
          final hasDates = (bulk.weekOffDatesByEmp[lower] ?? const []).isNotEmpty;
          final hasDay = (bulk.weekOffDaysByEmp[lower] ?? '').isNotEmpty;
          return !hasDates && !hasDay;
        })
        .take(10)
        .toList();
    if (missing.isEmpty) return bulk;

    final perEmp = await fetchEmployeeWeekOffs(
      employeeIds: missing,
      month: month,
    );
    return MonthWeekOffSnapshot(
      weekOffDatesByEmp: {...bulk.weekOffDatesByEmp, ...perEmp.weekOffDatesByEmp},
      weekOffDaysByEmp: {...bulk.weekOffDaysByEmp, ...perEmp.weekOffDaysByEmp},
      employeesById: bulk.employeesById,
    );
  }

  @override
  Future<void> assignShift(Map<String, dynamic> payload) =>
      _remote.assignShift(payload);

  @override
  Future<void> createShift(Map<String, dynamic> payload) =>
      _remote.createShift(payload);

  @override
  Future<void> deleteShift(String id) => _remote.deleteShift(id);

  Future<List<String>> _getWorkTypes() async {
    try {
      final response = await _remote.getWorkspaceData();
      final data = response['data'];
      final types = data is Map ? data['workTypes'] : null;
      final rows = types is Map ? types['data'] : null;
      if (response['success'] == false || rows is! List) return const [];

      final master = data is Map ? data['masterShifts'] : null;
      final masterRows = master is Map ? master['data'] : null;
      if (masterRows is List) {
        _masterShifts = [
          for (final row in masterRows.whereType<Map>())
            AdminShiftDefinition(
              id: (row['_id'] ?? row['id'] ?? '').toString(),
              shiftType: (row['shiftType'] ?? '').toString().trim(),
              shiftName: (row['shiftName'] ?? '').toString().trim(),
              timeRange: (row['timeSlots'] is List)
                  ? (row['timeSlots'] as List)
                        .whereType<Map>()
                        .map((s) => (s['timeRange'] ?? '').toString().trim())
                        .where((e) => e.isNotEmpty)
                        .join(' • ')
                  : '',
              category: (row['shiftCategory'] ?? 'Regular').toString(),
              isBrakeShift: row['isBrakeShift'] == true,
              isActive: row['isActive'] != false,
            ),
        ]..sort((a, b) => a.shiftType.compareTo(b.shiftType));
      }

      final labels = <String, String>{};
      final schedules = <String, List<WorkAssignment>>{};
      String monthOf(String date) =>
          date.length >= 7 ? date.substring(0, 7) : '';
      for (final row in rows.whereType<Map>()) {
        final status = (row['status'] ?? 'Active').toString().trim();
        if (status.toLowerCase() != 'active') continue;
        final code = (row['workCode'] ?? '').toString().trim();
        final name = (row['workName'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        labels[code.isEmpty ? name : code] =
            code.isEmpty ? name : '$code — $name';

        final assignments = row['assignments'];
        if (assignments is! List) continue;
        for (final raw in assignments.whereType<Map>()) {
          final model = WorkAssignmentModel.fromJson({
            'workType': row,
            'assignment': raw,
          });
          if (model.status.isNotEmpty &&
              model.status.toLowerCase() != 'active') {
            continue;
          }
          final empId = model.employeeId.toLowerCase();
          if (empId.isEmpty) continue;
          schedules.putIfAbsent(empId, () => []).add(
            WorkAssignment(
              workCode: model.workCode,
              workName: model.workName,
              startMonth: monthOf(model.startDate),
              endMonth: monthOf(model.endDate),
              weeksOfMonth: model.weeksOfMonth,
              daysOfWeek: model.daysOfWeek,
            ),
          );
        }
      }
      _workSchedules = schedules;
      return labels.values.toList(growable: false);
    } on AdminShiftFailure {
      return const [];
    }
  }

  @override
  Future<AdminShiftUi> getAssignments({
    DateTime? targetMonth,
    bool preferCache = false,
  }) async {
    final activeMonth = targetMonth ?? DateTime.now();
    final monthKey = monthKeyFor(activeMonth);
    if (preferCache &&
        _employeeCache != null &&
        _weekOffCacheMonth == monthKey) {
      final raw = await _remote.getAssignments();
      return _buildUi(
        raw: raw,
        empMap: Map<String, Map<String, dynamic>>.from(_employeeCache!),
        locations: _locationCache ?? const [],
        bulk: _weekOffCache ?? const MonthWeekOffSnapshot(),
        workTypes: _workTypeCache ?? const [],
        activeMonth: activeMonth,
      );
    }

    final results = await Future.wait([
      _remote.getAssignments(),
      _getEmployeeMap(),
      _getLocationNames(),
      _fetchBulkPayrollWeekOffs(activeMonth),
      _getWorkTypes(),
    ]);
    final raw = results[0] as Map<String, dynamic>;
    final empMap = Map<String, Map<String, dynamic>>.from(
      results[1] as Map<String, Map<String, dynamic>>,
    );
    final locations = results[2] as List<String>;
    final bulk = results[3] as MonthWeekOffSnapshot;
    final workTypes = results[4] as List<String>;
    _employeeCache = empMap;
    _locationCache = locations;
    _weekOffCache = bulk;
    _weekOffCacheMonth = monthKey;
    _workTypeCache = workTypes;

    return _buildUi(
      raw: raw,
      empMap: empMap,
      locations: locations,
      bulk: bulk,
      workTypes: workTypes,
      activeMonth: activeMonth,
    );
  }

  Future<AdminShiftUi> refreshSupport({
    required Map<String, dynamic> raw,
    required DateTime targetMonth,
  }) async {
    final monthKey = monthKeyFor(targetMonth);
    final results = await Future.wait([
      _getEmployeeMap(),
      _getLocationNames(),
      _fetchBulkPayrollWeekOffs(targetMonth),
      _getWorkTypes(),
    ]);
    final empMap = Map<String, Map<String, dynamic>>.from(
      results[0] as Map<String, Map<String, dynamic>>,
    );
    final locations = results[1] as List<String>;
    final bulk = results[2] as MonthWeekOffSnapshot;
    final workTypes = results[3] as List<String>;
    _employeeCache = empMap;
    _locationCache = locations;
    _weekOffCache = bulk;
    _weekOffCacheMonth = monthKey;
    _workTypeCache = workTypes;
    return _buildUi(
      raw: raw,
      empMap: empMap,
      locations: locations,
      bulk: bulk,
      workTypes: workTypes,
      activeMonth: targetMonth,
    );
  }

  AdminShiftUi _buildUi({
    required Map<String, dynamic> raw,
    required Map<String, Map<String, dynamic>> empMap,
    required List<String> locations,
    required MonthWeekOffSnapshot bulk,
    required List<String> workTypes,
    required DateTime activeMonth,
  }) {
    final monthKey = monthKeyFor(activeMonth);
    final mergedEmployees = Map<String, Map<String, dynamic>>.from(empMap);
    for (final entry in bulk.employeesById.entries) {
      final prev = mergedEmployees[entry.key];
      if (prev == null) {
        mergedEmployees[entry.key] = entry.value;
      } else {
        final merged = Map<String, dynamic>.from(entry.value);
        prev.forEach((k, v) {
          if (v != null && v.toString().trim().isNotEmpty) {
            merged[k] = v;
          }
        });
        mergedEmployees[entry.key] = merged;
      }
    }

    final datesByEmp = Map<String, List<String>>.from(bulk.weekOffDatesByEmp);
    final daysByEmp = Map<String, String>.from(bulk.weekOffDaysByEmp);
    final ui = AdminShiftUi.fromJson(
      raw,
      employeeMap: mergedEmployees,
      extraLocations: locations,
      weekOffDatesByMonth: {monthKey: datesByEmp},
      weekOffDaysByEmployee: daysByEmp,
      workSchedulesByEmployee: _workSchedules,
      targetMonth: activeMonth,
    );

    final enrichedDaysByEmp = Map<String, String>.from(daysByEmp);
    for (final rec in ui.records) {
      final lower = rec.employeeId.trim().toLowerCase();
      if (lower.isNotEmpty &&
          rec.weekOffDay.isNotEmpty &&
          (enrichedDaysByEmp[lower] ?? '').isEmpty) {
        enrichedDaysByEmp[lower] = rec.weekOffDay;
      }
    }

    return ui.copyWith(
      weekOffDaysByEmployee: enrichedDaysByEmp,
      workTypes: workTypes,
      masterShifts: _masterShifts ?? const [],
    ).resolveForPeriod(targetMonth: activeMonth);
  }
}
