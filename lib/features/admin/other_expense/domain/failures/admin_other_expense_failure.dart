class AdminOtherExpenseFailure implements Exception {
  const AdminOtherExpenseFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
