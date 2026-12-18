class OpDashboardEndpoints {
  const OpDashboardEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getOpDashboardStats({
    required int trendYear,
    String? timeFilter,
    String? search,
  }) {
    final params = <String, String>{
      'trendYear': '$trendYear',
      if (timeFilter != null &&
          timeFilter.isNotEmpty &&
          timeFilter != 'All')
        'timeFilter': timeFilter,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    return Uri.parse('$_base/appointment-slots/op-dashboard-stats')
        .replace(queryParameters: params)
        .toString();
  }
}
