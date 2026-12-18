import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/attendance/presentation/models/attendance_record_ui_model.dart';

sealed class AttendanceState extends Equatable {
  AttendanceState({
    this.records = const [],
    this.allRecords = const [],
    this.filteredCount = 0,
    this.hasMore = false,
    this.stats = AttendanceStatsUiModel.empty,
    AttendanceFilter? filter,
    this.shiftLabel = '—',
    this.selectedOtIds = const {},
  }) : filter = filter ?? AttendanceFilter.currentMonth();

  /// Visible page of filtered records (10 at a time).
  final List<AttendanceRecordUiModel> records;
  final List<AttendanceRecordUiModel> allRecords;
  final int filteredCount;
  final bool hasMore;
  final AttendanceStatsUiModel stats;
  final AttendanceFilter filter;
  final String shiftLabel;
  final Set<String> selectedOtIds;

  List<AttendanceRecordUiModel> get otRecords => stats.hasOt
      ? allRecords.where((r) => r.hasClaimableOt).toList()
      : const [];

  List<AttendanceRecordUiModel> get selectedOtRecords =>
      otRecords.where((r) => selectedOtIds.contains(r.id)).toList();

  @override
  List<Object?> get props => [
    records,
    allRecords,
    filteredCount,
    hasMore,
    stats,
    filter,
    shiftLabel,
    selectedOtIds,
  ];
}

class AttendanceInitial extends AttendanceState {
  AttendanceInitial();
}

class AttendanceLoading extends AttendanceState {
  AttendanceLoading({
    super.records,
    super.allRecords,
    super.filteredCount,
    super.hasMore,
    super.stats,
    super.filter,
    super.shiftLabel,
    super.selectedOtIds,
  });
}

class AttendanceLoaded extends AttendanceState {
  AttendanceLoaded({
    required super.records,
    required super.allRecords,
    required super.filteredCount,
    required super.hasMore,
    required super.stats,
    super.filter,
    super.shiftLabel,
    super.selectedOtIds,
  });
}

class AttendanceFailureState extends AttendanceState {
  AttendanceFailureState(
    this.message, {
    super.records,
    super.allRecords,
    super.filteredCount,
    super.hasMore,
    super.stats,
    super.filter,
    super.shiftLabel,
    super.selectedOtIds,
  });

  final String message;

  @override
  List<Object?> get props => [message, ...super.props];
}
