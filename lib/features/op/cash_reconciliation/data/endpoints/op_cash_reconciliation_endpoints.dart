class OpCashReconciliationEndpoints {
  const OpCashReconciliationEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String getRevenueAnalytics({
    required String from,
    required String to,
  }) {
    final uri = Uri.parse('$_base/appointment-slots/revenue-analytics');
    return uri.replace(queryParameters: {
      'from': from,
      'to': to,
    }).toString();
  }

  static String saveBankCredit() {
    return '$_base/appointment-slots/save-bank-credit';
  }
}
