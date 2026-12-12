import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

class OpDoctorUi {
  const OpDoctorUi({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.specialization,
    required this.qualification,
    required this.experienceYrs,
    required this.fee,
    required this.scheduleDays,
    required this.startTime,
    required this.endTime,
    required this.active,
    required this.joinedAt,
    required this.avatarColor,
    this.address = '',
    this.password = '',
    this.validity,
  });

  final String id;
  final String name;
  final String phone;
  final String email;
  final String specialization;
  final String qualification;
  final int experienceYrs;
  final int fee;
  final List<String> scheduleDays;
  final String startTime;
  final String endTime;
  final bool active;
  final String joinedAt;
  final Color avatarColor;
  final String address;
  final String password;
  final String? validity;

  String get scheduleTime {
    if (startTime.isEmpty && endTime.isEmpty) return 'Not set';
    if (endTime.isEmpty) return startTime;
    if (startTime.isEmpty) return endTime;
    return '$startTime - $endTime';
  }

  String get initials {
    final cleaned = name
        .replaceFirst(RegExp(r'^dr\.?\s*', caseSensitive: false), '')
        .trim();
    final parts =
        cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'DR';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get feeLabel => '₹$fee';
  String get experienceLabel => '$experienceYrs yrs';
  String get statusLabel => active ? 'ACTIVE' : 'INACTIVE';
  String get validityLabel {
    final v = (validity ?? '').trim();
    return v.isEmpty ? '—' : v;
  }

  factory OpDoctorUi.fromJson(Map<String, dynamic> json) {
    final id = _str(json, '_id');
    final availableTime = _str(json, 'availableTime');
    final timeParts = availableTime.split(RegExp(r'\s*-\s*'));
    final days = (json['availableDays'] is List)
        ? (json['availableDays'] as List)
            .map((d) => _dayShort(d?.toString() ?? ''))
            .where((d) => d.isNotEmpty)
            .toList()
        : const <String>[];

    return OpDoctorUi(
      id: id,
      name: _str(json, 'name', fallback: 'Unknown Doctor'),
      phone: _str(json, 'phone'),
      email: _str(json, 'email'),
      specialization: _str(json, 'specialization', fallback: 'General'),
      qualification: _str(json, 'qualification'),
      experienceYrs: _num(json['experience']),
      fee: _num(json['consultationFee']),
      scheduleDays: days,
      startTime: timeParts.isNotEmpty ? timeParts.first.trim() : '',
      endTime: timeParts.length > 1 ? timeParts.last.trim() : '',
      active: _str(json, 'status').toLowerCase() == 'active',
      joinedAt: _formatJoined(_str(json, 'createdAt')),
      avatarColor: _avatarColor(id),
      address: _str(json, 'address'),
      password: _str(json, 'password'),
      validity: _parseValidity(json),
    );
  }

  OpDoctorUi copyWith({
    String? name,
    String? phone,
    String? email,
    String? specialization,
    String? qualification,
    int? experienceYrs,
    int? fee,
    List<String>? scheduleDays,
    String? startTime,
    String? endTime,
    bool? active,
    String? joinedAt,
    String? address,
    String? password,
    String? validity,
  }) {
    return OpDoctorUi(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      specialization: specialization ?? this.specialization,
      qualification: qualification ?? this.qualification,
      experienceYrs: experienceYrs ?? this.experienceYrs,
      fee: fee ?? this.fee,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      active: active ?? this.active,
      joinedAt: joinedAt ?? this.joinedAt,
      avatarColor: avatarColor,
      address: address ?? this.address,
      password: password ?? this.password,
      validity: validity ?? this.validity ?? '',
    );
  }

  static Color specializationColor(String value) {
    switch (value.toLowerCase()) {
      case 'gynecologist':
        return OpColors.pink;
      case 'orthopedic':
        return OpColors.purple;
      case 'cardiologist':
        return OpColors.orange;
      default:
        return OpColors.blue;
    }
  }

  static Color specializationTint(String value) {
    switch (value.toLowerCase()) {
      case 'gynecologist':
        return OpColors.pinkTint;
      case 'orthopedic':
        return OpColors.purpleTint;
      case 'cardiologist':
        return OpColors.orangeTint;
      default:
        return OpColors.blueTint;
    }
  }
}

class OpDoctorsUi {
  const OpDoctorsUi({
    required this.specializations,
    required this.doctors,
  });

  final List<String> specializations;
  final List<OpDoctorUi> doctors;

  static const weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static const timeSlots = [
    '06:00 AM',
    '06:30 AM',
    '07:00 AM',
    '07:30 AM',
    '08:00 AM',
    '08:30 AM',
    '09:00 AM',
    '09:30 AM',
    '10:00 AM',
    '10:30 AM',
    '11:00 AM',
    '11:30 AM',
    '12:00 PM',
    '12:30 PM',
    '01:00 PM',
    '01:30 PM',
    '02:00 PM',
    '02:30 PM',
    '03:00 PM',
    '03:30 PM',
    '04:00 PM',
    '04:30 PM',
    '05:00 PM',
    '05:30 PM',
    '06:00 PM',
    '06:30 PM',
    '07:00 PM',
    '07:30 PM',
    '08:00 PM',
    '08:30 PM',
    '09:00 PM',
    '09:30 PM',
    '10:00 PM',
  ];

  static const List<String> defaultSpecializations = [
    'Cardiologist',
    'Dermatologist',
    'Endocrinologist',
    'Gastroenterologist',
    'General Medicine',
    'General Physician',
    'Gynecologist',
    'Neurologist',
    'Ophthalmologist',
    'Orthopedic',
    'Pediatrician',
    'Psychiatrist',
    'Pulmonologist',
    'Radiologist',
    'Surgeon',
    'Urologist',
  ];

  static OpDoctorsUi get demo => const OpDoctorsUi(
        specializations: defaultSpecializations,
        doctors: [],
      );
}

String _str(Map<String, dynamic> json, String key, {String fallback = ''}) {
  final value = json[key]?.toString().trim();
  return value == null || value.isEmpty ? fallback : value;
}

int _num(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;

String _dayShort(String value) {
  switch (value.trim().toLowerCase()) {
    case 'monday':
    case 'mon':
      return 'Mon';
    case 'tuesday':
    case 'tue':
      return 'Tue';
    case 'wednesday':
    case 'wed':
      return 'Wed';
    case 'thursday':
    case 'thu':
      return 'Thu';
    case 'friday':
    case 'fri':
      return 'Fri';
    case 'saturday':
    case 'sat':
      return 'Sat';
    case 'sunday':
    case 'sun':
      return 'Sun';
    default:
      return '';
  }
}

String _formatJoined(String raw) {
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = parsed.hour % 12 == 0 ? 12 : parsed.hour % 12;
  final minute = parsed.minute.toString().padLeft(2, '0');
  final amPm = parsed.hour >= 12 ? 'pm' : 'am';
  return '${parsed.day.toString().padLeft(2, '0')} '
      '${months[parsed.month - 1]} ${parsed.year} $hour:$minute $amPm';
}

String _parseValidity(Map<String, dynamic> json) {
  for (final key in const [
    'validity',
    'validityDate',
    'validTill',
    'validUntil',
    'expiryDate',
  ]) {
    final raw = _str(json, key);
    if (raw.isEmpty) continue;
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${parsed.day.toString().padLeft(2, '0')} '
        '${months[parsed.month - 1]} ${parsed.year}';
  }
  return '';
}

Color _avatarColor(String id) {
  const colors = [
    Color(0xFF3B82F6),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
    Color(0xFF6366F1),
  ];
  return colors[id.hashCode.abs() % colors.length];
}
