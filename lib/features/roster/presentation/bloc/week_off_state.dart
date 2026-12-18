import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/roster/presentation/models/week_off_ui_model.dart';
import 'package:timelay_health/features/roster/presentation/models/work_schedule_ui_model.dart';

sealed class WeekOffState extends Equatable {
  const WeekOffState({
    required this.month,
    this.weekOff,
    WorkScheduleUiModel? work,
  }) : _work = work;

  /// First day of the selected month.
  final DateTime month;
  final WeekOffUiModel? weekOff;
  final WorkScheduleUiModel? _work;

  WorkScheduleUiModel get work => _work ?? WorkScheduleUiModel.empty;

  @override
  List<Object?> get props => [month, weekOff, work];
}

class WeekOffInitial extends WeekOffState {
  const WeekOffInitial({required super.month});
}

class WeekOffLoading extends WeekOffState {
  const WeekOffLoading({required super.month, super.weekOff, super.work});
}

class WeekOffLoaded extends WeekOffState {
  const WeekOffLoaded({
    required super.month,
    required WeekOffUiModel weekOff,
    super.work,
  }) : super(weekOff: weekOff);
}

class WeekOffFailureState extends WeekOffState {
  const WeekOffFailureState(
    this.message, {
    required super.month,
    super.weekOff,
    super.work,
  });

  final String message;

  @override
  List<Object?> get props => [message, ...super.props];
}
