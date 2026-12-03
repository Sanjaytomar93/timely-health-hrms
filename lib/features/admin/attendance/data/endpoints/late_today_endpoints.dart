class LateTodayEndpoints {
  const LateTodayEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String lateToday({
    String? date,
    String? month,
    String? fromDate,
    String? toDate,
  }) {
    final params = <String, String>{};

    final hasRange = fromDate != null &&
        fromDate.trim().isNotEmpty &&
        toDate != null &&
        toDate.trim().isNotEmpty;

    if (hasRange) {
      params['fromDate'] = fromDate.trim();
      params['toDate'] = toDate.trim();
      params['today'] = 'null';
    } else if (date != null && date.trim().isNotEmpty && date.trim() != 'null') {
      params['today'] = date.trim();
      params['fromDate'] = date.trim();
      params['toDate'] = date.trim();
    } else {
      params['today'] = 'null';
    }

    if (month != null &&
        month.trim().isNotEmpty &&
        month.trim() != 'null' &&
        !hasRange &&
        (date == null || date.trim().isEmpty || date.trim() == 'null')) {
      params['month'] = month.trim();
    }

    return Uri.parse('$_base/attendance/latetoday')
        .replace(queryParameters: params)
        .toString();
  }
}
