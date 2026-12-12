class OpDashboardEndpoints {
  const OpDashboardEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getOpDashboardStats({
    required int trendYear,
    String? apptFrom,
    String? apptTo,
  }) {
    final params = <String, String>{
      'trendYear': '$trendYear',
      if (apptFrom != null && apptFrom.isNotEmpty) 'apptFrom': apptFrom,
      if (apptTo != null && apptTo.isNotEmpty) 'apptTo': apptTo,
    };
    return Uri.parse('$_base/appointment-slots/op-dashboard-stats')
        .replace(queryParameters: params)
        .toString();
  }
}
