class AdminPermissionFailure implements Exception {
  const AdminPermissionFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
