class AdminOtherExpenseResponse {
  const AdminOtherExpenseResponse({
    required this.expenses,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final List<Map<String, dynamic>> expenses;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory AdminOtherExpenseResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['data'] ??
        json['expenses'] ??
        json['otherExpenses'] ??
        json['records'] ??
        json['result'];
    final expenses = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'] as Map)
        : const <String, dynamic>{};

    int asInt(dynamic v, int fallback) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }

    final total = asInt(
      pagination['total'] ?? json['total'] ?? json['count'],
      expenses.length,
    );
    final page = asInt(pagination['page'] ?? json['page'], 1);
    final limit = asInt(pagination['limit'] ?? json['limit'], 10);
    final totalPages = asInt(
      pagination['totalPages'] ??
          pagination['pages'] ??
          json['totalPages'] ??
          json['pages'],
      1,
    );

    return AdminOtherExpenseResponse(
      expenses: expenses,
      total: total,
      page: page,
      limit: limit,
      totalPages: totalPages,
    );
  }
}
