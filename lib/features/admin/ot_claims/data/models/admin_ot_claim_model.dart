class AdminOtClaimsResponse {
  const AdminOtClaimsResponse({required this.summary, required this.claims});

  final AdminOtClaimsSummary summary;
  final List<AdminOtClaimModel> claims;

  factory AdminOtClaimsResponse.fromJson(Map<String, dynamic> json) {
    final rawClaims = json['claims'];
    return AdminOtClaimsResponse(
      summary: AdminOtClaimsSummary.fromJson(_asMap(json['summary'])),
      claims: rawClaims is List
          ? rawClaims
                .whereType<Map>()
                .map((item) => AdminOtClaimModel.fromJson(_asMap(item)))
                .toList()
          : const [],
    );
  }
}

class AdminOtClaimsSummary {
  const AdminOtClaimsSummary({
    required this.totalClaims,
    required this.totalOtHours,
    required this.pendingCount,
    required this.approvedCount,
    required this.rejectedCount,
  });

  const AdminOtClaimsSummary.empty()
    : totalClaims = 0,
      totalOtHours = 0,
      pendingCount = 0,
      approvedCount = 0,
      rejectedCount = 0;

  final int totalClaims;
  final double totalOtHours;
  final int pendingCount;
  final int approvedCount;
  final int rejectedCount;

  factory AdminOtClaimsSummary.fromJson(Map<String, dynamic> json) =>
      AdminOtClaimsSummary(
        totalClaims: _asInt(json['totalClaims']),
        totalOtHours: _asDouble(json['totalOTHours']),
        pendingCount: _asInt(json['pendingCount']),
        approvedCount: _asInt(json['approvedCount']),
        rejectedCount: _asInt(json['rejectedCount']),
      );
}

class AdminOtClaimModel {
  const AdminOtClaimModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.formattedDate,
    required this.formattedOtHours,
    required this.otHours,
    required this.reason,
    required this.status,
    required this.otAmount,
    required this.multiplier,
    required this.approvedBy,
    required this.approvedAt,
    required this.email,
    required this.department,
    required this.salaryPerMonth,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String date;
  final String formattedDate;
  final String formattedOtHours;
  final double otHours;
  final String reason;
  final String status;
  final double otAmount;
  final double multiplier;
  final String approvedBy;
  final String approvedAt;
  final String email;
  final String department;
  final double salaryPerMonth;

  factory AdminOtClaimModel.fromJson(Map<String, dynamic> json) {
    final employee = _asMap(json['employeeDetails']);
    return AdminOtClaimModel(
      id: _asString(json['_id']),
      employeeId: _asString(
        json['employeeId'],
        _asString(employee['employeeId']),
      ),
      employeeName: _asString(
        json['employeeName'],
        _asString(employee['name']),
      ),
      date: _asString(json['date']),
      formattedDate: _asString(json['formattedDate']),
      formattedOtHours: _asString(json['formattedOTHours']),
      otHours: _asDouble(json['otHours']),
      reason: _asString(json['reason']),
      status: _asString(json['status']),
      otAmount: _asDouble(json['otAmount']),
      multiplier: _asDouble(json['multiplier'], 1),
      approvedBy: _asString(json['approvedBy']),
      approvedAt: _asString(json['approvedAt']),
      email: _asString(employee['email']),
      department: _asString(employee['department']),
      salaryPerMonth: _asDouble(employee['salaryPerMonth']),
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : const <String, dynamic>{};

String _asString(dynamic value, [String fallback = '']) =>
    value?.toString().trim() ?? fallback;

int _asInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

double _asDouble(dynamic value, [double fallback = 0]) => value is num
    ? value.toDouble()
    : double.tryParse(value?.toString() ?? '') ?? fallback;
