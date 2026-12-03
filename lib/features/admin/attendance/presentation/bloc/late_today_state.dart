import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/admin/attendance/presentation/models/late_today_ui.dart';

abstract class LateTodayState extends Equatable {
  const LateTodayState({
    required this.ui,
    this.searchQuery = '',
    this.selectedDate,
    this.selectedMonth,
    this.selectedFromDate,
    this.selectedToDate,
  });

  final LateTodayUi ui;
  final String searchQuery;
  final String? selectedDate;
  final String? selectedMonth;
  final String? selectedFromDate;
  final String? selectedToDate;

  @override
  List<Object?> get props => [
        ui,
        searchQuery,
        selectedDate,
        selectedMonth,
        selectedFromDate,
        selectedToDate,
      ];
}

class LateTodayInitial extends LateTodayState {
  const LateTodayInitial() : super(ui: LateTodayUi.empty);
}

class LateTodayLoading extends LateTodayState {
  const LateTodayLoading({
    required super.ui,
    super.searchQuery,
    super.selectedDate,
    super.selectedMonth,
    super.selectedFromDate,
    super.selectedToDate,
  });
}

class LateTodayLoaded extends LateTodayState {
  const LateTodayLoaded({
    required super.ui,
    super.searchQuery,
    super.selectedDate,
    super.selectedMonth,
    super.selectedFromDate,
    super.selectedToDate,
  });

  LateTodayLoaded copyWith({
    LateTodayUi? ui,
    String? searchQuery,
    String? selectedDate,
    String? selectedMonth,
    String? selectedFromDate,
    String? selectedToDate,
  }) {
    return LateTodayLoaded(
      ui: ui ?? this.ui,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedFromDate: selectedFromDate ?? this.selectedFromDate,
      selectedToDate: selectedToDate ?? this.selectedToDate,
    );
  }
}

class LateTodayFailureState extends LateTodayState {
  const LateTodayFailureState({
    required super.ui,
    required this.message,
    super.searchQuery,
    super.selectedDate,
    super.selectedMonth,
    super.selectedFromDate,
    super.selectedToDate,
  });

  final String message;

  @override
  List<Object?> get props => [
        ui,
        message,
        searchQuery,
        selectedDate,
        selectedMonth,
        selectedFromDate,
        selectedToDate,
      ];
}
