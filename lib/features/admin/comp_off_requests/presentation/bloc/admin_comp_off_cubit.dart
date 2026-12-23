import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:timelay_health/features/admin/comp_off_requests/data/repositories_impl/admin_comp_off_repository_impl.dart';
import 'package:timelay_health/features/admin/comp_off_requests/domain/failures/admin_comp_off_failure.dart';
import 'package:timelay_health/features/admin/comp_off_requests/domain/usecases/get_admin_comp_off_requests_usecase.dart';
import 'package:timelay_health/features/admin/comp_off_requests/presentation/bloc/admin_comp_off_state.dart';

class AdminCompOffCubit extends Cubit<AdminCompOffState> {
  AdminCompOffCubit({GetAdminCompOffRequestsUseCase? useCase})
    : _useCase =
          useCase ??
          GetAdminCompOffRequestsUseCase(AdminCompOffRepositoryImpl()),
      super(const AdminCompOffInitial());

  final GetAdminCompOffRequestsUseCase _useCase;
  int _requestToken = 0;

  Future<void> load({required String status, required String month}) async {
    final token = ++_requestToken;
    final current = state.data;
    emit(AdminCompOffLoading(currentData: current));

    try {
      final data = await _useCase(status: status, month: month);
      if (isClosed || token != _requestToken) return;
      emit(AdminCompOffLoaded(data));
    } on AdminCompOffFailure catch (e) {
      if (isClosed || token != _requestToken) return;
      emit(AdminCompOffFailureState(e.message, currentData: current));
    } catch (_) {
      if (isClosed || token != _requestToken) return;
      emit(
        AdminCompOffFailureState(
          'Failed to load comp-off requests. Please check your connection and try again.',
          currentData: current,
        ),
      );
    }
  }
}
