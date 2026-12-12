class OpWalkinEndpoints {
  const OpWalkinEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getAllInactiveBookings() =>
      '$_base/appointment-slots/getallinactivebookings';

  static String saveInvoice() => '$_base/appointment-slots/save-invoice';

  static String sendInvoice() => '$_base/appointment-slots/send-invoice';

  static String uploadPrescription(String bookingId) =>
      '$_base/appointment-slots/upload-prescription/$bookingId';

  static String saveVitals(String bookingId) =>
      '$_base/appointment-slots/vitals/$bookingId';

  static String toggleActive(String bookingId) =>
      '$_base/appointment-slots/toggle-active/$bookingId';

  static String deleteBooking(String bookingId) =>
      '$_base/appointment-slots/delete-booking/$bookingId';

  static String updateOp(String bookingId) =>
      '$_base/appointment-slots/updateop/$bookingId';

  static String updateBooking(String bookingId) =>
      '$_base/appointment-slots/$bookingId';

  static String book() => '$_base/appointment-slots/book';

  static String getBookingsByPhone(String phone) {
    return Uri.parse('$_base/appointment-slots/getallbookings').replace(
      queryParameters: {
        'phone': phone,
        'page': '1',
        'limit': '1',
      },
    ).toString();
  }

  /// Relative invoice paths (`/uploads/...`) need host without `/api`.
  static String get _host => _base.replaceFirst(RegExp(r'/api/?$'), '');

  static String resolveInvoiceUrl(String url) {
    final u = url.trim();
    if (u.isEmpty) return '';
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    return '$_host${u.startsWith('/') ? '' : '/'}$u';
  }

  static String resolveFileUrl(String url) => resolveInvoiceUrl(url);

  static String getAllBookings({
    String? apptFrom,
    String? apptTo,
    String? revenueCategory,
    bool summary = true,
    bool opOnly = true,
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
    // Match React OP Management — only OP (isOP) bookings in cards + table
    if (opOnly) params['opOnly'] = '1';
    if (summary) params['summary'] = 'true';
    return Uri.parse(
      '$_base/appointment-slots/getallbookings',
    ).replace(queryParameters: params.isNotEmpty ? params : null).toString();
  }
}

class OpWalkinDateRange {
  const OpWalkinDateRange._();

  static (String?, String?) forPeriod(String period, {DateTime? now}) {
    final source = now ?? DateTime.now();
    final today = DateTime(source.year, source.month, source.day);

    switch (period) {
      case 'Today':
        final day = _formatYmd(today);
        return (day, day);
      case 'Yesterday':
        final day = _formatYmd(today.subtract(const Duration(days: 1)));
        return (day, day);
      case 'This Week':
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return (_formatYmd(monday), _formatYmd(today));
      case 'Last 7 Days':
        return (
          _formatYmd(today.subtract(const Duration(days: 6))),
          _formatYmd(today),
        );
      case 'This Month':
        return (
          _formatYmd(DateTime(today.year, today.month, 1)),
          _formatYmd(DateTime(today.year, today.month + 1, 0)),
        );
      case 'Last Month':
        return (
          _formatYmd(DateTime(today.year, today.month - 1, 1)),
          _formatYmd(DateTime(today.year, today.month, 0)),
        );
      case 'This Year':
        return (
          _formatYmd(DateTime(today.year, 1, 1)),
          _formatYmd(DateTime(today.year, 12, 31)),
        );
      case 'All':
      default:
        return (null, null);
    }
  }

  static String _formatYmd(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
