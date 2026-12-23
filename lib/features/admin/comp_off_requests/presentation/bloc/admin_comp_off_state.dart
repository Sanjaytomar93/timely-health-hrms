import 'package:equatable/equatable.dart';
import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';

abstract class AdminCompOffState extends Equatable {
  const AdminCompOffState({required this.data});

  final AdminCompOffRequestsResponse data;

  @override
  List<Object?> get props => [data];
}

class AdminCompOffInitial extends AdminCompOffState {
  const AdminCompOffInitial()
    : super(data: const AdminCompOffRequestsResponse.empty());
}

class AdminCompOffLoading extends AdminCompOffState {
  const AdminCompOffLoading({required AdminCompOffRequestsResponse currentData})
    : super(data: currentData);
}

class AdminCompOffLoaded extends AdminCompOffState {
  const AdminCompOffLoaded(AdminCompOffRequestsResponse data)
    : super(data: data);
}

class AdminCompOffFailureState extends AdminCompOffState {
  const AdminCompOffFailureState(
    this.message, {
    required AdminCompOffRequestsResponse currentData,
  }) : super(data: currentData);

  final String message;

  @override
  List<Object?> get props => [message, data];
}
