import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timelay_health/features/admin/shift/data/repositories_impl/admin_shift_repository_impl.dart';
import 'package:timelay_health/features/admin/shift/domain/failures/admin_shift_failure.dart';
import 'package:timelay_health/features/admin/shift/domain/repositories/admin_shift_repository.dart';
import 'package:timelay_health/features/admin/shift/presentation/bloc/admin_shift_state.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

class AdminShiftCubit extends Cubit<AdminShiftState> {
  AdminShiftCubit({AdminShiftRepository? repository})
      : _repository = repository ?? AdminShiftRepositoryImpl(),
        super(const AdminShiftInitial());

  final AdminShiftRepository _repository;
  DateTime _activeMonth = DateTime(DateTime.now().year, DateTime.now().month);
  int? _activeWeek;

  Future<void> load({
    bool isRefresh = false,
    DateTime? targetMonth,
    int? targetWeek,
  }) async {
    if (!isRefresh && state is AdminShiftLoading) return;

    final month = targetMonth ?? DateTime.now();
    _activeMonth = DateTime(month.year, month.month);
    _activeWeek = targetWeek;

    emit(AdminShiftLoading(ui: isRefresh ? state.ui : AdminShiftUi.empty));

    try {
      final repo = _repository;
      var ui = repo is AdminShiftRepositoryImpl
          ? await repo.getAssignments(targetMonth: _activeMonth)
          : await repo.getAssignments();
      ui = ui.resolveForPeriod(
        targetMonth: _activeMonth,
        targetWeek: _activeWeek,
      );
      if (isClosed) return;
      emit(AdminShiftLoaded(ui: ui));
      _hydrateRemainingWeekOffs(month: _activeMonth, week: _activeWeek);
    } catch (e) {
      if (isClosed) return;
      final msg = e is AdminShiftFailure
          ? e.message
          : 'Failed to load shift assignments. Please try again.';
      emit(AdminShiftFailureState(ui: state.ui, message: msg));
    }
  }

  void selectPeriod({
    required DateTime targetMonth,
    int? targetWeek,
  }) {
    final normalizedMonth = DateTime(targetMonth.year, targetMonth.month);
    _activeMonth = normalizedMonth;
    _activeWeek = targetWeek;
    final ui = state.ui;
    if (ui.rawJson.isEmpty) return;
    emit(
      AdminShiftLoaded(
        ui: ui.resolveForPeriod(
          targetMonth: normalizedMonth,
          targetWeek: targetWeek,
        ),
      ),
    );
    _fetchWeekOffsForMonthIfNeeded(month: normalizedMonth, week: targetWeek);
  }

  Future<void> _fetchWeekOffsForMonthIfNeeded({
    required DateTime month,
    int? week,
  }) async {
    final repo = _repository;
    if (repo is! AdminShiftRepositoryImpl) return;
    final key = AdminShiftRepositoryImpl.monthKeyFor(month);
    if (state.ui.weekOffDatesByMonth.containsKey(key)) {
      _hydrateRemainingWeekOffs(month: month, week: week);
      return;
    }

    final fallbackIds = state.ui.records
        .map((r) => r.employeeId.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    final snapshot = await repo.fetchMonthWeekOffSnapshot(
      month,
      fallbackEmployeeIds: fallbackIds,
    );
    if (isClosed || _activeMonth != month) return;

    if (snapshot.weekOffDatesByEmp.isNotEmpty ||
        snapshot.weekOffDaysByEmp.isNotEmpty) {
      _mergeWeekOffSnapshot(month: month, week: week, snapshot: snapshot);
    }
    _hydrateRemainingWeekOffs(month: month, week: week);
  }

  Future<void> _hydrateRemainingWeekOffs({
    required DateTime month,
    int? week,
  }) async {
    final repo = _repository;
    if (repo is! AdminShiftRepositoryImpl) return;

    final missing = state.ui.records
        .where(
          (r) =>
              r.employeeId.trim().isNotEmpty &&
              r.weekOffDay.isEmpty &&
              r.weekOffMonthDays.isEmpty,
        )
        .map((r) => r.employeeId.trim())
        .toSet()
        .toList();
    if (missing.isEmpty) return;

    const batchSize = 8;
    for (var i = 0; i < missing.length; i += batchSize) {
      if (isClosed || _activeMonth != month) return;
      final batch = missing.sublist(
        i,
        (i + batchSize).clamp(0, missing.length),
      );
      final snapshot = await repo.fetchEmployeeWeekOffs(
        employeeIds: batch,
        month: month,
      );
      if (isClosed || _activeMonth != month) return;
      if (snapshot.weekOffDatesByEmp.isNotEmpty ||
          snapshot.weekOffDaysByEmp.isNotEmpty) {
        _mergeWeekOffSnapshot(month: month, week: week, snapshot: snapshot);
      }
    }
  }

  void _mergeWeekOffSnapshot({
    required DateTime month,
    int? week,
    required MonthWeekOffSnapshot snapshot,
  }) {
    final ui = state.ui;
    if (ui.rawJson.isEmpty) return;
    final key = AdminShiftRepositoryImpl.monthKeyFor(month);
    final updatedDatesByMonth = Map<String, Map<String, List<String>>>.from(
      ui.weekOffDatesByMonth,
    );
    updatedDatesByMonth[key] = {
      ...?updatedDatesByMonth[key],
      ...snapshot.weekOffDatesByEmp,
    };
    final updatedDaysByEmp = Map<String, String>.from(
      ui.weekOffDaysByEmployee,
    )..addAll(snapshot.weekOffDaysByEmp);

    final nextUi = ui
        .copyWith(
          weekOffDatesByMonth: updatedDatesByMonth,
          weekOffDaysByEmployee: updatedDaysByEmp,
        )
        .resolveForPeriod(targetMonth: month, targetWeek: week);

    final enrichedDays = Map<String, String>.from(nextUi.weekOffDaysByEmployee);
    for (final rec in nextUi.records) {
      final lower = rec.employeeId.trim().toLowerCase();
      if (lower.isNotEmpty &&
          rec.weekOffDay.isNotEmpty &&
          (enrichedDays[lower] ?? '').isEmpty) {
        enrichedDays[lower] = rec.weekOffDay;
      }
    }

    emit(
      AdminShiftLoaded(
        ui: nextUi.copyWith(weekOffDaysByEmployee: enrichedDays),
      ),
    );
  }

  void assignShift({
    required String employeeId,
    required AdminShiftDefinition shift,
    required String periodLabel,
    String workAssignment = '',
    String weekOffDay = '',
  }) {
    final ui = state.ui;
    final records = List<AdminShiftEmployeeItem>.from(ui.records);
    final idx = records.indexWhere(
      (r) => r.employeeId.toLowerCase() == employeeId.toLowerCase(),
    );

    final shiftCode = shift.shiftType.isNotEmpty
        ? 'Shift ${shift.shiftType}'
        : 'Shift';

    if (idx >= 0) {
      final existing = records[idx];
      final weekOffChanged =
          weekOffDay.isNotEmpty && weekOffDay != existing.weekOffDay;
      records[idx] = existing.copyWith(
        shiftCode: shiftCode,
        shiftName: shift.shiftName,
        shiftMessage: shift.shiftName,
        timeRange: shift.timeRange,
        shiftCategory: shift.category,
        isBrakeShift: shift.isBrakeShift,
        workAssignment:
            workAssignment.isNotEmpty ? workAssignment : existing.workAssignment,
        weekOffDay: weekOffDay.isNotEmpty ? weekOffDay : existing.weekOffDay,
        weekOffMonthDays:
            weekOffChanged ? const {} : existing.weekOffMonthDays,
        assignedPeriodLabel: periodLabel,
        isAssigned: true,
        isLive: true,
      );
    } else {
      final emp = ui.allEmployees.firstWhere(
        (e) => e.employeeId.toLowerCase() == employeeId.toLowerCase(),
        orElse: () => AdminShiftEmployeeOption(
          employeeId: employeeId,
          name: employeeId,
          department: 'General',
          designation: 'Staff',
        ),
      );
      final pastel = AdminShiftEmployeeItem.pastelAvatarFor(emp.employeeId);
      final badge = AdminShiftEmployeeItem.shiftBadgeFor(shift.shiftName);
      records.insert(
        0,
        AdminShiftEmployeeItem(
          id: 'assign-${emp.employeeId}',
          employeeId: emp.employeeId,
          name: emp.name,
          initials: AdminShiftEmployeeItem.computeInitials(emp.name),
          designation: emp.designation,
          shiftCode: shiftCode,
          shiftName: shift.shiftName,
          shiftMessage: shift.shiftName,
          timeRange: shift.timeRange,
          avatarColor: AdminShiftEmployeeItem.colorFor(emp.employeeId),
          avatarBg: pastel.$1,
          avatarFg: pastel.$2,
          shiftBadgeBg: badge.$1,
          shiftBadgeText: badge.$2,
          department: emp.department,
          isLive: emp.isActive,
          shiftCategory: shift.category,
          isBrakeShift: shift.isBrakeShift,
          workAssignment: workAssignment,
          weekOffDay: weekOffDay,
          assignedPeriodLabel: periodLabel,
          isAssigned: true,
        ),
      );
    }

    _emitUpdated(ui: ui, records: records);
  }

  void updateAssignment({
    required String id,
    required String shiftName,
    required String shiftCode,
    required String timeRange,
    required bool isBrakeShift,
    required String workAssignment,
    required String weekOffDay,
    required bool isLive,
    required String periodLabel,
  }) {
    final ui = state.ui;
    final records = List<AdminShiftEmployeeItem>.from(ui.records);
    final idx = records.indexWhere((r) => r.id == id);
    if (idx < 0) return;

    final existing = records[idx];
    final weekOffChanged = weekOffDay != existing.weekOffDay;
    records[idx] = existing.copyWith(
      shiftName: shiftName,
      shiftCode: shiftCode,
      shiftMessage: shiftName,
      timeRange: timeRange,
      isBrakeShift: isBrakeShift,
      workAssignment: workAssignment,
      weekOffDay: weekOffDay,
      weekOffMonthDays: weekOffChanged ? const {} : existing.weekOffMonthDays,
      isLive: isLive,
      assignedPeriodLabel: periodLabel,
      isAssigned: true,
    );

    _emitUpdated(ui: ui, records: records);
  }

  void unassignEmployee(String id) {
    final ui = state.ui;
    final records = List<AdminShiftEmployeeItem>.from(ui.records);
    final idx = records.indexWhere((r) => r.id == id);
    if (idx < 0) return;

    records[idx] = records[idx].copyWith(
      shiftName: 'Unassigned',
      shiftCode: 'Unassigned',
      shiftMessage: 'Unassigned',
      timeRange: 'Not assigned',
      isBrakeShift: false,
      isAssigned: false,
    );

    _emitUpdated(ui: ui, records: records);
  }

  void createShift(AdminShiftDefinition shift) {
    final ui = state.ui;
    final exists = ui.availableShifts.any(
      (s) => s.shiftName.toLowerCase() == shift.shiftName.toLowerCase(),
    );
    final updatedShifts = exists
        ? ui.availableShifts
            .map(
              (s) => s.shiftName.toLowerCase() == shift.shiftName.toLowerCase()
                  ? shift
                  : s,
            )
            .toList()
        : [shift, ...ui.availableShifts];

    final nextActiveCount = exists
        ? ui.stats.activeShifts
        : (ui.stats.activeShifts + 1);

    emit(
      AdminShiftLoaded(
        ui: ui.copyWith(
          availableShifts: updatedShifts,
          stats: ui.stats.copyWith(activeShifts: nextActiveCount),
        ),
      ),
    );
  }

  void _emitUpdated({
    required AdminShiftUi ui,
    required List<AdminShiftEmployeeItem> records,
  }) {
    final assigned = records.where((r) => r.isAssigned).length;
    final total = ui.stats.totalEmployees > records.length
        ? ui.stats.totalEmployees
        : records.length;
    final unassigned = (total - assigned).clamp(0, total);
    final nextStats = ui.stats.copyWith(
      totalEmployees: total,
      assignedShifts: assigned,
      unassignedEmployees: unassigned,
      onShiftToday: records.where((r) => r.isLive && r.isAssigned).length,
    );

    final workSet = {...ui.workAssignments};
    for (final r in records) {
      if (r.workAssignment.trim().isNotEmpty) {
        workSet.add(r.workAssignment.trim());
      }
    }

    emit(
      AdminShiftLoaded(
        ui: ui.copyWith(
          records: records,
          stats: nextStats,
          workAssignments: workSet.toList()..sort(),
        ),
      ),
    );
  }
}
