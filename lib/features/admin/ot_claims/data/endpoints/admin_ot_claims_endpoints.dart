class AdminOtClaimsEndpoints {
  const AdminOtClaimsEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allClaims({int page = 1, int limit = 10}) => Uri.parse(
    '$_base/employees/allotclaimed',
  ).replace(queryParameters: {'page': '$page', 'limit': '$limit'}).toString();

  static String updateClaimStatus(String id) =>
      '$_base/employees/update-otclaimedstatus/${Uri.encodeComponent(id)}';

  static String deleteClaim(String id) =>
      '$_base/employees/delete-claim/${Uri.encodeComponent(id)}';
}
