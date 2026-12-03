class AdminOtherExpenseEndpoints {
  const AdminOtherExpenseEndpoints._();

  static const String _base = 'https://api.timelyhealth.in/api';

  static String allOtherExpenses({
    int page = 1,
    int limit = 10,
    String? month,
    String? year,
  }) {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    if (month != null && month.trim().isNotEmpty) {
      params['month'] = month.trim();
    }
    if (year != null && year.trim().isNotEmpty) {
      params['year'] = year.trim();
    }
    return Uri.parse('$_base/expense/allotherexpenses')
        .replace(queryParameters: params)
        .toString();
  }

  static String updateOtherExpenseStatus(String id) =>
      '$_base/expense/updateotherexpensestatus/${Uri.encodeComponent(id)}';

  static String deleteOtherExpense(String id) =>
      '$_base/expense/deleteotherexpense/${Uri.encodeComponent(id)}';

  static const String addOtherExpense = '$_base/expense/addotherexpense';

  static const String allCategories = '$_base/expense/allexpensecategories';

  static const String addCategory = '$_base/expense/addexpensecategory';

  static String updateCategory(String id) =>
      '$_base/expense/updateexpensecategory/${Uri.encodeComponent(id)}';

  static String deleteCategory(String id) =>
      '$_base/expense/deleteexpensecategory/${Uri.encodeComponent(id)}';
}
