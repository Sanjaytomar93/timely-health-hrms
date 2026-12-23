class AdminVisitDataEndpoints {
  const AdminVisitDataEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allVisits({required String month}) => Uri.parse(
    '$_base/call-data/all',
  ).replace(queryParameters: {'month': month}).toString();

  static String allVisitTargets({required String month}) => Uri.parse(
    '$_base/visit-targets/all',
  ).replace(queryParameters: {'month': month}).toString();

  static const String setVisitTarget = '$_base/visit-targets/set';

  static String deleteVisitTarget(String id) =>
      '$_base/visit-targets/delete/${Uri.encodeComponent(id)}';

  static String deleteVisit(String id) =>
      '$_base/call-data/delete/${Uri.encodeComponent(id)}';
}
