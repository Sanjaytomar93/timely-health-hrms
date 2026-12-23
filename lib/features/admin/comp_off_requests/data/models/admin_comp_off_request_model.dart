class AdminCompOffSummary {
  const AdminCompOffSummary({
    required this.totalRequests,
    required this.pendingCount,
    required this.approvedCount,
    required this.rejectedCount,
  });

  const AdminCompOffSummary.empty()
    : totalRequests = 0,
      pendingCount = 0,
      approvedCount = 0,
      rejectedCount = 0;

  factory AdminCompOffSummary.fromJson(Map<String, dynamic> json) {
    return AdminCompOffSummary(
      totalRequests: _asInt(json['total']),
      pendingCount: _asInt(json['pending']),
      approvedCount: _asInt(json['approved']),
      rejectedCount: _asInt(json['rejected']),
    );
  }

  factory AdminCompOffSummary.fromRequests(
    List<AdminCompOffRequestModel> requests,
  ) {
    var pending = 0;
    var approved = 0;
    var rejected = 0;

    for (final request in requests) {
      switch (request.status.trim().toLowerCase()) {
        case 'approved':
          approved++;
        case 'rejected':
          rejected++;
        default:
          pending++;
      }
    }

    return AdminCompOffSummary(
      totalRequests: requests.length,
      pendingCount: pending,
      approvedCount: approved,
      rejectedCount: rejected,
    );
  }

  final int totalRequests;
  final int pendingCount;
  final int approvedCount;
  final int rejectedCount;
}

class AdminCompOffRequestModel {
  const AdminCompOffRequestModel({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.initials,
    required this.status,
    required this.monthLabel,
    required this.extraDayShort,
    required this.extraDayFull,
    required this.extraHours,
    required this.leaveLabel,
    required this.leaveDate,
    required this.actionTime,
    required this.approverText,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String initials;
  final String status;
  final String monthLabel;
  final String extraDayShort;
  final String extraDayFull;
  final String extraHours;
  final String leaveLabel;
  final String leaveDate;
  final String actionTime;
  final String approverText;

  factory AdminCompOffRequestModel.fromJson(Map<String, dynamic> json) {
    final employee = _asMap(json['employeeDetails']);
    final extra = _asMap(json['extraDayDetails']);
    final leave = _asMap(json['leaveDetails']);
    final name = _asString(
      json['employeeName'],
      _asString(employee['name'], 'Unknown'),
    );
    final status = _normalizeStatus(_asString(json['status'], 'Pending'));
    final approvedBy = _asString(json['approvedBy']);
    final workRaw = _asString(
      extra['date'],
      _asString(json['workDate'], _asString(json['extraDayDate'])),
    );
    final workDate = _parseDate(workRaw);
    final leaveRaw = _asString(
      leave['startDate'],
      _asString(json['leaveDate']),
    );
    final leaveDate = _parseDate(leaveRaw);
    final totalHours = _asNum(extra['totalHours'] ?? json['totalHours']);
    final extraHours = _asNum(extra['extraHours'] ?? json['extraHours']);
    final count = _asNum(json['count'] ?? leave['count']);

    final String approverText;
    if (approvedBy.isNotEmpty && status != 'Pending') {
      approverText = '$status by $approvedBy';
    } else if (status == 'Pending') {
      approverText = 'Pending approval';
    } else {
      approverText = '$status by Admin';
    }

    return AdminCompOffRequestModel(
      id: _asString(json['_id'], _asString(json['id'])),
      employeeId: _asString(
        json['employeeId'],
        _asString(employee['employeeId']),
      ),
      employeeName: name,
      initials: _buildInitials(name),
      status: status,
      monthLabel: workDate == null
          ? '—'
          : '${_months[workDate.month - 1]} ${workDate.year}',
      extraDayShort: workDate == null
          ? _asString(workRaw, '—')
          : '${_shortDays[workDate.weekday - 1]}, ${_months[workDate.month - 1]} ${workDate.day}, ${workDate.year}',
      extraDayFull: _asString(
        extra['day'],
        workDate == null
            ? _asString(workRaw, '—')
            : '${_fullDays[workDate.weekday - 1]}, ${_months[workDate.month - 1]} ${workDate.day}, ${workDate.year}',
      ),
      extraHours: '+${_formatNum(extraHours)}h (${_formatNum(totalHours)}h)',
      leaveLabel: leaveRaw.isEmpty ? 'N/A' : 'Comp-off',
      leaveDate: leaveDate == null
          ? _asString(leaveRaw, '—')
          : '${_formatDay(leaveDate)} (${_formatNum(count)}d)',
      actionTime: _formatTimestamp(
        _asString(
          json['approvedDate'],
          _asString(json['updatedAt'], _asString(json['createdAt'])),
        ),
      ),
      approverText: approverText,
    );
  }
}

class AdminCompOffRequestsResponse {
  const AdminCompOffRequestsResponse({
    required this.summary,
    required this.requests,
  });

  const AdminCompOffRequestsResponse.empty()
    : summary = const AdminCompOffSummary.empty(),
      requests = const [];

  factory AdminCompOffRequestsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['requests'];
    final requests = raw is List
        ? raw
              .whereType<Map>()
              .map((e) => AdminCompOffRequestModel.fromJson(_asMap(e)))
              .toList()
        : const <AdminCompOffRequestModel>[];
    return AdminCompOffRequestsResponse(
      summary: json.containsKey('total')
          ? AdminCompOffSummary.fromJson(json)
          : AdminCompOffSummary.fromRequests(requests),
      requests: requests,
    );
  }

  final AdminCompOffSummary summary;
  final List<AdminCompOffRequestModel> requests;
}

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _shortDays = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _fullDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

DateTime? _parseDate(String raw) {
  if (raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  return parsed.isUtc ? parsed.toLocal() : parsed;
}

int _asInt(dynamic value) => _asNum(value).round();

num _asNum(dynamic value) {
  if (value is num) return value;
  return num.tryParse(value?.toString().trim() ?? '') ?? 0;
}

String _formatNum(num value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

String _formatDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]} ${date.year}';

String _formatTimestamp(String raw) {
  final date = _parseDate(raw);
  if (date == null) return _asString(raw, '—');
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final ampm = date.hour >= 12 ? 'pm' : 'am';
  return '${_formatDay(date)}, ${hour.toString().padLeft(2, '0')}:$minute $ampm';
}

Map<String, dynamic> _asMap(dynamic value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : const <String, dynamic>{};

String _asString(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isNotEmpty ? text : fallback;
}

String _normalizeStatus(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'approved':
      return 'Approved';
    case 'rejected':
      return 'Rejected';
    default:
      return 'Pending';
  }
}

String _buildInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final word = parts.first.toUpperCase();
    return word.length >= 2 ? word.substring(0, 2) : word;
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
