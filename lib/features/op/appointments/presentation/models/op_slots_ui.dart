import 'package:flutter/material.dart';

enum OpSlotStatus { available, booked, blocked }

class OpSlotUi {
  const OpSlotUi({
    required this.id,
    required this.number,
    required this.startTime,
    required this.endTime,
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.durationMins,
    required this.bufferMins,
    required this.fee,
    required this.shift,
    required this.day,
    required this.status,
    this.date = '',
  });

  final String id;
  final int number;
  final String startTime;
  final String endTime;
  final String doctorId;
  final String doctorName;
  final String specialization;
  final int durationMins;
  final int bufferMins;
  final int fee;
  final String shift; // Morning / Evening
  final String day;
  final OpSlotStatus status;
  final String date; // YYYY-MM-DD or empty for weekly templates

  String get timeRange => '$startTime - $endTime';
  String get durationLabel => '$durationMins Mins (+${bufferMins}m)';
  String get feeLabel => '₹$fee';
  String get statusLabel => switch (status) {
        OpSlotStatus.available => 'Open',
        OpSlotStatus.booked => 'Booked',
        OpSlotStatus.blocked => 'Blocked',
      };

  Color get statusColor => switch (status) {
        OpSlotStatus.available => const Color(0xFF10B981),
        OpSlotStatus.booked => const Color(0xFF2563EB),
        OpSlotStatus.blocked => const Color(0xFFF59E0B),
      };

  Color get statusTint => switch (status) {
        OpSlotStatus.available => const Color(0xFFECFDF5),
        OpSlotStatus.booked => const Color(0xFFEFF6FF),
        OpSlotStatus.blocked => const Color(0xFFFFFBEB),
      };

  OpSlotUi copyWith({OpSlotStatus? status, String? day, String? date}) =>
      OpSlotUi(
        id: id,
        number: number,
        startTime: startTime,
        endTime: endTime,
        doctorId: doctorId,
        doctorName: doctorName,
        specialization: specialization,
        durationMins: durationMins,
        bufferMins: bufferMins,
        fee: fee,
        shift: shift,
        day: day ?? this.day,
        status: status ?? this.status,
        date: date ?? this.date,
      );

  factory OpSlotUi.fromJson(Map<String, dynamic> json) {
    final statusRaw = (json['status'] ?? 'available').toString().toLowerCase();
    final status = switch (statusRaw) {
      'booked' => OpSlotStatus.booked,
      'blocked' => OpSlotStatus.blocked,
      _ => OpSlotStatus.available,
    };
    final shiftRaw = (json['shift'] ?? '').toString().toLowerCase();
    final shift = shiftRaw.contains('evening') ? 'Evening' : 'Morning';
    return OpSlotUi(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      number: json['slotNumber'] is num
          ? (json['slotNumber'] as num).toInt()
          : int.tryParse('${json['slotNumber']}') ?? 0,
      startTime: (json['startTime'] ?? '').toString(),
      endTime: (json['endTime'] ?? '').toString(),
      doctorId: () {
        final raw = json['doctorId'];
        if (raw is Map) {
          return (raw['_id'] ?? raw['id'] ?? '').toString();
        }
        return (raw ?? '').toString();
      }(),
      doctorName: (json['doctorName'] ?? '').toString(),
      specialization: (json['doctorSpecialization'] ?? '').toString(),
      durationMins: json['duration'] is num
          ? (json['duration'] as num).toInt()
          : int.tryParse('${json['duration']}') ?? 0,
      bufferMins: json['gap'] is num
          ? (json['gap'] as num).toInt()
          : int.tryParse('${json['gap']}') ?? 0,
      fee: json['consultationFee'] is num
          ? (json['consultationFee'] as num).toInt()
          : int.tryParse('${json['consultationFee']}') ?? 0,
      shift: shift,
      day: (json['dayOfWeek'] ?? '').toString(),
      status: status,
      date: (json['date'] ?? '').toString().trim(),
    );
  }

  static Map<String, dynamic> buildCreateSlotPayload({
    required String dayOfWeek,
    required String date,
    required String startTime,
    required String endTime,
    required String startTime24,
    required String endTime24,
    required String shift,
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required int duration,
    required int gap,
    required int consultationFee,
    required int slotNumber,
    String status = 'available',
    String type = 'op',
    String patientName = '',
    String patientPhone = '',
    String patientAge = '',
    String patientGender = 'Male',
    String patientAddress = '',
    String purpose = '',
    String notes = 'Manual custom slot',
    String paymentStatus = 'Pending',
  }) {
    return {
      'dayOfWeek': dayOfWeek,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'startTime24': startTime24,
      'endTime24': endTime24,
      'shift': shift,
      'status': status,
      'type': type,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorSpecialization': doctorSpecialization,
      'duration': duration,
      'gap': gap,
      'consultationFee': consultationFee,
      'slotNumber': slotNumber,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'patientAge': patientAge,
      'patientGender': patientGender,
      'patientAddress': patientAddress,
      'purpose': purpose,
      'notes': notes,
      'paymentStatus': paymentStatus,
    };
  }
}

class OpSlotDoctorChip {
  const OpSlotDoctorChip({
    required this.id,
    required this.name,
    required this.slotCount,
    required this.color,
    this.specialization = '',
    this.fee = 500,
  });

  final String id;
  final String name;
  final int slotCount;
  final Color color;
  final String specialization;
  final int fee;

  String get initials {
    final clean =
        name.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '');
    final parts = clean.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'DR';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
