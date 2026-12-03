import 'package:timelay_health/features/op/appointments/presentation/models/op_slots_ui.dart';

class OpSlotsResponse {
  const OpSlotsResponse({
    required this.slots,
    required this.count,
  });

  final List<OpSlotUi> slots;
  final int count;

  factory OpSlotsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['slots'];
    final slots = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => OpSlotUi.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <OpSlotUi>[];
    final count = json['count'];
    return OpSlotsResponse(
      slots: slots,
      count: count is num ? count.toInt() : slots.length,
    );
  }
}
