class AdminCompOffFailure implements Exception {
  const AdminCompOffFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
