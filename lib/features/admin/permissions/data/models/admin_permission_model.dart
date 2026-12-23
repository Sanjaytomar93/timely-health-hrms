enum PermissionDecision { reject, approve }

class AdminPermissionResponse {
  const AdminPermissionResponse({
    required this.summary,
    required this.permissions,
  });

  final AdminPermissionSummary summary;
  final List<AdminPermissionModel> permissions;

  factory AdminPermissionResponse.fromJson(Map<String, dynamic> json) {
    final rawPermissions = json['permissions'];
    return AdminPermissionResponse(
      summary: AdminPermissionSummary.fromJson(_asMap(json['stats'])),
      permissions: rawPermissions is List
          ? rawPermissions
                .whereType<Map>()
                .map((item) => AdminPermissionModel.fromJson(_asMap(item)))
                .toList()
          : const [],
    );
  }
}

class AdminPermissionSummary {
  const AdminPermissionSummary({
    required this.total,
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  const AdminPermissionSummary.empty()
    : total = 0,
      pending = 0,
      approved = 0,
      rejected = 0;

  final int total;
  final int pending;
  final int approved;
  final int rejected;

  factory AdminPermissionSummary.fromJson(Map<String, dynamic> json) =>
      AdminPermissionSummary(
        total: _asInt(json['total']),
        pending: _asInt(json['pending']),
        approved: _asInt(json['approved']),
        rejected: _asInt(json['rejected']),
      );
}

class AdminPermissionModel {
  const AdminPermissionModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.reason,
    required this.durationMinutes,
    required this.status,
    required this.createdAt,
    required this.startTime,
    required this.endTime,
    required this.department,
    required this.designation,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String reason;
  final int durationMinutes;
  final String status;
  final String createdAt;
  final String startTime;
  final String endTime;
  final String department;
  final String designation;

  factory AdminPermissionModel.fromJson(Map<String, dynamic> json) {
    final employee = _asMap(json['employeeDetails']);
    return AdminPermissionModel(
      id: _asString(json['_id']),
      employeeId: _asString(
        json['employeeId'],
        _asString(employee['employeeId']),
      ),
      employeeName: _asString(
        json['employeeName'],
        _asString(employee['name']),
      ),
      reason: _asString(json['reason']),
      durationMinutes: _asInt(json['duration']),
      status: _asString(json['status']),
      createdAt: _asString(json['createdAt']),
      startTime: _asString(json['startTime']),
      endTime: _asString(json['endTime']),
      department: _asString(employee['department']),
      designation: _asString(employee['designation']),
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : const <String, dynamic>{};

String _asString(dynamic value, [String fallback = '']) =>
    value?.toString().trim().isNotEmpty == true
    ? value.toString().trim()
    : fallback;

int _asInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
