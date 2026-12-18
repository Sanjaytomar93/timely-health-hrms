class OpOnlineBookingEndpoints {
  const OpOnlineBookingEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getOnlineBookings({
    String? apptFrom,
    String? apptTo,
    String? revenueCategory,
    bool summary = true,
  }) {
    final params = <String, String>{};
    if (apptFrom != null && apptFrom.isNotEmpty) {
      params['apptFrom'] = apptFrom;
    }
    if (apptTo != null && apptTo.isNotEmpty) {
      params['apptTo'] = apptTo;
    }
    if (revenueCategory != null &&
        revenueCategory.isNotEmpty &&
        revenueCategory != 'All') {
      params['revenueCategory'] = revenueCategory;
    }
    if (summary) params['summary'] = 'true';
    return Uri.parse(
      '$_base/appointment-slots/getonlinebookings',
    ).replace(queryParameters: params.isNotEmpty ? params : null).toString();
  }

  static String updateBookingStatus(String bookingId) =>
      '$_base/appointment-slots/booking-status/$bookingId';
}
