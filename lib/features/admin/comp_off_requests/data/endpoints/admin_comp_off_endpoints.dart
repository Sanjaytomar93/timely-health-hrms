class AdminCompOffEndpoints {
  const AdminCompOffEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String compOffRequests({
    required String status,
    required String month,
  }) => '$_base/leaves/comp-off-requests?status=$status&month=$month';
}
