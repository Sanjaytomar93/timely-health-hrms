class AdminOtClaimFailure implements Exception {
  const AdminOtClaimFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
