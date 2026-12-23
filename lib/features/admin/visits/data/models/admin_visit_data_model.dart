class AdminVisitDataResponse {
  const AdminVisitDataResponse({required this.stats, required this.visits});

  factory AdminVisitDataResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final visits = rawData is List
        ? rawData
              .whereType<Map>()
              .map(
                (item) => AdminVisitDataItem.fromJson(
                  item.map((key, value) => MapEntry(key.toString(), value)),
                ),
              )
              .toList()
        : <AdminVisitDataItem>[];
    final rawStats = json['stats'];
    return AdminVisitDataResponse(
      stats: AdminVisitDataStats.fromJson(
        rawStats is Map
            ? rawStats.map((key, value) => MapEntry(key.toString(), value))
            : const {},
      ),
      visits: visits,
    );
  }

  final AdminVisitDataStats stats;
  final List<AdminVisitDataItem> visits;
}

class AdminVisitDataStats {
  const AdminVisitDataStats({
    required this.totalVisits,
    required this.pendingVisits,
    required this.leadVisits,
    required this.rejectedVisits,
  });

  const AdminVisitDataStats.empty()
    : totalVisits = 0,
      pendingVisits = 0,
      leadVisits = 0,
      rejectedVisits = 0;

  factory AdminVisitDataStats.fromJson(Map<String, dynamic> json) =>
      AdminVisitDataStats(
        totalVisits: _asInt(json['totalVisits']),
        pendingVisits: _asInt(json['pendingVisits']),
        leadVisits: _asInt(json['leadVisits']),
        rejectedVisits: _asInt(json['rejectedVisits']),
      );

  final int totalVisits;
  final int pendingVisits;
  final int leadVisits;
  final int rejectedVisits;
}

class AdminVisitDataItem {
  const AdminVisitDataItem({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.centerName,
    required this.clientName,
    required this.contact,
    required this.address,
    required this.addressLink,
    required this.visited,
    required this.followedDate,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    required this.remarks,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  factory AdminVisitDataItem.fromJson(Map<String, dynamic> json) {
    final employee = json['employeeDetails'];
    final location = json['employeeLocation'];
    final employeeMap = employee is Map
        ? employee.map((key, value) => MapEntry(key.toString(), value))
        : const <String, dynamic>{};
    final locationMap = location is Map
        ? location.map((key, value) => MapEntry(key.toString(), value))
        : const <String, dynamic>{};
    return AdminVisitDataItem(
      id: _asString(json['_id']),
      employeeId: _asString(json['employeeId']).isNotEmpty
          ? _asString(json['employeeId'])
          : _asString(employeeMap['employeeId']),
      employeeName: _asString(employeeMap['name']).isNotEmpty
          ? _asString(employeeMap['name'])
          : _asString(json['employeeName']),
      centerName: _asString(json['centerName']),
      clientName: _asString(json['clientName']),
      contact: _asString(json['contact']),
      address: _asString(json['address']),
      addressLink: _asString(json['addressLink']),
      visited: _asString(json['visited']),
      followedDate: _asString(json['followedDate']),
      createdAt: _asString(json['createdAt']),
      updatedAt: _asString(json['updatedAt']),
      status: _asString(json['status']),
      remarks: _asString(json['remarks']),
      latitude: _asDouble(locationMap['latitude']),
      longitude: _asDouble(locationMap['longitude']),
      accuracy: _asDouble(locationMap['accuracy']),
    );
  }

  final String id;
  final String employeeId;
  final String employeeName;
  final String centerName;
  final String clientName;
  final String contact;
  final String address;
  final String addressLink;
  final String visited;
  final String followedDate;
  final String createdAt;
  final String updatedAt;
  final String status;
  final String remarks;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
}

class AdminVisitTargetsResponse {
  const AdminVisitTargetsResponse({required this.targets});

  factory AdminVisitTargetsResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return AdminVisitTargetsResponse(
      targets: rawData is List
          ? rawData
                .whereType<Map>()
                .map(
                  (item) => AdminVisitTargetItem.fromJson(
                    item.map((key, value) => MapEntry(key.toString(), value)),
                  ),
                )
                .toList()
          : const [],
    );
  }

  final List<AdminVisitTargetItem> targets;
}

class AdminVisitTargetItem {
  const AdminVisitTargetItem({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.month,
    required this.target,
  });

  factory AdminVisitTargetItem.fromJson(Map<String, dynamic> json) =>
      AdminVisitTargetItem(
        id: _asString(json['_id']),
        employeeId: _asString(json['employeeId']),
        employeeName: _asString(json['employeeName']),
        month: _asString(json['month']),
        target: _asInt(json['target']),
      );

  final String id;
  final String employeeId;
  final String employeeName;
  final String month;
  final int target;
}

String _asString(Object? value) => value?.toString().trim() ?? '';

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

double? _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
