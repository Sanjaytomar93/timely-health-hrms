class AdminOtClaimsEndpoints {
  const AdminOtClaimsEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allClaims({
    int page = 1,
    int limit = 10,
    String? fromDate,
    String? toDate,
  }) {
    final queryParameters = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    if (fromDate != null) queryParameters['fromDate'] = fromDate;
    if (toDate != null) queryParameters['toDate'] = toDate;
    return Uri.parse(
      '$_base/employees/allotclaimed',
    ).replace(queryParameters: queryParameters).toString();
  }

  static String updateClaimStatus(String id) =>
      '$_base/employees/update-otclaimedstatus/${Uri.encodeComponent(id)}';

  static String deleteClaim(String id) =>
      '$_base/employees/delete-claim/${Uri.encodeComponent(id)}';
}
