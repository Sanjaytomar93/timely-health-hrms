class EmployeeShiftModel {
  const EmployeeShiftModel({
    required this.id,
    required this.shiftType,
    required this.shiftName,
    required this.shiftCategory,
    required this.isBrakeShift,
    required this.isAssigned,
    required this.startTime,
    required this.endTime,
    required this.timeRange,
    required this.description,
    required this.assignedDate,
    this.effectiveFrom,
    this.scheduledChange,
    this.currentWeek,
    this.weekwiseShifts = const [],
  });

  final String id;
  final String shiftType;
  final String shiftName;
  final String shiftCategory;
  final bool isBrakeShift;
  final bool isAssigned;
  final String startTime;
  final String endTime;
  final String timeRange;
  final String description;
  final DateTime? assignedDate;
  final DateTime? effectiveFrom;
  final ScheduledShiftChangeModel? scheduledChange;
  final int? currentWeek;
  final List<WeekwiseShiftModel> weekwiseShifts;

  factory EmployeeShiftModel.fromJson(Map<String, dynamic> json) {
    final scheduledRaw = json['scheduledChange'];
    final currentWeek = _int(json['currentWeek']);
    return EmployeeShiftModel(
      id: (json['_id'] ?? json['id'])?.toString() ?? '',
      shiftType: json['shiftType']?.toString() ?? '',
      shiftName: json['shiftName']?.toString() ?? '',
      shiftCategory: json['shiftCategory']?.toString() ?? '',
      isBrakeShift: json['isBrakeShift'] as bool? ?? false,
      isAssigned: json['isAssigned'] as bool? ?? false,
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      timeRange: json['timeRange']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      assignedDate: json['assignedDate'] != null
          ? DateTime.tryParse(json['assignedDate'].toString())
          : null,
      effectiveFrom: json['effectiveFrom'] != null
          ? DateTime.tryParse(json['effectiveFrom'].toString())
          : null,
      scheduledChange: scheduledRaw is Map
          ? ScheduledShiftChangeModel.fromJson(
              Map<String, dynamic>.from(scheduledRaw),
            )
          : null,
      currentWeek: currentWeek,
      weekwiseShifts: _resolveWeekwise(json),
    );
  }

  static List<WeekwiseShiftModel> _resolveWeekwise(Map<String, dynamic> json) {
    final top = _weekList(json['weekwiseShifts']);
    if (top.isNotEmpty) return top;

    final now = DateTime.now();
    final monthKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    final monthly = json['monthlySchedules'];
    if (monthly is List) {
      for (final item in monthly) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        if ((map['month'] ?? '').toString().trim() != monthKey) continue;
        final weeks = _weekList(map['weekwiseShifts']);
        if (weeks.isNotEmpty) return weeks;
      }
    }

    final ranges = json['rangeSchedules'];
    if (ranges is List) {
      for (final item in ranges) {
        if (item is! Map) continue;
        final weeks = _weekList(Map<String, dynamic>.from(item)['weekwiseShifts']);
        if (weeks.isNotEmpty) return weeks;
      }
    }
    return const [];
  }

  static List<WeekwiseShiftModel> _weekList(Object? raw) {
    if (raw is! List) return const [];
    final weeks = <WeekwiseShiftModel>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final model = WeekwiseShiftModel.fromJson(Map<String, dynamic>.from(item));
      if (model.week > 0) weeks.add(model);
    }
    weeks.sort((a, b) => a.week.compareTo(b.week));
    return weeks;
  }

  static int? _int(Object? raw) {
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }
}

class WeekwiseShiftModel {
  const WeekwiseShiftModel({
    required this.week,
    required this.shiftType,
    required this.shiftName,
    required this.timeRange,
  });

  final int week;
  final String shiftType;
  final String shiftName;
  final String timeRange;

  factory WeekwiseShiftModel.fromJson(Map<String, dynamic> json) {
    return WeekwiseShiftModel(
      week: EmployeeShiftModel._int(json['week']) ?? 0,
      shiftType: json['shiftType']?.toString().trim() ?? '',
      shiftName: json['shiftName']?.toString().trim() ?? '',
      timeRange: (json['timeRange'] ?? json['selectedTimeRange'])
              ?.toString()
              .trim() ??
          '',
    );
  }
}

class ScheduledShiftChangeModel {
  const ScheduledShiftChangeModel({
    required this.shiftType,
    required this.shiftName,
    required this.timeRange,
    this.effectiveFrom,
  });

  final String shiftType;
  final String shiftName;
  final String timeRange;
  final DateTime? effectiveFrom;

  factory ScheduledShiftChangeModel.fromJson(Map<String, dynamic> json) {
    return ScheduledShiftChangeModel(
      shiftType: json['shiftType']?.toString() ?? '',
      shiftName: json['shiftName']?.toString() ?? '',
      timeRange:
          json['selectedTimeRange']?.toString() ??
          json['timeRange']?.toString() ??
          '',
      effectiveFrom: json['effectiveFrom'] != null
          ? DateTime.tryParse(json['effectiveFrom'].toString())
          : null,
    );
  }
}

class MyShiftResponseModel {
  const MyShiftResponseModel({required this.success, required this.data});

  final bool success;
  final EmployeeShiftModel? data;

  factory MyShiftResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return MyShiftResponseModel(
      success: json['success'] as bool? ?? false,
      data: raw is Map<String, dynamic>
          ? EmployeeShiftModel.fromJson(raw)
          : null,
    );
  }
}
