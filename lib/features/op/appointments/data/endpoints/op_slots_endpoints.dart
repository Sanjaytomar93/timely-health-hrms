class OpSlotsEndpoints {
  const OpSlotsEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getAppointmentSlots({
    String? date,
    String? doctorId,
    String? dayOfWeek,
    String? status,
    String? shift,
    bool today = false,
  }) {
    final params = <String, String>{
      if (today) 'today': 'true',
      if (!today && date != null && date.isNotEmpty) 'date': date,
      if (doctorId != null && doctorId.isNotEmpty) 'doctorId': doctorId,
      if (dayOfWeek != null && dayOfWeek.isNotEmpty) 'dayOfWeek': dayOfWeek,
      if (status != null && status.isNotEmpty) 'status': status,
      if (shift != null && shift.isNotEmpty) 'shift': shift,
    };
    return Uri.parse('$_base/appointment-slots/')
        .replace(queryParameters: params.isEmpty ? null : params)
        .toString();
  }

  static String createSlotUrl() => '$_base/appointment-slots';

  static String deleteSlot(String id) => '$_base/appointment-slots/$id';
}
