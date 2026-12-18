class WorkAssignmentModel {
  const WorkAssignmentModel({
    required this.employeeMongoId,
    required this.employeeId,
    required this.workCode,
    required this.workName,
    required this.startDate,
    required this.endDate,
    required this.weeksOfMonth,
    required this.daysOfWeek,
    required this.status,
  });

  final String employeeMongoId;
  final String employeeId;
  final String workCode;
  final String workName;
  final String startDate;
  final String endDate;
  final List<int> weeksOfMonth;
  final List<int> daysOfWeek;
  final String status;

  factory WorkAssignmentModel.fromJson(Map<String, dynamic> json) {
    final workType = json['workType'] is Map
        ? Map<String, dynamic>.from(json['workType'] as Map)
        : const <String, dynamic>{};
    final assignment = json['assignment'] is Map
        ? Map<String, dynamic>.from(json['assignment'] as Map)
        : json;

    final rawEmp = assignment['employeeId'];
    var mongoId = '';
    var empCode = '';
    if (rawEmp is Map) {
      mongoId = (rawEmp['_id'] ?? rawEmp['id'] ?? '').toString().trim();
      empCode = (rawEmp['employeeId'] ?? '').toString().trim();
    } else {
      mongoId = rawEmp?.toString().trim() ?? '';
    }

    List<int> ints(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()))
          .whereType<int>()
          .toList();
    }

    return WorkAssignmentModel(
      employeeMongoId: mongoId,
      employeeId: empCode,
      workCode: (workType['workCode'] ?? assignment['workCode'] ?? '')
          .toString()
          .trim(),
      workName: (workType['workName'] ?? assignment['workName'] ?? '')
          .toString()
          .trim(),
      startDate: (assignment['startDate'] ?? '').toString().trim(),
      endDate: (assignment['endDate'] ?? '').toString().trim(),
      weeksOfMonth: ints(assignment['weeksOfMonth']),
      daysOfWeek: ints(assignment['daysOfWeek']),
      status: (assignment['status'] ?? '').toString().trim(),
    );
  }
}

class WorkAssignmentsResponseModel {
  const WorkAssignmentsResponseModel({
    required this.success,
    required this.data,
  });

  final bool success;
  final List<WorkAssignmentModel> data;

  factory WorkAssignmentsResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return WorkAssignmentsResponseModel(
      success: json['success'] as bool? ?? false,
      data: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (e) => WorkAssignmentModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
    );
  }
}
