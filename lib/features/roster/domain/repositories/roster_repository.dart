import 'package:timelay_health/features/roster/domain/entities/week_off_schedule.dart';
import 'package:timelay_health/features/roster/domain/entities/work_assignment.dart';

abstract class RosterRepository {
  Future<WeekOffSchedule> getMyWeekOff({
    required String employeeId,
    required DateTime month,
  });

  Future<List<WorkAssignment>> getMyWorkAssignments({
    required String employeeMongoId,
    required String employeeId,
  });
}
