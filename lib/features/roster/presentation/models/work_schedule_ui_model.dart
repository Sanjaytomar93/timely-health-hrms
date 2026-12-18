import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/roster/domain/entities/work_assignment.dart';

class WorkDayUi extends Equatable {
  const WorkDayUi({required this.code, required this.name});

  final String code;
  final String name;

  @override
  List<Object?> get props => [code, name];
}

class WorkWeekUi extends Equatable {
  const WorkWeekUi({required this.week, required this.work});

  final int week;
  final WorkDayUi work;

  @override
  List<Object?> get props => [week, work];
}

class WorkScheduleUiModel extends Equatable {
  const WorkScheduleUiModel({
    Map<int, WorkDayUi>? byDay,
    List<WorkWeekUi>? weeks,
  }) : _byDay = byDay,
       _weeks = weeks;

  final Map<int, WorkDayUi>? _byDay;
  final List<WorkWeekUi>? _weeks;

  Map<int, WorkDayUi> get byDay => _byDay ?? const {};
  List<WorkWeekUi> get weeks => _weeks ?? const [];

  static const empty = WorkScheduleUiModel();

  WorkDayUi? on(int day) => byDay[day];

  static WorkScheduleUiModel forMonth({
    required List<WorkAssignment> assignments,
    required DateTime month,
  }) {
    final weekWork = <int, WorkDayUi>{};
    final weekDays = <int, List<int>>{};

    for (final assignment in assignments) {
      if (!assignment.coversMonth(month)) continue;
      final weeks = assignment.weeksOfMonth.isEmpty
          ? const [1, 2, 3, 4, 5]
          : assignment.weeksOfMonth;
      final code = assignment.workCode.isNotEmpty
          ? assignment.workCode
          : (assignment.workName.isEmpty
                ? ''
                : assignment.workName[0].toUpperCase());
      if (code.isEmpty && assignment.workName.isEmpty) continue;
      final day = WorkDayUi(code: code, name: assignment.workName);
      for (final week in weeks) {
        weekWork[week] = day;
        weekDays[week] = assignment.daysOfWeek;
      }
    }

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final byDay = <int, WorkDayUi>{};
    for (var day = 1; day <= daysInMonth; day++) {
      final week = ((day - 1) ~/ 7) + 1;
      final clampedWeek = week > 5 ? 5 : week;
      final work = weekWork[clampedWeek];
      if (work == null) continue;
      final allowed = weekDays[clampedWeek] ?? const <int>[];
      final jsWeekday = DateTime(month.year, month.month, day).weekday % 7;
      if (allowed.isEmpty || allowed.contains(jsWeekday)) {
        byDay[day] = work;
      }
    }
    final weeks = weekWork.keys.toList()..sort();
    return WorkScheduleUiModel(
      byDay: byDay,
      weeks: [
        for (final week in weeks)
          if (weekWork[week] != null)
            WorkWeekUi(week: week, work: weekWork[week]!),
      ],
    );
  }

  @override
  List<Object?> get props => [byDay, weeks];
}
