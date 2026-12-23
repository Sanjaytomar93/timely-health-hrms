class PermissionRecordModel {
  const PermissionRecordModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.reason,
    required this.duration,
    required this.status,
    required this.createdAt,
    this.startTime,
    this.endTime,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String reason;
  final int duration;
  final String status;
  final DateTime? createdAt;
  final DateTime? startTime;
  final DateTime? endTime;

  factory PermissionRecordModel.fromJson(Map<String, dynamic> json) {
    DateTime? timestamp(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '');

    final rawDuration = json['duration'];
    return PermissionRecordModel(
      id: (json['_id'] ?? json['id'])?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      duration: rawDuration is num
          ? rawDuration.toInt()
          : int.tryParse(rawDuration?.toString() ?? '') ?? 0,
      status: json['status']?.toString() ?? 'PENDING',
      createdAt: timestamp('createdAt'),
      startTime: timestamp('startTime'),
      endTime: timestamp('endTime'),
    );
  }
}
