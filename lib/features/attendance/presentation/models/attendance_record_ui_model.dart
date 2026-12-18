import 'package:equatable/equatable.dart';

class AttendanceRecordUiModel {
  const AttendanceRecordUiModel({
    required this.id,
    required this.date,
    required this.checkInDate,
    required this.statusLabel,
    required this.isActive,
    required this.checkIn,
    required this.checkOut,
    required this.shiftTag,
    required this.durationTag,
    required this.locationTag,
    required this.distanceTag,
    required this.note,
    required this.onsite,
    required this.workingHours,
    required this.otHours,
    required this.otClaimed,
    this.otClaimStatus = '',
    required this.claimableOtHours,
    required this.otAmount,
    required this.otMultiplier,
    required this.assignedShiftHours,
    required this.distanceMeters,
    required this.exportDate,
    required this.exportCheckIn,
    required this.exportCheckOut,
    required this.exportStatus,
  });

  final String id;
  final String date;
  final DateTime? checkInDate;
  final String statusLabel;
  final bool isActive;
  final String checkIn;
  final String checkOut;
  final String shiftTag;
  final String durationTag;
  final String locationTag;
  final String distanceTag;
  final String note;
  final bool onsite;
  final double workingHours;
  final double otHours;
  final bool otClaimed;
  final String otClaimStatus;
  final double claimableOtHours;
  final double otAmount;

  double get shownOtHours => otHours > 0 ? otHours : claimableOtHours;

  bool get showsOtHours => shownOtHours > 0.75;

  bool get hasClaimableOt => showsOtHours && claimableOtHours > 0 && !otClaimed;
  final double otMultiplier;
  final double assignedShiftHours;
  final double distanceMeters;
  final String exportDate;
  final String exportCheckIn;
  final String exportCheckOut;
  final String exportStatus;
}

class AttendanceStatsUiModel extends Equatable {
  const AttendanceStatsUiModel({
    required this.totalWorkingDays,
    required this.fullDays,
    required this.halfDays,
    required this.singlePunch,
    required this.absent,
    required this.compOff,
    required this.otHours,
    required this.otHoursLabel,
    required this.otDays,
  });

  final int totalWorkingDays;
  final int fullDays;
  final int halfDays;
  final int singlePunch;
  final int absent;
  final int compOff;
  final double otHours;
  final String otHoursLabel;
  final int otDays;

  bool get hasOt => otHours > 0;

  static const empty = AttendanceStatsUiModel(
    totalWorkingDays: 0,
    fullDays: 0,
    halfDays: 0,
    singlePunch: 0,
    absent: 0,
    compOff: 0,
    otHours: 0,
    otHoursLabel: '0h 0m',
    otDays: 0,
  );

  @override
  List<Object?> get props => [
    totalWorkingDays,
    fullDays,
    halfDays,
    singlePunch,
    absent,
    compOff,
    otHours,
    otHoursLabel,
    otDays,
  ];
}

class AttendanceFilter extends Equatable {
  const AttendanceFilter({
    this.fromDate,
    this.toDate,
    this.month,
    this.status = AttendanceStatusFilter.all,
    this.location = AttendanceLocationFilter.all,
    this.otOnly = false,
  });

  final DateTime? fromDate;
  final DateTime? toDate;
  final DateTime? month;
  final AttendanceStatusFilter status;
  final AttendanceLocationFilter location;
  final bool otOnly;

  static const empty = AttendanceFilter();

  factory AttendanceFilter.currentMonth() {
    final now = DateTime.now();
    return AttendanceFilter(month: DateTime(now.year, now.month));
  }

  bool get isCurrentMonth {
    final selected = month;
    if (selected == null) return false;
    final now = DateTime.now();
    return selected.year == now.year && selected.month == now.month;
  }

  bool get hasActiveFilters =>
      fromDate != null ||
      toDate != null ||
      (month != null && !isCurrentMonth) ||
      status != AttendanceStatusFilter.all ||
      location != AttendanceLocationFilter.all ||
      otOnly;

  AttendanceFilter copyWith({
    DateTime? fromDate,
    DateTime? toDate,
    DateTime? month,
    AttendanceStatusFilter? status,
    AttendanceLocationFilter? location,
    bool? otOnly,
    bool clearFromDate = false,
    bool clearToDate = false,
    bool clearMonth = false,
  }) {
    return AttendanceFilter(
      fromDate: clearFromDate ? null : (fromDate ?? this.fromDate),
      toDate: clearToDate ? null : (toDate ?? this.toDate),
      month: clearMonth ? null : (month ?? this.month),
      status: status ?? this.status,
      location: location ?? this.location,
      otOnly: otOnly ?? this.otOnly,
    );
  }

  @override
  List<Object?> get props => [
    fromDate,
    toDate,
    month,
    status,
    location,
    otOnly,
  ];
}

enum AttendanceStatusFilter { all, active, loggedOut }

enum AttendanceLocationFilter { all, onsite, wfh }
