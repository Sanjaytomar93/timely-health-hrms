class OpRevenueTargetItem {
  final String id;
  final String category;
  final int month;
  final int year;
  final double amount;
  final int footFall;
  final double achieved;
  final double diff;
  final String status;
  final String? savedAt;

  const OpRevenueTargetItem({
    required this.id,
    required this.category,
    required this.month,
    required this.year,
    required this.amount,
    required this.footFall,
    this.achieved = 0,
    this.diff = 0,
    this.status = 'PENDING',
    this.savedAt,
  });

  factory OpRevenueTargetItem.fromJson(Map<String, dynamic> json) {
    return OpRevenueTargetItem(
      id: json['_id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      month: (json['month'] as num?)?.toInt() ?? 0,
      year: (json['year'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      footFall: (json['footFall'] as num?)?.toInt() ?? 0,
      achieved: (json['achieved'] as num?)?.toDouble() ?? 0.0,
      diff: (json['diff'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'PENDING',
      savedAt: json['savedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'category': category,
      'month': month,
      'year': year,
      'amount': amount,
      'footFall': footFall,
      'achieved': achieved,
      'diff': diff,
      'status': status,
      if (savedAt != null) 'savedAt': savedAt,
    };
  }
}

class OpRevenueTargetsApiResponse {
  final bool success;
  final List<OpRevenueTargetItem> targets;
  final int count;

  const OpRevenueTargetsApiResponse({
    required this.success,
    required this.targets,
    required this.count,
  });

  factory OpRevenueTargetsApiResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['targets'] ?? json['data'];
    final targetsList = <OpRevenueTargetItem>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          targetsList.add(OpRevenueTargetItem.fromJson(item));
        }
      }
    }
    return OpRevenueTargetsApiResponse(
      success: json['success'] == true,
      targets: targetsList,
      count: (json['count'] as num?)?.toInt() ?? targetsList.length,
    );
  }
}
