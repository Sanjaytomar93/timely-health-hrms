import 'package:flutter/material.dart';
import 'package:timelay_health/features/roster/domain/entities/work_assignment.dart';
import 'package:timelay_health/features/roster/presentation/models/week_off_rule.dart';
import 'package:timelay_health/features/roster/presentation/models/work_schedule_ui_model.dart';

class AdminShiftStats {
  const AdminShiftStats({
    required this.totalEmployees,
    required this.activeShifts,
    required this.assignedShifts,
    required this.onShiftToday,
    this.unassignedEmployees = 0,
  });

  final int totalEmployees;
  final int activeShifts;
  final int assignedShifts;
  final int onShiftToday;
  final int unassignedEmployees;

  static const empty = AdminShiftStats(
    totalEmployees: 0,
    activeShifts: 0,
    assignedShifts: 0,
    onShiftToday: 0,
    unassignedEmployees: 0,
  );

  AdminShiftStats copyWith({
    int? totalEmployees,
    int? activeShifts,
    int? assignedShifts,
    int? onShiftToday,
    int? unassignedEmployees,
  }) {
    return AdminShiftStats(
      totalEmployees: totalEmployees ?? this.totalEmployees,
      activeShifts: activeShifts ?? this.activeShifts,
      assignedShifts: assignedShifts ?? this.assignedShifts,
      onShiftToday: onShiftToday ?? this.onShiftToday,
      unassignedEmployees: unassignedEmployees ?? this.unassignedEmployees,
    );
  }

  factory AdminShiftStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    return AdminShiftStats(
      totalEmployees: (json['totalEmployees'] as num?)?.toInt() ?? 0,
      activeShifts: (json['activeShifts'] as num?)?.toInt() ?? 0,
      assignedShifts: (json['assignedShifts'] as num?)?.toInt() ?? 0,
      onShiftToday: (json['onShiftToday'] as num?)?.toInt() ?? 0,
      unassignedEmployees:
          (json['unassignedEmployees'] ?? json['unassigned'] as num?)
              ?.toInt() ??
          0,
    );
  }
}

class AdminShiftDefinition {
  const AdminShiftDefinition({
    required this.id,
    required this.shiftType,
    required this.shiftName,
    required this.timeRange,
    this.category = 'Regular',
    this.isBrakeShift = false,
    this.isActive = true,
  });

  final String id;
  final String shiftType;
  final String shiftName;
  final String timeRange;
  final String category;
  final bool isBrakeShift;
  final bool isActive;

  String get displayLabel {
    final code = 'Shift $shiftType';
    return shiftName.isEmpty || shiftName == code || shiftName == shiftType
        ? code
        : '$code - $shiftName';
  }
}

typedef ShiftAssignmentResult = ({Set<String> saved, String? error});

class AdminShiftEmployeeOption {
  const AdminShiftEmployeeOption({
    required this.employeeId,
    required this.name,
    required this.department,
    required this.designation,
    this.currentShiftName = '',
    this.isActive = true,
  });

  final String employeeId;
  final String name;
  final String department;
  final String designation;
  final String currentShiftName;
  final bool isActive;
}

class AdminShiftEmployeeItem {
  final String id;
  final String employeeId;
  final String name;
  final String initials;
  final String designation;
  final String shiftCode;
  final String shiftName;
  final String shiftMessage;
  final String timeRange;
  final Color avatarColor;
  final Color avatarBg;
  final Color avatarFg;
  final Color shiftBadgeBg;
  final Color shiftBadgeText;
  final String department;
  final bool isLive;
  final String shiftCategory;
  final bool isBrakeShift;
  final String workAssignment;
  final int extraAssignmentsCount;
  final String weekOffDay;
  final Set<int> weekOffMonthDays;
  final String assignedPeriodLabel;
  final bool isAssigned;
  final Map<int, String> weekShiftCodes;
  final int? rangeStartDay;
  final int? rangeEndDay;
  final Map<int, String> workCodesByDay;

  const AdminShiftEmployeeItem({
    required this.id,
    required this.employeeId,
    required this.name,
    required this.initials,
    required this.designation,
    required this.shiftCode,
    required this.shiftName,
    required this.shiftMessage,
    required this.timeRange,
    required this.avatarColor,
    required this.avatarBg,
    required this.avatarFg,
    required this.shiftBadgeBg,
    required this.shiftBadgeText,
    required this.department,
    this.isLive = true,
    this.shiftCategory = '',
    this.isBrakeShift = false,
    this.workAssignment = '',
    this.extraAssignmentsCount = 0,
    this.weekOffDay = '',
    this.weekOffMonthDays = const {},
    this.assignedPeriodLabel = '',
    this.isAssigned = true,
    this.weekShiftCodes = const {},
    this.rangeStartDay,
    this.rangeEndDay,
    this.workCodesByDay = const {},
  });

  String workCodeForDay(int day) => workCodesByDay[day] ?? '';

  bool isWeekOffOnDate(DateTime date) {
    if (weekOffMonthDays.isNotEmpty) {
      return weekOffMonthDays.contains(date.day);
    }
    final raw = weekOffDay.trim();
    if (raw.isEmpty) return false;
    final lower = raw.toLowerCase();
    if (lower == 'not set' ||
        lower == 'none' ||
        lower == 'n/a' ||
        lower == '-') {
      return false;
    }
    final rule = WeekOffRule.parse(raw);
    if (!rule.isEmpty) return rule.isOff(date);
    const dayNames = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final wd = dayNames[(date.weekday - 1) % 7];
    return lower.contains(wd) || lower.contains(wd.substring(0, 3));
  }

  String get shiftTypeLetter {
    if (!isAssigned) return '';
    final clean = shiftCode.replaceFirst('Shift ', '').trim();
    if (clean.isNotEmpty && clean.toLowerCase() != 'shift') {
      return clean;
    }
    return shiftName.trim().isNotEmpty
        ? shiftName.trim()[0].toUpperCase()
        : 'S';
  }

  String shiftCodeForDay(int day) {
    if (!isAssigned) return '';
    if (rangeStartDay != null && day < rangeStartDay!) return '';
    if (rangeEndDay != null && day > rangeEndDay!) return '';
    if (weekShiftCodes.isNotEmpty) {
      final week = ((day - 1) ~/ 7) + 1;
      final wCode = weekShiftCodes[week];
      if (wCode != null && wCode.isNotEmpty) return wCode;
    }
    return shiftTypeLetter;
  }

  AdminShiftEmployeeItem copyWith({
    String? id,
    String? employeeId,
    String? name,
    String? initials,
    String? designation,
    String? shiftCode,
    String? shiftName,
    String? shiftMessage,
    String? timeRange,
    Color? avatarColor,
    Color? avatarBg,
    Color? avatarFg,
    Color? shiftBadgeBg,
    Color? shiftBadgeText,
    String? department,
    bool? isLive,
    String? shiftCategory,
    bool? isBrakeShift,
    String? workAssignment,
    int? extraAssignmentsCount,
    String? weekOffDay,
    Set<int>? weekOffMonthDays,
    String? assignedPeriodLabel,
    bool? isAssigned,
    Map<int, String>? weekShiftCodes,
    int? rangeStartDay,
    int? rangeEndDay,
  }) {
    final nextShiftName = shiftName ?? this.shiftName;
    final badge = shiftBadgeFor(nextShiftName);
    return AdminShiftEmployeeItem(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      name: name ?? this.name,
      initials: initials ?? this.initials,
      designation: designation ?? this.designation,
      shiftCode: shiftCode ?? this.shiftCode,
      shiftName: nextShiftName,
      shiftMessage: shiftMessage ?? this.shiftMessage,
      timeRange: timeRange ?? this.timeRange,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarBg: avatarBg ?? this.avatarBg,
      avatarFg: avatarFg ?? this.avatarFg,
      shiftBadgeBg: shiftBadgeBg ?? badge.$1,
      shiftBadgeText: shiftBadgeText ?? badge.$2,
      department: department ?? this.department,
      isLive: isLive ?? this.isLive,
      shiftCategory: shiftCategory ?? this.shiftCategory,
      isBrakeShift: isBrakeShift ?? this.isBrakeShift,
      workAssignment: workAssignment ?? this.workAssignment,
      extraAssignmentsCount:
          extraAssignmentsCount ?? this.extraAssignmentsCount,
      weekOffDay: weekOffDay ?? this.weekOffDay,
      weekOffMonthDays: weekOffMonthDays ?? this.weekOffMonthDays,
      assignedPeriodLabel: assignedPeriodLabel ?? this.assignedPeriodLabel,
      isAssigned: isAssigned ?? this.isAssigned,
      weekShiftCodes: weekShiftCodes ?? this.weekShiftCodes,
      rangeStartDay: rangeStartDay ?? this.rangeStartDay,
      rangeEndDay: rangeEndDay ?? this.rangeEndDay,
      workCodesByDay: workCodesByDay,
    );
  }

  static const _avatarColors = [
    Color(0xFF1E1B4B),
    Color(0xFFF59E0B),
    Color(0xFF0D9488),
    Color(0xFFEA580C),
    Color(0xFF7C3AED),
    Color(0xFFE11D48),
    Color(0xFF059669),
    Color(0xFF2563EB),
    Color(0xFFD97706),
    Color(0xFF9333EA),
  ];

  static const _pastelAvatarPairs = [
    (Color(0xFFEDE9FE), Color(0xFF3730A3)),
    (Color(0xFFFEF3C7), Color(0xFF92400E)),
    (Color(0xFFD1FAE5), Color(0xFF065F46)),
    (Color(0xFFE0E7FF), Color(0xFF1E1B4B)),
    (Color(0xFFFFE4E6), Color(0xFF9F1239)),
    (Color(0xFFE0F2FE), Color(0xFF075985)),
  ];

  static const _badgePairs = [
    (Color(0xFFEDE9FE), Color(0xFF5B21B6)),
    (Color(0xFFD1FAE5), Color(0xFF065F46)),
    (Color(0xFFE2E8F0), Color(0xFF334155)),
    (Color(0xFFE0E7FF), Color(0xFF3730A3)),
    (Color(0xFFFEF3C7), Color(0xFFB45309)),
    (Color(0xFFFFE4E6), Color(0xFFBE123C)),
  ];

  static Color colorFor(String key) {
    if (key.isEmpty) return _avatarColors.first;
    return _avatarColors[key.hashCode.abs() % _avatarColors.length];
  }

  static (Color, Color) pastelAvatarFor(String key) {
    if (key.isEmpty) return _pastelAvatarPairs.first;
    return _pastelAvatarPairs[key.hashCode.abs() % _pastelAvatarPairs.length];
  }

  static (Color, Color) shiftBadgeFor(String shiftName) {
    final lower = shiftName.trim().toLowerCase();
    if (lower.isEmpty || lower == 'unassigned') {
      return (const Color(0xFFFEF3C7), const Color(0xFFB45309));
    }
    if (lower.contains('brake') || lower.contains('split')) {
      return (const Color(0xFFE2E8F0), const Color(0xFF334155));
    }
    if (lower.contains('morning') || lower.contains('general')) {
      return (const Color(0xFFD1FAE5), const Color(0xFF065F46));
    }
    if (lower.contains('afternoon')) {
      return (const Color(0xFFEDE9FE), const Color(0xFF5B21B6));
    }
    if (lower.contains('evening') || lower.contains('night')) {
      return (const Color(0xFFE0E7FF), const Color(0xFF3730A3));
    }
    return _badgePairs[lower.hashCode.abs() % _badgePairs.length];
  }

  static String computeInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final s = parts.first;
      return s.length >= 2 ? s.substring(0, 2).toUpperCase() : s.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String _textValue(dynamic raw) {
    if (raw == null) return '';
    if (raw is Map) {
      return (raw['name'] ??
              raw['title'] ??
              raw['locationName'] ??
              raw['label'] ??
              '')
          .toString()
          .trim();
    }
    return raw.toString().trim();
  }

  static DateTime? _dateOnly(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    final dt = DateTime.tryParse(s);
    if (dt != null) {
      return DateTime(dt.year, dt.month, dt.day);
    }
    final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(s);
    if (dmy != null) {
      final d = int.tryParse(dmy.group(1)!);
      final m = int.tryParse(dmy.group(2)!);
      final y = int.tryParse(dmy.group(3)!);
      if (d != null && m != null && y != null) {
        return DateTime(y, m, d);
      }
    }
    return null;
  }

  static DateTime? _parseTimestamp(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString().trim());
  }

  static String _formatPeriod(DateTime target) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[target.month - 1]} ${target.year}';
  }

  static bool _rangeOverlapsMonth(
    DateTime? from,
    DateTime? to,
    DateTime monthStart,
    DateTime monthEnd,
  ) {
    if (from == null || to == null) return false;
    return !from.isAfter(monthEnd) && !to.isBefore(monthStart);
  }

  factory AdminShiftEmployeeItem.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? employeeInfo,
    DateTime? targetMonth,
    int? targetWeek,
    List<String> extraWeekOffDates = const [],
    String extraWeekOffDay = '',
    List<WorkAssignment> workSchedule = const [],
  }) {
    final assignment = json['employeeAssignment'] is Map
        ? Map<String, dynamic>.from(json['employeeAssignment'] as Map)
        : <String, dynamic>{};

    final id = _textValue(json['_id'] ?? json['id']);
    final employeeId = _textValue(assignment['employeeId']);
    final name = _textValue(assignment['employeeName']);

    final effectiveMonth = targetMonth ?? DateTime.now();
    final monthKey =
        '${effectiveMonth.year}-${effectiveMonth.month.toString().padLeft(2, '0')}';
    final monthStart = DateTime(effectiveMonth.year, effectiveMonth.month, 1);
    final monthEnd = DateTime(effectiveMonth.year, effectiveMonth.month + 1, 0);

    List<Map<String, dynamic>> maps(dynamic raw) => raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : const <Map<String, dynamic>>[];

    final monthlySchedules = maps(assignment['monthlySchedules']);
    final rangeSchedules = maps(assignment['rangeSchedules']);

    Map<String, dynamic>? schedule;
    for (final m in monthlySchedules) {
      if (_textValue(m['month']) == monthKey) schedule = m;
    }
    for (final r in rangeSchedules) {
      if (_rangeOverlapsMonth(
        _dateOnly(r['fromDate']),
        _dateOnly(r['toDate']),
        monthStart,
        monthEnd,
      )) {
        schedule = r;
      }
    }
    final source = schedule ?? assignment;

    final weekShifts = maps(source['weekwiseShifts']);
    final weekShiftCodes = <int, String>{};
    Map<String, dynamic>? matchedWeek;
    for (final w in weekShifts) {
      final wk = (w['week'] as num?)?.toInt();
      final wType = _textValue(w['shiftType']);
      if (wk != null && wType.isNotEmpty) weekShiftCodes[wk] = wType;
      if (targetWeek != null && wk == targetWeek) matchedWeek = w;
    }
    final weekSource = matchedWeek ?? source;

    final shiftType = _textValue(weekSource['shiftType']).ifEmpty(
      _textValue(json['shiftType']),
    );
    final shiftName = _textValue(weekSource['shiftName']).ifEmpty(
      _textValue(json['shiftName']),
    );
    final shiftCategory = _textValue(weekSource['shiftCategory']).ifEmpty(
      _textValue(json['shiftCategory']),
    );

    final slots = maps(json['timeSlots']);
    var timeRange = _textValue(
      weekSource['selectedTimeRange'] ?? weekSource['timeRange'],
    );
    if (timeRange.isEmpty) {
      timeRange = slots
          .map((s) => _textValue(s['timeRange']))
          .where((e) => e.isNotEmpty)
          .join(' - ');
    }

    final isAssigned =
        employeeId.isNotEmpty &&
        assignment['isAssigned'] != false &&
        json['isAssigned'] != false &&
        shiftType.isNotEmpty;

    final from = _dateOnly(source['fromDate']);
    final to = _dateOnly(source['toDate']);
    int? rangeStartDay;
    int? rangeEndDay;
    if (from != null && to != null) {
      rangeStartDay = from.isBefore(monthStart) ? 1 : from.day;
      rangeEndDay = to.isAfter(monthEnd) ? monthEnd.day : to.day;
    }

    final rawWork = source['workAssignment'] ?? assignment['workAssignment'];
    final workItems = rawWork is List
        ? rawWork.map(_textValue).where((e) => e.isNotEmpty).toList()
        : [_textValue(rawWork)].where((e) => e.isNotEmpty).toList();

    final rawWeekOff = assignment['weekOffDay'] ??
        assignment['weekOffDays'] ??
        assignment['weekOff'] ??
        assignment['weeklyOff'] ??
        assignment['weeklyOffDay'] ??
        assignment['offDay'] ??
        json['weekOffDay'] ??
        json['weekOffDays'] ??
        json['weekOff'] ??
        json['weeklyOff'] ??
        json['weeklyOffDay'] ??
        employeeInfo?['weekOffDay'] ??
        employeeInfo?['weekOffDays'] ??
        employeeInfo?['weekOff'] ??
        employeeInfo?['weeklyOff'] ??
        employeeInfo?['weeklyOffDay'] ??
        employeeInfo?['offDay'];
    String weekOffDay = '';
    if (rawWeekOff is List) {
      final days =
          rawWeekOff.map(_textValue).where((e) => e.isNotEmpty).toList();
      if (days.isNotEmpty) weekOffDay = days.join(', ');
    } else {
      weekOffDay = _textValue(rawWeekOff);
    }
    if (weekOffDay.isEmpty && extraWeekOffDay.trim().isNotEmpty) {
      weekOffDay = extraWeekOffDay.trim();
    }
    final offLower = weekOffDay.trim().toLowerCase();
    if (offLower == 'not set' ||
        offLower == 'none' ||
        offLower == 'n/a' ||
        offLower == '-' ||
        offLower == 'null') {
      weekOffDay = '';
    }

    final daysInEffectiveMonth =
        DateTime(effectiveMonth.year, effectiveMonth.month + 1, 0).day;
    final monthOffDays = <int>{};
    void collectOffDates(dynamic rawDates, {bool allowBareDay = false}) {
      if (rawDates is! List) return;
      for (final entry in rawDates) {
        final raw = entry is Map ? (entry['date'] ?? entry['day']) : entry;
        final dt = _dateOnly(raw);
        if (dt != null &&
            dt.year == effectiveMonth.year &&
            dt.month == effectiveMonth.month) {
          monthOffDays.add(dt.day);
        } else if (allowBareDay && raw != null) {
          final dayNum = int.tryParse(raw.toString().trim());
          if (dayNum != null && dayNum >= 1 && dayNum <= daysInEffectiveMonth) {
            monthOffDays.add(dayNum);
          }
        }
      }
    }

    collectOffDates(extraWeekOffDates, allowBareDay: true);
    collectOffDates(assignment['weekOffDates']);
    collectOffDates(assignment['weekOffList']);
    collectOffDates(json['weekOffDates']);
    collectOffDates(json['weekOffList']);
    collectOffDates(employeeInfo?['weekOffDates']);
    collectOffDates(employeeInfo?['weekOffList']);

    if (weekOffDay.isEmpty && monthOffDays.isNotEmpty) {
      const fullDayNames = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      final weekdays = <int>{
        for (final d in monthOffDays)
          DateTime(effectiveMonth.year, effectiveMonth.month, d).weekday,
      }.toList()
        ..sort();
      if (weekdays.isNotEmpty && weekdays.length <= 2) {
        weekOffDay = weekdays.map((w) => fullDayNames[w - 1]).join(', ');
      } else {
        weekOffDay = '${monthOffDays.length} Days';
      }
    }

    final assignedDate = _dateOnly(
      assignment['effectiveFrom'] ?? assignment['assignedDate'],
    );
    final seed = employeeId.isNotEmpty ? employeeId : name;
    final pastel = pastelAvatarFor(seed);
    final badge = shiftBadgeFor(shiftName);

    return AdminShiftEmployeeItem(
      id: id.isNotEmpty ? id : employeeId,
      employeeId: employeeId,
      name: name,
      initials: computeInitials(name.isNotEmpty ? name : employeeId),
      designation: _textValue(
        employeeInfo?['role'] ??
            employeeInfo?['designation'] ??
            json['designation'] ??
            json['role'],
      ),
      shiftCode: shiftType.isNotEmpty ? 'Shift $shiftType' : '',
      shiftName: shiftName,
      shiftMessage: _textValue(
        weekSource['selectedDescription'] ?? assignment['selectedDescription'],
      ),
      timeRange: timeRange,
      avatarColor: colorFor(seed),
      avatarBg: pastel.$1,
      avatarFg: pastel.$2,
      shiftBadgeBg: badge.$1,
      shiftBadgeText: badge.$2,
      department: _textValue(employeeInfo?['department'] ?? json['department']),
      isLive: json['isActive'] != false,
      shiftCategory: shiftCategory,
      isBrakeShift: (weekSource['isBrakeShift'] ?? json['isBrakeShift']) == true,
      workAssignment: workItems.isEmpty ? '' : workItems.first,
      extraAssignmentsCount: workItems.isEmpty ? 0 : workItems.length - 1,
      weekOffDay: weekOffDay,
      weekOffMonthDays: monthOffDays,
      assignedPeriodLabel: assignedDate == null ? '' : _formatPeriod(assignedDate),
      isAssigned: isAssigned,
      weekShiftCodes: weekShiftCodes,
      rangeStartDay: rangeStartDay,
      rangeEndDay: rangeEndDay,
      workCodesByDay: {
        for (final e in WorkScheduleUiModel.forMonth(
          assignments: workSchedule,
          month: effectiveMonth,
        ).byDay.entries)
          e.key: e.value.code,
      },
    );
  }
}

class AdminShiftUi {
  const AdminShiftUi({
    required this.records,
    required this.stats,
    this.availableShifts = const [],
    this.allEmployees = const [],
    this.workAssignments = const [],
    this.workTypes = const [],
    this.rawJson = const {},
    this.employeeMap = const {},
    this.extraLocations = const [],
    this.weekOffDatesByMonth = const {},
    this.weekOffDaysByEmployee = const {},
    this.workSchedulesByEmployee = const {},
    List<AdminShiftDefinition> masterShifts = const [],
  }) : _masterShifts = masterShifts;

  final List<AdminShiftEmployeeItem> records;
  final AdminShiftStats stats;
  final List<AdminShiftDefinition> availableShifts;
  final List<AdminShiftEmployeeOption> allEmployees;
  final List<String> workAssignments;
  final List<String> workTypes;
  final Map<String, dynamic> rawJson;
  final Map<String, Map<String, dynamic>> employeeMap;
  final List<String> extraLocations;
  final Map<String, Map<String, List<String>>> weekOffDatesByMonth;
  final Map<String, String> weekOffDaysByEmployee;
  final Map<String, List<WorkAssignment>> workSchedulesByEmployee;
  final List<AdminShiftDefinition>? _masterShifts;

  // Hot reload can leave a newly added field null on existing instances.
  List<AdminShiftDefinition> get masterShifts => _masterShifts ?? const [];

  static const empty = AdminShiftUi(
    records: [],
    stats: AdminShiftStats.empty,
    availableShifts: [],
    allEmployees: [],
    workAssignments: [],
  );

  AdminShiftUi copyWith({
    List<AdminShiftEmployeeItem>? records,
    AdminShiftStats? stats,
    List<AdminShiftDefinition>? availableShifts,
    List<AdminShiftEmployeeOption>? allEmployees,
    List<String>? workAssignments,
    List<String>? workTypes,
    Map<String, Map<String, List<String>>>? weekOffDatesByMonth,
    Map<String, String>? weekOffDaysByEmployee,
    List<AdminShiftDefinition>? masterShifts,
  }) {
    return AdminShiftUi(
      records: records ?? this.records,
      stats: stats ?? this.stats,
      availableShifts: availableShifts ?? this.availableShifts,
      allEmployees: allEmployees ?? this.allEmployees,
      workAssignments: workAssignments ?? this.workAssignments,
      workTypes: workTypes ?? this.workTypes,
      masterShifts: masterShifts ?? this.masterShifts,
      rawJson: rawJson,
      employeeMap: employeeMap,
      extraLocations: extraLocations,
      weekOffDatesByMonth: weekOffDatesByMonth ?? this.weekOffDatesByMonth,
      weekOffDaysByEmployee:
          weekOffDaysByEmployee ?? this.weekOffDaysByEmployee,
      workSchedulesByEmployee: workSchedulesByEmployee,
    );
  }

  List<AdminShiftDefinition> get assignmentShifts {
    final byType = <String, AdminShiftDefinition>{};
    final rows = rawJson['data'];
    if (rows is List) {
      for (final row in rows.whereType<Map>()) {
        final type = (row['shiftType'] ?? '').toString().trim();
        if (type.isEmpty || type.toLowerCase() == 'unassigned') continue;
        final slots = row['timeSlots'];
        final firstSlot = slots is List
            ? slots.whereType<Map>().firstOrNull
            : null;
        final range = (firstSlot?['timeRange'] ?? row['timeRange'] ?? '')
            .toString()
            .trim();
        final name = (row['shiftName'] ?? '').toString().trim();
        final previous = byType[type];
        if (previous != null &&
            (range.isEmpty || previous.timeRange.isNotEmpty)) {
          continue;
        }
        byType[type] = AdminShiftDefinition(
          id: (row['_id'] ?? row['id'] ?? type).toString(),
          shiftType: type,
          shiftName: name.isEmpty ? 'Shift $type' : name,
          timeRange: range,
          category: (row['shiftCategory'] ?? 'Regular').toString(),
          isBrakeShift: row['isBrakeShift'] == true,
          isActive: row['isActive'] != false,
        );
      }
    }
    for (final shift in [...masterShifts, ...availableShifts]) {
      if (shift.shiftType.isNotEmpty &&
          (masterShifts.contains(shift) ||
              rows is! List ||
              shift.id.startsWith('custom-'))) {
        byType.putIfAbsent(shift.shiftType, () => shift);
      }
    }
    if (byType.isNotEmpty) {
      byType.putIfAbsent(
        'G',
        () => const AdminShiftDefinition(
          id: 'local-shift-G',
          shiftType: 'G',
          shiftName: 'Morning',
          timeRange: '09:00 AM - 01:00 PM',
        ),
      );
    }
    return byType.values.toList()
      ..sort((a, b) => a.shiftType.compareTo(b.shiftType));
  }

  Map<String, String> get shiftFilterLabels {
    final labels = {
      for (final shift in assignmentShifts)
        'Shift ${shift.shiftType}': shift.displayLabel,
    };
    for (final item in records) {
      if (!item.isAssigned) continue;
      labels.putIfAbsent(
        item.shiftCode,
        () => item.shiftName == item.shiftCode
            ? item.shiftCode
            : '${item.shiftCode} - ${item.shiftName}',
      );
    }
    final codes = labels.keys.toList()..sort();
    return {
      'All Shifts': 'All Shifts',
      'Unassigned': 'Unassigned',
      for (final code in codes) code: labels[code]!,
    };
  }

  AdminShiftUi resolveForPeriod({
    required DateTime targetMonth,
    int? targetWeek,
  }) {
    if (rawJson.isEmpty) return this;
    final resolved = AdminShiftUi.fromJson(
      rawJson,
      employeeMap: employeeMap,
      extraLocations: extraLocations,
      weekOffDatesByMonth: weekOffDatesByMonth,
      weekOffDaysByEmployee: weekOffDaysByEmployee,
      workSchedulesByEmployee: workSchedulesByEmployee,
      targetMonth: targetMonth,
      targetWeek: targetWeek,
    );
    // Preserve any custom created shifts.
    final mergedShifts = <String, AdminShiftDefinition>{
      for (final s in resolved.availableShifts) s.shiftName.toLowerCase(): s,
      for (final s in availableShifts)
        if (s.id.startsWith('custom-')) s.shiftName.toLowerCase(): s,
    };
    return resolved.copyWith(
      availableShifts: mergedShifts.values.toList(),
      workTypes: workTypes,
      masterShifts: masterShifts,
    );
  }

  factory AdminShiftUi.fromJson(
    Map<String, dynamic> json, {
    Map<String, Map<String, dynamic>> employeeMap = const {},
    List<String> extraLocations = const [],
    Map<String, Map<String, List<String>>> weekOffDatesByMonth = const {},
    Map<String, String> weekOffDaysByEmployee = const {},
    Map<String, List<WorkAssignment>> workSchedulesByEmployee = const {},
    DateTime? targetMonth,
    int? targetWeek,
  }) {
    final activeMonth = targetMonth ?? DateTime.now();
    final monthKey =
        '${activeMonth.year}-${activeMonth.month.toString().padLeft(2, '0')}';
    final monthOffDatesMap = weekOffDatesByMonth[monthKey] ?? const {};
    final raw = json['data'];
    final list = (raw is List)
        ? raw.whereType<Map>().map((e) {
            final map = Map<String, dynamic>.from(e);
            final assignment = map['employeeAssignment'] is Map<String, dynamic>
                ? map['employeeAssignment'] as Map<String, dynamic>
                : <String, dynamic>{};
            final empId = (assignment['employeeId'] ?? map['employeeId'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            final docId = (map['_id'] ?? map['id'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            final info =
                (empId.isNotEmpty ? employeeMap[empId] : null) ??
                (docId.isNotEmpty ? employeeMap[docId] : null);
            return AdminShiftEmployeeItem.fromJson(
              map,
              employeeInfo: info,
              targetMonth: activeMonth,
              targetWeek: targetWeek,
              extraWeekOffDates:
                  (empId.isNotEmpty ? monthOffDatesMap[empId] : null) ??
                  const [],
              extraWeekOffDay:
                  (empId.isNotEmpty ? weekOffDaysByEmployee[empId] : null) ??
                  '',
              workSchedule:
                  (empId.isNotEmpty ? workSchedulesByEmployee[empId] : null) ??
                  const [],
            );
          }).toList()
        : <AdminShiftEmployeeItem>[];

    final shiftsMap = <String, AdminShiftDefinition>{};
    final rawShifts = json['shifts'] ?? json['shiftTypes'];
    if (rawShifts is List) {
      for (final s in rawShifts.whereType<Map>()) {
        final sMap = Map<String, dynamic>.from(s);
        final name = (sMap['shiftName'] ?? sMap['name'] ?? '')
            .toString()
            .trim();
        final type = (sMap['shiftType'] ?? sMap['code'] ?? '')
            .toString()
            .trim();
        final tr = (sMap['timeRange'] ?? '').toString().trim();
        if (name.isEmpty && type.isEmpty) continue;
        final key = (name.isNotEmpty ? name : type).toLowerCase();
        shiftsMap[key] = AdminShiftDefinition(
          id: (sMap['_id'] ?? sMap['id'] ?? key).toString(),
          shiftType: type.isNotEmpty ? type : 'S',
          shiftName: name.isNotEmpty ? name : 'Shift $type',
          timeRange: tr.isNotEmpty ? tr : '-',
          category: (sMap['shiftCategory'] ?? 'Regular').toString(),
          isBrakeShift: sMap['isBrakeShift'] == true,
          isActive: sMap['isActive'] != false,
        );
      }
    }
    for (final item in list) {
      if (!item.isAssigned) continue;
      final key = item.shiftName.toLowerCase();
      shiftsMap.putIfAbsent(
        key,
        () => AdminShiftDefinition(
          id: item.id,
          shiftType: item.shiftCode.replaceFirst('Shift ', ''),
          shiftName: item.shiftName,
          timeRange: item.timeRange,
          category: item.shiftCategory.isNotEmpty
              ? item.shiftCategory
              : 'Regular',
          isBrakeShift: item.isBrakeShift,
          isActive: item.isLive,
        ),
      );
    }
    if (raw is List) {
      for (final s in raw.whereType<Map>()) {
        final name = (s['shiftName'] ?? '').toString().trim();
        final type = (s['shiftType'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final key = name.toLowerCase();
        if (shiftsMap.containsKey(key)) continue;
        final slots = s['timeSlots'];
        final slotRanges = <String>[];
        if (slots is List) {
          for (final slot in slots.whereType<Map>()) {
            final tr = (slot['timeRange'] ?? '').toString().trim();
            if (tr.isNotEmpty) slotRanges.add(tr);
          }
        }
        if (slotRanges.isEmpty) continue;
        shiftsMap[key] = AdminShiftDefinition(
          id: (s['_id'] ?? s['id'] ?? key).toString(),
          shiftType: type.isNotEmpty ? type : 'S',
          shiftName: name,
          timeRange: slotRanges.join(' - '),
          category: (s['shiftCategory'] ?? 'Regular').toString(),
          isBrakeShift: s['isBrakeShift'] == true,
          isActive: s['isActive'] != false,
        );
      }
    }

    final empOptionsMap = <String, AdminShiftEmployeeOption>{};
    for (final item in list) {
      if (item.employeeId.isEmpty) continue;
      empOptionsMap[item.employeeId.toLowerCase()] = AdminShiftEmployeeOption(
        employeeId: item.employeeId,
        name: item.name,
        department: item.department,
        designation: item.designation,
        currentShiftName: item.isAssigned ? item.shiftName : '',
        isActive: item.isLive,
      );
    }
    for (final entry in employeeMap.entries) {
      final e = entry.value;
      final empId = (e['employeeId'] ?? e['id'] ?? '').toString().trim();
      final name = (e['name'] ?? e['employeeName'] ?? '').toString().trim();
      if (empId.isEmpty && name.isEmpty) continue;
      final employeeKey = empId.isNotEmpty
          ? empId.toLowerCase()
          : name.toLowerCase();
      if (empOptionsMap.containsKey(employeeKey)) continue;
      final status = (e['status'] ?? 'ACTIVE').toString().trim().toUpperCase();
      empOptionsMap[employeeKey] = AdminShiftEmployeeOption(
        employeeId: empId,
        name: name.isNotEmpty ? name : empId,
        department: AdminShiftEmployeeItem._textValue(
          e['department'],
        ).ifEmpty('General'),
        designation: AdminShiftEmployeeItem._textValue(
          e['role'] ?? e['designation'],
        ).ifEmpty('Staff'),
        isActive: status != 'INACTIVE',
      );
    }
    final allEmployees = empOptionsMap.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final workSet = <String>{
      for (final loc in extraLocations)
        if (loc.trim().isNotEmpty) loc.trim(),
      for (final item in list)
        if (item.workAssignment.trim().isNotEmpty) item.workAssignment.trim(),
    };

    final statsJson = json['stats'] is Map<String, dynamic>
        ? json['stats'] as Map<String, dynamic>
        : null;
    final parsedStats = AdminShiftStats.fromJson(statsJson);

    final assignedCount = list.where((e) => e.isAssigned).length;
    final totalEmployees = parsedStats.totalEmployees > 0
        ? parsedStats.totalEmployees
        : list.length;
    final activeShifts = parsedStats.activeShifts > 0
        ? parsedStats.activeShifts
        : shiftsMap.length;
    final assignedShifts = parsedStats.assignedShifts > 0
        ? parsedStats.assignedShifts
        : assignedCount;
    final unassigned = (totalEmployees - assignedCount).clamp(
      0,
      totalEmployees,
    );

    return AdminShiftUi(
      records: list,
      stats: AdminShiftStats(
        totalEmployees: totalEmployees,
        activeShifts: activeShifts,
        assignedShifts: assignedShifts,
        onShiftToday: parsedStats.onShiftToday > 0
            ? parsedStats.onShiftToday
            : list.where((e) => e.isLive && e.isAssigned).length,
        unassignedEmployees: unassigned,
      ),
      availableShifts: shiftsMap.values.toList(),
      allEmployees: allEmployees,
      workAssignments: workSet.toList()..sort(),
      rawJson: json,
      employeeMap: employeeMap,
      extraLocations: extraLocations,
      weekOffDatesByMonth: weekOffDatesByMonth,
      weekOffDaysByEmployee: weekOffDaysByEmployee,
      workSchedulesByEmployee: workSchedulesByEmployee,
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
