import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

abstract class AdminShiftRepository {
  Future<AdminShiftUi> getAssignments();
  Future<void> assignShift(Map<String, dynamic> payload);
  Future<void> createShift(Map<String, dynamic> payload);
  Future<void> deleteShift(String id);
}
