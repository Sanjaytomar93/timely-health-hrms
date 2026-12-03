class OpSlotsEndpoints {
  const OpSlotsEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getAppointmentSlots({
    required String date,
    String? doctorId,
    String? dayOfWeek,
  }) {
    return Uri.parse('$_base/appointment-slots')
        .replace(
          queryParameters: {
            'date': date,
            if (doctorId != null && doctorId.isNotEmpty) 'doctorId': doctorId,
            if (dayOfWeek != null && dayOfWeek.isNotEmpty)
              'dayOfWeek': dayOfWeek,
          },
        )
        .toString();
  }

  static String createSlotUrl() => '$_base/appointment-slots';

  static String deleteSlot(String id) => '$_base/appointment-slots/$id';
}
