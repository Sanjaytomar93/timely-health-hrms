class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.name,
    required this.employeeEmail,
    required this.checkInTime,
    required this.status,
    required this.totalBreakMinutes,
    required this.totalHours,
    required this.workingHours,
    required this.assignedShiftHours,
    required this.otHours,
    required this.otAmount,
    required this.otMultiplier,
    required this.latitude,
    required this.longitude,
    required this.distance,
    required this.onsite,
    required this.officeName,
    required this.reason,
    required this.comment,
    this.checkOutTime,
  });

  final String id;
  final String employeeId;
  final String name;
  final String employeeEmail;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String status;
  final double totalBreakMinutes;
  final double totalHours;
  final double workingHours;
  final double assignedShiftHours;
  final double otHours;
  final double otAmount;
  final double otMultiplier;
  final double latitude;
  final double longitude;
  final double distance;
  final bool onsite;
  final String officeName;
  final String reason;
  final String comment;

  bool get isCheckedIn => status.toLowerCase() == 'checked-in';
}

class AttendanceStats {
  const AttendanceStats({
    required this.totalWorkingDays,
    required this.fullDays,
    required this.halfDays,
    required this.singlePunch,
    required this.absent,
    required this.weekOff,
    required this.compOff,
    required this.weekOffWorked,
    required this.otHours,
    required this.otHoursFormatted,
    required this.otDays,
  });

  final int totalWorkingDays;
  final int fullDays;
  final int halfDays;
  final int singlePunch;
  final int absent;
  final int weekOff;
  final int compOff;
  final int weekOffWorked;
  final double otHours;
  final String otHoursFormatted;
  final int otDays;
}

class MyAttendanceResult {
  const MyAttendanceResult({
    required this.employeeName,
    required this.records,
    this.claimedAttendanceIds = const {},
    this.otClaimStatuses = const {},
    this.otClaimAmounts = const {},
    this.stats,
  });

  final String employeeName;
  final List<AttendanceRecord> records;
  final Set<String> claimedAttendanceIds;
  final Map<String, String> otClaimStatuses;
  final Map<String, double> otClaimAmounts;
  final AttendanceStats? stats;
}
