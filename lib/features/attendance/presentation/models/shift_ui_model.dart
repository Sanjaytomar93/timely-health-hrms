import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/attendance/domain/entities/employee_shift.dart';

class ShiftUiModel extends Equatable {
  const ShiftUiModel({
    required this.id,
    required this.title,
    required this.type,
    required this.effectiveFrom,
    required this.startTime,
    required this.endTime,
    required this.leftBadge,
    required this.rightBadge,
    required this.isActive,
    required this.timeRange,
    required this.description,
    required this.category,
  });

  final String id;
  final String title;
  final String type;
  final String effectiveFrom;
  final String startTime;
  final String endTime;
  final String leftBadge;
  final String rightBadge;
  final bool isActive;
  final String timeRange;
  final String description;
  final String category;

  @override
  List<Object?> get props => [
    id,
    title,
    type,
    effectiveFrom,
    startTime,
    endTime,
    leftBadge,
    rightBadge,
    isActive,
    timeRange,
    description,
    category,
  ];
}

class ShiftWeekUiModel extends Equatable {
  const ShiftWeekUiModel({
    required this.week,
    required this.shiftName,
    required this.timeRange,
    required this.isActive,
  });

  final int week;
  final String shiftName;
  final String timeRange;
  final bool isActive;

  @override
  List<Object?> get props => [week, shiftName, timeRange, isActive];
}

class ShiftRosterUiModel extends Equatable {
  const ShiftRosterUiModel({
    required this.currentWeek,
    required this.weeks,
  });

  final int currentWeek;
  final List<ShiftWeekUiModel> weeks;

  static const empty = ShiftRosterUiModel(currentWeek: 0, weeks: []);

  bool get isEmpty => weeks.isEmpty;

  @override
  List<Object?> get props => [currentWeek, weeks];
}

class ShiftStatsUiModel extends Equatable {
  const ShiftStatsUiModel({
    required this.totalShifts,
    required this.ongoing,
    required this.upcoming,
    required this.scheduled,
  });

  final int totalShifts;
  final int ongoing;
  final int upcoming;
  final int scheduled;

  static const empty = ShiftStatsUiModel(
    totalShifts: 0,
    ongoing: 0,
    upcoming: 0,
    scheduled: 0,
  );

  @override
  List<Object?> get props => [totalShifts, ongoing, upcoming, scheduled];
}

class ShiftUiMapper {
  const ShiftUiMapper._();

  static ShiftUiModel toUi(EmployeeShift shift) {
    final active = shift.isAssigned;
    return ShiftUiModel(
      id: shift.id,
      title: shift.shiftName.isEmpty ? 'Shift' : shift.shiftName,
      type: shift.shiftType.isEmpty ? '—' : shift.shiftType,
      effectiveFrom: _dateLabel(shift.assignedDate),
      startTime: shift.startTime.isEmpty ? '—' : shift.startTime,
      endTime: shift.endTime.isEmpty ? '—' : shift.endTime,
      leftBadge: active ? 'Current' : 'Upcoming',
      rightBadge: active ? 'On-Going' : 'Scheduled',
      isActive: active,
      timeRange: shift.timeRange,
      description: shift.description,
      category: shift.shiftCategory,
    );
  }

  static ShiftRosterUiModel toRoster(EmployeeShift? shift) {
    if (shift == null || shift.weekwiseShifts.isEmpty) {
      return ShiftRosterUiModel.empty;
    }
    final currentWeek = shift.currentWeek ?? _weekOfMonth(DateTime.now());
    return ShiftRosterUiModel(
      currentWeek: currentWeek,
      weeks: [
        for (final week in shift.weekwiseShifts)
          ShiftWeekUiModel(
            week: week.week,
            shiftName: week.shiftName.isEmpty ? 'Shift' : week.shiftName,
            timeRange: _timeLabel(week.timeRange),
            isActive: week.week == currentWeek,
          ),
      ],
    );
  }

  static ShiftStatsUiModel toStats(EmployeeShift? shift) {
    if (shift == null) return ShiftStatsUiModel.empty;
    final ongoing = shift.isAssigned ? 1 : 0;
    final upcoming = shift.isAssigned ? 0 : 1;
    return ShiftStatsUiModel(
      totalShifts: 1,
      ongoing: ongoing,
      upcoming: upcoming,
      scheduled: upcoming,
    );
  }

  static String headerDateLabel(DateTime? date) {
    final d = (date ?? DateTime.now()).toLocal();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  static String _dateLabel(DateTime? date) {
    if (date == null) return '—';
    final local = date.toLocal();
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
    final day = local.day.toString().padLeft(2, '0');
    return '$day ${months[local.month - 1]} ${local.year}';
  }

  static int _weekOfMonth(DateTime date) => ((date.day - 1) ~/ 7) + 1;

  static String _timeLabel(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '—';
    return value.replaceAll(' - ', ' – ');
  }
}
