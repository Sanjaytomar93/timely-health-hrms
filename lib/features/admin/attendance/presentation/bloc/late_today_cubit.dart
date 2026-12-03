import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timelay_health/features/admin/attendance/data/repositories_impl/late_today_repository_impl.dart';
import 'package:timelay_health/features/admin/attendance/domain/failures/attendance_records_failure.dart';
import 'package:timelay_health/features/admin/attendance/domain/repositories/late_today_repository.dart';
import 'package:timelay_health/features/admin/attendance/presentation/bloc/late_today_state.dart';

class LateTodayCubit extends Cubit<LateTodayState> {
  LateTodayCubit({LateTodayRepository? repository})
      : _repository = repository ?? LateTodayRepositoryImpl(),
        super(const LateTodayInitial());

  final LateTodayRepository _repository;

  Future<void> load({
    String? date,
    String? month,
    String? fromDate,
    String? toDate,
    bool isRefresh = false,
    bool clearDate = false,
    bool clearMonth = false,
  }) async {
    final String? effectiveDate;
    final String? effectiveFromDate;
    final String? effectiveToDate;
    final String? effectiveMonth;

    if (fromDate != null && toDate != null) {
      effectiveFromDate = fromDate;
      effectiveToDate = toDate;
      effectiveDate = null;
      effectiveMonth = null;
    } else if (date != null) {
      effectiveDate = date;
      effectiveFromDate = null;
      effectiveToDate = null;
      effectiveMonth = null;
    } else if (month != null) {
      effectiveMonth = month.isNotEmpty ? month : null;
      effectiveDate = null;
      effectiveFromDate = null;
      effectiveToDate = null;
    } else {
      effectiveDate = clearDate ? null : state.selectedDate;
      effectiveFromDate = clearDate ? null : state.selectedFromDate;
      effectiveToDate = clearDate ? null : state.selectedToDate;
      effectiveMonth = clearMonth ? null : state.selectedMonth;
    }

    if (!isRefresh && state is LateTodayLoading) return;

    emit(LateTodayLoading(
      ui: isRefresh ? state.ui : state.ui,
      searchQuery: state.searchQuery,
      selectedDate: effectiveDate,
      selectedMonth: effectiveMonth,
      selectedFromDate: effectiveFromDate,
      selectedToDate: effectiveToDate,
    ));

    try {
      final ui = await _repository.getLateRecords(
        date: effectiveDate,
        month: effectiveMonth,
        fromDate: effectiveFromDate,
        toDate: effectiveToDate,
      );

      if (isClosed) return;
      emit(LateTodayLoaded(
        ui: ui,
        searchQuery: state.searchQuery,
        selectedDate: effectiveDate,
        selectedMonth: effectiveMonth,
        selectedFromDate: effectiveFromDate,
        selectedToDate: effectiveToDate,
      ));
    } catch (e) {
      if (isClosed) return;
      final msg = e is AttendanceRecordsFailure
          ? e.message
          : 'Failed to load late attendance records. Please try again.';
      emit(LateTodayFailureState(
        ui: state.ui,
        message: msg,
        searchQuery: state.searchQuery,
        selectedDate: effectiveDate,
        selectedMonth: effectiveMonth,
        selectedFromDate: effectiveFromDate,
        selectedToDate: effectiveToDate,
      ));
    }
  }

  void setSearchQuery(String query) {
    if (state is LateTodayLoaded) {
      emit((state as LateTodayLoaded).copyWith(searchQuery: query));
    }
  }
}
