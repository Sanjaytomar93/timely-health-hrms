import 'package:timelay_health/features/roster/data/datasources/roster_remote_datasource.dart';
import 'package:timelay_health/features/roster/data/mappers/week_off_mapper.dart';
import 'package:timelay_health/features/roster/data/models/work_assignment_model.dart';
import 'package:timelay_health/features/roster/domain/entities/week_off_schedule.dart';
import 'package:timelay_health/features/roster/domain/entities/work_assignment.dart';
import 'package:timelay_health/features/roster/domain/repositories/roster_repository.dart';

class RosterRepositoryImpl implements RosterRepository {
  RosterRepositoryImpl({RosterRemoteDataSource? remoteDataSource})
    : _remote = remoteDataSource ?? RosterRemoteDataSource();

  final RosterRemoteDataSource _remote;

  @override
  Future<WeekOffSchedule> getMyWeekOff({
    required String employeeId,
    required DateTime month,
  }) async {
    final monthParam =
        '${month.year.toString().padLeft(4, '0')}-'
        '${month.month.toString().padLeft(2, '0')}';
    final model = await _remote.getMyWeekOff(
      employeeId: employeeId,
      month: monthParam,
    );
    return WeekOffMapper.toEntity(model, month);
  }

  @override
  Future<List<WorkAssignment>> getMyWorkAssignments({
    required String employeeMongoId,
    required String employeeId,
  }) async {
    final mongo = employeeMongoId.trim();
    final code = employeeId.trim();
    final models = await _remote.getWorkAssignments();
    return models
        .where((m) => _belongsTo(m, mongo: mongo, code: code))
        .where((m) => m.status.toLowerCase() != 'inactive')
        .map(_toEntity)
        .where((e) => e.workCode.isNotEmpty || e.workName.isNotEmpty)
        .toList();
  }

  bool _belongsTo(
    WorkAssignmentModel model, {
    required String mongo,
    required String code,
  }) {
    final ids = {
      model.employeeMongoId,
      model.employeeId,
    }.where((e) => e.isNotEmpty).map((e) => e.toLowerCase()).toSet();
    if (mongo.isNotEmpty && ids.contains(mongo.toLowerCase())) return true;
    if (code.isNotEmpty && ids.contains(code.toLowerCase())) return true;
    return false;
  }

  WorkAssignment _toEntity(WorkAssignmentModel model) {
    String monthKey(String raw) {
      final match = RegExp(r'^(\d{4}-\d{2})').firstMatch(raw);
      return match?.group(1) ?? '';
    }

    return WorkAssignment(
      workCode: model.workCode,
      workName: model.workName,
      startMonth: monthKey(model.startDate),
      endMonth: monthKey(model.endDate),
      weeksOfMonth: model.weeksOfMonth,
      daysOfWeek: model.daysOfWeek,
    );
  }
}
