import 'dart:convert';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timelay_health/core/utils/time_format.dart';
import 'package:timelay_health/features/attendance/data/repositories_impl/attendance_repository_impl.dart';
import 'package:timelay_health/features/attendance/domain/entities/ot_claim_params.dart';
import 'package:timelay_health/features/attendance/domain/failures/attendance_failure.dart';
import 'package:timelay_health/features/attendance/domain/usecases/claim_ot_usecase.dart';
import 'package:timelay_health/features/attendance/domain/usecases/get_my_attendance_usecase.dart';
import 'package:timelay_health/features/attendance/domain/usecases/get_my_shift_usecase.dart';
import 'package:timelay_health/features/attendance/presentation/bloc/attendance_state.dart';
import 'package:timelay_health/features/attendance/presentation/mappers/attendance_ui_mapper.dart';
import 'package:timelay_health/features/attendance/presentation/models/attendance_record_ui_model.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit({
    GetMyAttendanceUseCase? getMyAttendanceUseCase,
    GetMyShiftUseCase? getMyShiftUseCase,
    ClaimOtUseCase? claimOtUseCase,
  }) : _getMyAttendance =
           getMyAttendanceUseCase ??
           GetMyAttendanceUseCase(AttendanceRepositoryImpl()),
       _getMyShift =
           getMyShiftUseCase ?? GetMyShiftUseCase(AttendanceRepositoryImpl()),
       _claimOt = claimOtUseCase ?? ClaimOtUseCase(AttendanceRepositoryImpl()),
       super(AttendanceInitial());

  final GetMyAttendanceUseCase _getMyAttendance;
  final GetMyShiftUseCase _getMyShift;
  final ClaimOtUseCase _claimOt;

  static const int pageSize = 10;

  List<AttendanceRecordUiModel> _allRecords = const [];
  List<AttendanceRecordUiModel> _filteredRecords = const [];
  int _visibleCount = pageSize;
  bool _loadingMore = false;
  AttendanceStatsUiModel _stats = AttendanceStatsUiModel.empty;
  AttendanceFilter _filter = AttendanceFilter.currentMonth();
  String _shiftLabel = '—';
  Set<String> _selectedOtIds = const {};

  Future<void> load({bool keepExisting = false}) async {
    emit(
      AttendanceLoading(
        records: keepExisting ? state.records : const [],
        allRecords: keepExisting ? _allRecords : const [],
        filteredCount: keepExisting ? _filteredRecords.length : 0,
        hasMore: keepExisting ? state.hasMore : false,
        stats: keepExisting ? _stats : AttendanceStatsUiModel.empty,
        filter: _filter,
        shiftLabel: keepExisting ? _shiftLabel : '—',
        selectedOtIds: keepExisting ? _selectedOtIds : const {},
      ),
    );

    final employeeId =
        AuthSession.currentEmployee?.employeeId ??
        (await AuthSession.load())?.employeeId ??
        '';

    if (isClosed) return;

    if (employeeId.isEmpty) {
      emit(
        AttendanceFailureState(
          'Employee ID missing. Please login again.',
          records: keepExisting ? state.records : const [],
          allRecords: keepExisting ? _allRecords : const [],
          filteredCount: keepExisting ? _filteredRecords.length : 0,
          hasMore: keepExisting ? state.hasMore : false,
          stats: keepExisting ? _stats : AttendanceStatsUiModel.empty,
          filter: _filter,
          shiftLabel: keepExisting ? _shiftLabel : '—',
          selectedOtIds: keepExisting ? _selectedOtIds : const {},
        ),
      );
      return;
    }

    try {
      final month = _filter.month;
      final result = await _getMyAttendance(
        employeeId,
        month: month?.month,
        year: month?.year,
      );
      if (isClosed) return;
      _allRecords = AttendanceUiMapper.toUiList(
        result.records,
        claimedIds: result.claimedAttendanceIds,
        otClaimStatuses: result.otClaimStatuses,
        otClaimAmounts: result.otClaimAmounts,
      );
      final claimableIds = {
        for (final r in _allRecords)
          if (r.hasClaimableOt) r.id,
      };
      _selectedOtIds = _selectedOtIds.intersection(claimableIds);
      _stats = AttendanceUiMapper.toStats(
        result.records,
        serverStats: result.stats,
      );
      if (claimableIds.isEmpty || !_stats.hasOt) {
        _filter = _filter.copyWith(otOnly: false);
      }

      try {
        final shift = await _getMyShift(employeeId);
        _shiftLabel = TimeFormat.shiftRange(shift.displayTiming);
      } catch (_) {
        if (!keepExisting || _shiftLabel.isEmpty) {
          _shiftLabel = '—';
        }
      }

      if (isClosed) return;
      _emitFiltered();
    } on AttendanceFailure catch (e) {
      if (isClosed) return;
      emit(
        AttendanceFailureState(
          e.message,
          records: keepExisting ? state.records : const [],
          allRecords: keepExisting ? _allRecords : const [],
          filteredCount: keepExisting ? _filteredRecords.length : 0,
          hasMore: keepExisting ? state.hasMore : false,
          stats: keepExisting ? _stats : AttendanceStatsUiModel.empty,
          filter: _filter,
          shiftLabel: keepExisting ? _shiftLabel : '—',
          selectedOtIds: keepExisting ? _selectedOtIds : const {},
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        AttendanceFailureState(
          'Failed to load attendance. Please try again.',
          records: keepExisting ? state.records : const [],
          allRecords: keepExisting ? _allRecords : const [],
          filteredCount: keepExisting ? _filteredRecords.length : 0,
          hasMore: keepExisting ? state.hasMore : false,
          stats: keepExisting ? _stats : AttendanceStatsUiModel.empty,
          filter: _filter,
          shiftLabel: keepExisting ? _shiftLabel : '—',
          selectedOtIds: keepExisting ? _selectedOtIds : const {},
        ),
      );
    }
  }

  void loadMore() {
    if (_loadingMore || _visibleCount >= _filteredRecords.length) return;
    _loadingMore = true;
    final next = _visibleCount + pageSize;
    _visibleCount = next > _filteredRecords.length
        ? _filteredRecords.length
        : next;
    _emitVisible();
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      _loadingMore = false;
    });
  }

  void setDateRange(DateTime? start, DateTime? end) {
    if (start == null || end == null) {
      _filter = _filter.copyWith(clearFromDate: true, clearToDate: true);
    } else {
      var from = _dateOnly(start);
      var to = _dateOnly(end);
      if (from.isAfter(to)) {
        final swap = from;
        from = to;
        to = swap;
      }
      _filter = _filter.copyWith(fromDate: from, toDate: to);
    }
    _emitFiltered();
  }

  void setMonth(DateTime? month) {
    final next = month == null ? null : DateTime(month.year, month.month);
    final prev = _filter.month;
    final same =
        (prev == null && next == null) ||
        (prev != null &&
            next != null &&
            prev.year == next.year &&
            prev.month == next.month);
    _filter = next == null
        ? _filter.copyWith(clearMonth: true)
        : _filter.copyWith(month: next);
    if (same) {
      _emitFiltered();
      return;
    }
    load(keepExisting: true);
  }

  void setStatus(AttendanceStatusFilter status) {
    _filter = _filter.copyWith(status: status);
    _emitFiltered();
  }

  void setLocation(AttendanceLocationFilter location) {
    _filter = _filter.copyWith(location: location);
    _emitFiltered();
  }

  void clearFilters() {
    final prev = _filter.month;
    _filter = AttendanceFilter.currentMonth();
    final now = DateTime.now();
    if (prev == null || prev.year != now.year || prev.month != now.month) {
      load(keepExisting: true);
      return;
    }
    _emitFiltered();
  }

  void setOtOnly(bool value) {
    _filter = _filter.copyWith(otOnly: value);
    _emitFiltered();
  }

  void toggleOtSelection(String recordId) {
    final next = {..._selectedOtIds};
    if (!next.remove(recordId)) next.add(recordId);
    _selectedOtIds = next;
    _emitFiltered();
  }

  void selectAllOt() {
    _selectedOtIds = state.otRecords.map((r) => r.id).toSet();
    _emitFiltered();
  }

  void clearOtSelection() {
    _selectedOtIds = const {};
    _emitFiltered();
  }

  Future<String> claimOt({
    required List<AttendanceRecordUiModel> records,
    required String reason,
  }) async {
    final employee = AuthSession.currentEmployee ?? await AuthSession.load();
    final message = await _claimOt(
      OtClaimParams(
        employeeId: employee?.employeeId ?? '',
        employeeName: employee?.displayName ?? '',
        reason: reason,
        items: [
          for (final r in records)
            OtClaimItem(
              attendanceId: r.id,
              date: r.checkInDate,
              otHours: r.claimableOtHours,
            ),
        ],
      ),
    );
    _selectedOtIds = const {};
    await load(keepExisting: true);
    return message;
  }

  Future<({String fileName, String filePath})> exportCsv() async {
    final rows = _filteredRecords;
    if (rows.isEmpty) {
      throw const AttendanceFailure('No records to export.');
    }

    final buffer = StringBuffer()
      ..writeln(
        'Date,Check-In Time,Check-Out Time,Assigned Shift,Total Hours,'
        'OT Hours,Claimed OT,OT Amount,Multiplier,Distance (m),Onsite,'
        'Reason,Status',
      );

    for (final r in rows) {
      final shift = r.assignedShiftHours > 0
          ? '${r.assignedShiftHours.round()}h'
          : '9h';
      const claimedOt = '-';
      final otAmount = r.otAmount > 0 ? r.otAmount.toStringAsFixed(2) : '-';
      final multiplier = r.otMultiplier > 0
          ? r.otMultiplier.toStringAsFixed(0)
          : '-';

      buffer.writeln(
        [
          _csv(r.exportDate),
          _csv(r.exportCheckIn),
          _csv(r.exportCheckOut),
          _csv(shift),
          _csv(AttendanceUiMapper.hoursLabel(r.workingHours)),
          _csv(AttendanceUiMapper.hoursLabel(r.otHours)),
          _csv(claimedOt),
          _csv(otAmount),
          _csv(multiplier),
          _csv(r.distanceMeters.toStringAsFixed(2)),
          _csv(r.onsite ? 'Yes' : 'No'),
          _csv(r.note),
          _csv(r.exportStatus),
        ].join(','),
      );
    }

    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final fileName = 'my_attendance_$d-$m-${now.year}.csv';

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(buffer.toString(), encoding: utf8);

    if (!await file.exists() || await file.length() == 0) {
      throw const AttendanceFailure('Could not create CSV file.');
    }

    return (fileName: fileName, filePath: file.path);
  }

  void _emitFiltered() {
    _filteredRecords = _applyFilter(_allRecords, _filter);
    _visibleCount = _filteredRecords.length < pageSize
        ? _filteredRecords.length
        : pageSize;
    _emitVisible();
  }

  void _emitVisible() {
    final end = _visibleCount.clamp(0, _filteredRecords.length);
    emit(
      AttendanceLoaded(
        records: _filteredRecords.take(end).toList(),
        allRecords: _allRecords,
        filteredCount: _filteredRecords.length,
        hasMore: end < _filteredRecords.length,
        stats: _stats,
        filter: _filter,
        shiftLabel: _shiftLabel,
        selectedOtIds: _selectedOtIds,
      ),
    );
  }

  List<AttendanceRecordUiModel> _applyFilter(
    List<AttendanceRecordUiModel> records,
    AttendanceFilter filter,
  ) {
    return records.where((record) {
      final date = record.checkInDate;
      if (filter.month != null) {
        if (date == null ||
            date.year != filter.month!.year ||
            date.month != filter.month!.month) {
          return false;
        }
      }
      if (filter.fromDate != null) {
        if (date == null || date.isBefore(filter.fromDate!)) return false;
      }
      if (filter.toDate != null) {
        if (date == null) return false;
        final end = filter.toDate!.add(const Duration(days: 1));
        if (!date.isBefore(end)) return false;
      }
      switch (filter.status) {
        case AttendanceStatusFilter.active:
          if (!record.isActive) return false;
        case AttendanceStatusFilter.loggedOut:
          if (record.isActive) return false;
        case AttendanceStatusFilter.all:
          break;
      }
      switch (filter.location) {
        case AttendanceLocationFilter.onsite:
          if (!record.onsite) return false;
        case AttendanceLocationFilter.wfh:
          if (record.onsite) return false;
        case AttendanceLocationFilter.all:
          break;
      }
      if (filter.otOnly && !record.hasClaimableOt) return false;
      return true;
    }).toList();
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _csv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
