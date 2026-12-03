import 'package:flutter/material.dart';

class ExpenseCategoryItem {
  const ExpenseCategoryItem({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String colorHex;

  Color get color => parseHexColor(colorHex, fallbackName: name);

  ExpenseCategoryItem copyWith({
    String? id,
    String? name,
    String? colorHex,
  }) {
    return ExpenseCategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  factory ExpenseCategoryItem.fromApiJson(Map<String, dynamic> json) {
    return ExpenseCategoryItem(
      id: AdminOtherExpenseItem._asId(json['_id'] ?? json['id']),
      name: AdminOtherExpenseItem._asStr(json['name'] ?? json['category']),
      colorHex: AdminOtherExpenseItem._asStr(
        json['color'],
        fallback: '#8b5cf6',
      ),
    );
  }

  static Color parseHexColor(String raw, {String fallbackName = ''}) {
    final cleaned = raw.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return switch (fallbackName.toLowerCase()) {
      'curry' => const Color(0xFFEC4899),
      'others' => const Color(0xFF3B82F6),
      'office supplies' => const Color(0xFFEC4899),
      'utility' => const Color(0xFF8B5CF6),
      'employee welfare' => const Color(0xFFEF4444),
      'travel' => const Color(0xFF64748B),
      _ => const Color(0xFF8B5CF6),
    };
  }
}

enum OtherExpenseStatus {
  pending,
  submitted,
  verified,
  settled;

  String get label => switch (this) {
        OtherExpenseStatus.pending => 'Pending',
        OtherExpenseStatus.submitted => 'Submitted',
        OtherExpenseStatus.verified => 'Verified',
        OtherExpenseStatus.settled => 'Settled',
      };

  static OtherExpenseStatus fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'settled' || 'paid' => OtherExpenseStatus.settled,
      'verified' => OtherExpenseStatus.verified,
      'submitted' => OtherExpenseStatus.submitted,
      _ => OtherExpenseStatus.pending,
    };
  }
}

class AdminOtherExpenseItem {
  const AdminOtherExpenseItem({
    required this.id,
    required this.employeeName,
    required this.employeeId,
    required this.title,
    required this.description,
    required this.category,
    required this.amount,
    required this.paymentMode,
    required this.dateTime,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
  });

  final String id;
  final String employeeName;
  final String employeeId;
  final String title;
  final String description;
  final String category;
  final double amount;
  final String paymentMode;
  final DateTime dateTime;
  final DateTime createdAt;
  final DateTime updatedAt;
  final OtherExpenseStatus status;

  bool get isSettled => status == OtherExpenseStatus.settled;

  String get initial {
    final trimmed = employeeName.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?';
  }

  String get formattedAmount => formatInr(amount);

  String get formattedDate => formatDateOnly(dateTime);

  String get formattedTime => formatTimeOnly(dateTime);

  String get formattedCreatedAt =>
      '${formatDateOnly(createdAt)}, ${formatTimeOnly(createdAt)}';

  String get formattedUpdatedAt =>
      '${formatDateOnly(updatedAt)}, ${formatTimeOnly(updatedAt)}';

  String get footerLabel => '$formattedDate • $paymentMode • $formattedTime';

  static String formatDateOnly(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  static String formatTimeOnly(DateTime d) {
    final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$hh:$mm $period';
  }

  AdminOtherExpenseItem copyWith({
    String? id,
    String? employeeName,
    String? employeeId,
    String? title,
    String? description,
    String? category,
    double? amount,
    String? paymentMode,
    DateTime? dateTime,
    DateTime? createdAt,
    DateTime? updatedAt,
    OtherExpenseStatus? status,
  }) {
    return AdminOtherExpenseItem(
      id: id ?? this.id,
      employeeName: employeeName ?? this.employeeName,
      employeeId: employeeId ?? this.employeeId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      paymentMode: paymentMode ?? this.paymentMode,
      dateTime: dateTime ?? this.dateTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeName': employeeName,
        'employeeId': employeeId,
        'title': title,
        'description': description,
        'category': category,
        'amount': amount,
        'paymentMode': paymentMode,
        'dateTime': dateTime.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'status': status.name,
      };

  factory AdminOtherExpenseItem.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0.0;
    final parsedDate = DateTime.tryParse(json['dateTime']?.toString() ?? '') ??
        DateTime.now();
    final parsedCreated =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? parsedDate;
    final parsedUpdated =
        DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? parsedCreated;

    return AdminOtherExpenseItem(
      id: (json['id'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? '').toString(),
      employeeId: (json['employeeId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? 'Others').toString(),
      amount: amount,
      paymentMode: (json['paymentMode'] ?? 'Cash').toString(),
      dateTime: parsedDate,
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
      status: OtherExpenseStatus.fromString(json['status']?.toString()),
    );
  }

  factory AdminOtherExpenseItem.fromApiJson(Map<String, dynamic> json) {
    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

    final details = asMap(json['employeeDetails']);
    final employeeMap = asMap(json['employee']);
    final populatedEmpId = asMap(json['employeeId']);
    final empObj = details.isNotEmpty
        ? details
        : (employeeMap.isNotEmpty ? employeeMap : populatedEmpId);

    final empId = _asStr(
      json['employeeId'] is Map
          ? (populatedEmpId['employeeId'] ??
              populatedEmpId['code'] ??
              populatedEmpId['_id'])
          : json['employeeId'],
    ).isNotEmpty
        ? _asStr(
            json['employeeId'] is Map
                ? (populatedEmpId['employeeId'] ??
                    populatedEmpId['code'] ??
                    populatedEmpId['_id'])
                : json['employeeId'],
          )
        : _asStr(empObj['employeeId'] ?? empObj['code']);

    final empName = _asStr(
      empObj['name'] ??
          empObj['fullName'] ??
          json['employeeName'] ??
          json['name'] ??
          (empId.isNotEmpty ? empId : 'Employee'),
    );

    final title = _asStr(
      json['expenseName'] ??
          json['title'] ??
          json['purpose'] ??
          json['name'],
    );
    final reason = _asStr(
      json['reason'] ??
          json['description'] ??
          json['remark'] ??
          json['note'],
    );
    final category = _asStr(
      json['category'] ?? json['expenseCategory'] ?? json['type'],
      fallback: 'Others',
    );
    final paymentMode = _asStr(
      json['paymentMode'] ?? json['paymentMethod'] ?? json['mode'],
      fallback: 'Cash',
    );

    final amount = _asDouble(json['amount'] ?? json['totalAmount']);
    final created = _asDate(json['createdAt']) ?? DateTime.now();
    final date = _asDate(json['date'] ?? json['expenseDate']) ?? created;
    final updated = _asDate(json['updatedAt']) ?? created;
    final statusRaw = (json['paymentStatus'] ?? json['status'] ?? 'Pending')
        .toString();

    return AdminOtherExpenseItem(
      id: _asId(json['_id'] ?? json['id']),
      employeeName: empName,
      employeeId: empId,
      title: title.isNotEmpty ? title : category,
      description: reason,
      category: category,
      amount: amount,
      paymentMode: paymentMode,
      dateTime: date,
      createdAt: created,
      updatedAt: updated,
      status: OtherExpenseStatus.fromString(statusRaw),
    );
  }

  static String _asStr(dynamic value, {String fallback = ''}) {
    if (value == null || value is Map || value is List) return fallback;
    final s = value.toString().trim();
    return s.isEmpty ? fallback : s;
  }

  static String _asId(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    if (value is Map) {
      final oid =
          value[r'$oid'] ?? value['_id'] ?? value['id'] ?? value['oid'];
      return oid?.toString().trim() ?? '';
    }
    return value.toString().trim();
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.isUtc ? value.toLocal() : value;
    if (value is String) {
      final parsed = DateTime.tryParse(value.trim());
      if (parsed == null) return null;
      return parsed.isUtc ? parsed.toLocal() : parsed;
    }
    if (value is Map) {
      final raw = value[r'$date'] ?? value['date'];
      return _asDate(raw);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt()).toLocal();
    }
    return null;
  }

  static String formatInr(double value) {
    final fixed = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '₹${_withCommas(fixed)}';
  }

  static String _withCommas(String raw) {
    final parts = raw.split('.');
    final whole = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      final fromEnd = whole.length - i;
      buf.write(whole[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(',');
    }
    if (parts.length > 1) return '${buf.toString()}.${parts[1]}';
    return buf.toString();
  }
}
