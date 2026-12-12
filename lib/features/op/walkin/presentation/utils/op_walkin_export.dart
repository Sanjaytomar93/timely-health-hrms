import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';

export 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart'
    show OpCsvAction;

/// Exporter for Walk-in OP patient records generating CSV tables
/// matching the production OP_Patient_Records schema via [OpCsvDelivery].
class OpWalkinExport {
  const OpWalkinExport._();

  static const List<String> headers = [
    '#',
    'Patient Name',
    'Phone',
    'Address',
    'City',
    'Pincode',
    'Doctor',
    'Booking Type',
    'Appointment Date & Time',
    'Booking Status',
    'Active Status',
    'Services',
    'Clinic Amount',
    'Lab Amount',
    'Pharmacy Amount',
    'Medicine Total',
    'Discount',
    'Offer Applied',
    'Offer Amount',
    'Total Fee',
    'Paid Amount',
    'Balance Amount',
    'Payment Status',
    'Payment Mode',
    'Reason',
    'Referred By Customer',
    'Referred By Doctor',
    'Booked By',
    'Booked By Emp ID',
    'Created At',
    'Registered',
  ];

  static String fileName([DateTime? date]) =>
      'OP_Patient_Records_${OpCsvDelivery.isoDateStamp(date)}.csv';

  static String _clean(dynamic val) {
    if (val == null) return '';
    final text = val.toString().trim();
    if (text.isEmpty ||
        text.toUpperCase() == 'N/A' ||
        text.toLowerCase() == 'null') {
      return '';
    }
    return text;
  }

  static String _numString(dynamic val) {
    if (val == null) return '0';
    final text = val
        .toString()
        .replaceAll('₹', '')
        .replaceAll(',', '')
        .replaceAll('—', '')
        .trim();
    if (text.isEmpty || text.toLowerCase() == 'null') return '0';
    final n = num.tryParse(text);
    if (n != null) {
      return n == n.roundToDouble() ? n.round().toString() : n.toString();
    }
    return text;
  }

  static String _shortDate(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yy = dt.year.toString().substring(2);
    return '$dd/$mm/$yy';
  }

  static String _formatDatePart(dynamic raw) {
    final text = _clean(raw);
    if (text.isEmpty) return '';
    final parsed = DateTime.tryParse(text)?.toLocal();
    if (parsed != null) return _shortDate(parsed);
    final m = RegExp(r'^(\d{1,2})[/ -](\d{1,2})[/ -](\d{2,4})').firstMatch(text);
    if (m != null) {
      final dd = m.group(1)!.padLeft(2, '0');
      final mm = m.group(2)!.padLeft(2, '0');
      var yy = m.group(3)!;
      if (yy.length == 4) yy = yy.substring(2);
      return '$dd/$mm/$yy';
    }
    return text;
  }

  static String _appointmentDateTime(OpWalkinPatientUi p) {
    final b = p.bookingData;
    final datePart = _formatDatePart(b['appointmentDate']);
    final slot = b['slotDetails'] is Map ? b['slotDetails'] as Map : null;
    final start = _clean(slot?['startTime']);
    final end = _clean(slot?['endTime']);
    var timePart = '';
    if (start.isNotEmpty && end.isNotEmpty) {
      timePart = '$start - $end';
    } else if (start.isNotEmpty) {
      timePart = start;
    } else if (p.visitDate.isNotEmpty && p.visitDate != 'N/A') {
      timePart = p.visitDate.replaceAll('–', '-');
    }

    if (datePart.isNotEmpty && timePart.isNotEmpty) {
      return '$datePart $timePart';
    }
    if (datePart.isNotEmpty) return datePart;
    if (timePart.isNotEmpty) return '${p.createdDate} $timePart'.trim();
    return p.createdDate == 'N/A' ? '' : p.createdDate;
  }

  static String _servicesText(Map<String, dynamic> b) {
    final raw = b['services'] ?? b['serviceItems'];
    if (raw is! List) return '';
    final names = <String>[];
    for (final item in raw) {
      if (item is Map) {
        final name = _clean(item['name'] ?? item['serviceName'] ?? item['title']);
        if (name.isNotEmpty) names.add(name);
      } else {
        final name = _clean(item);
        if (name.isNotEmpty) names.add(name);
      }
    }
    return names.join(', ');
  }

  static String _offerAppliedText(Map<String, dynamic> b) {
    final offer = b['offerApplied'];
    if (offer is Map) {
      return _clean(offer['title'] ?? offer['code'] ?? offer['name']);
    }
    return _clean(offer);
  }

  static String _createdAtText(OpWalkinPatientUi p) {
    final raw = _clean(p.bookingData['createdAt'] ?? p.bookingData['bookedAt']);
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt != null) {
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final hh = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '$dd/$mm/${dt.year} $hh:$min';
    }
    return '${p.createdDate} ${p.createdTime}'.trim();
  }

  static String _registeredText(OpWalkinPatientUi p) {
    final raw = _clean(p.bookingData['createdAt'] ?? p.bookingData['bookedAt']);
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt != null) {
      final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final hh = hour12.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      final amPm = dt.hour >= 12 ? 'pm' : 'am';
      return '${_shortDate(dt)} $hh:$min $amPm';
    }
    return '${p.createdDate} ${p.createdTime}'.trim();
  }

  static String _categoryAmount(
    Map<String, dynamic> b,
    String category,
    String fallback,
  ) {
    final cat = b['categoryPayment'];
    if (cat is Map && cat[category] is Map) {
      final node = cat[category] as Map;
      final val = node['paidAmount'] ?? node['amount'];
      if (val != null) return _numString(val);
    }
    return _numString(fallback);
  }

  static String generateCsv(List<OpWalkinPatientUi> patients) {
    if (patients.isEmpty) {
      throw Exception('No records to export');
    }

    final rows = <List<String>>[];
    for (var i = 0; i < patients.length; i++) {
      final p = patients[i];
      final b = p.bookingData;
      final addedBy = b['addedBy'] is Map ? b['addedBy'] as Map : null;

      final doctor = _clean(
        (b['slotDetails'] is Map ? b['slotDetails']['doctorName'] : null) ??
            b['doctorName'],
      );
      final bookingType = _clean(b['bookingType']);
      final bookingStatus = _clean(b['status']);
      final paymentStatus = _clean(b['paymentStatus']);
      final paymentMode = _clean(b['paymentType'] ?? b['paymentMode']);
      final bookedBy = _clean(addedBy?['name']);
      final bookedByEmpId = _clean(addedBy?['empId']);

      rows.add([
        '${i + 1}',
        p.name.trim(),
        p.phone.trim(),
        _clean(b['patientAddress'] ?? b['address']),
        _clean(b['patientCity'] ?? b['city']),
        _clean(b['patientPincode'] ?? b['pincode']),
        doctor.isNotEmpty ? doctor : (p.doctor.isEmpty ? 'N/A' : p.doctor),
        bookingType.isNotEmpty ? bookingType : p.rType,
        _appointmentDateTime(p),
        bookingStatus.isNotEmpty ? bookingStatus : p.status.toLowerCase(),
        p.isActive ? 'Active' : 'Inactive',
        _servicesText(b),
        _categoryAmount(b, 'clinic', p.clinic),
        _categoryAmount(b, 'lab', p.lab),
        _categoryAmount(b, 'pharmacy', p.pharmacy),
        _numString(b['medicineTotal'] ??
            (b['categoryPayment'] is Map &&
                    b['categoryPayment']['pharmacy'] is Map
                ? b['categoryPayment']['pharmacy']['paidAmount']
                : p.pharmacy)),
        _numString(b['discount'] ?? p.discount),
        _offerAppliedText(b),
        _numString(b['offerDeduction'] ?? b['offerAmount'] ?? 0),
        _numString(
          b['finalPayable'] ??
              b['finalPayableAmount'] ??
              b['totalAmount'] ??
              b['totalFee'] ??
              p.total,
        ),
        _numString(b['amountPaid'] ?? p.paid),
        _numString(b['balanceAmount'] ?? p.due),
        paymentStatus.isNotEmpty ? paymentStatus : p.payStatus,
        paymentMode.isNotEmpty ? paymentMode : p.payType.toLowerCase(),
        _clean(b['purpose'] ?? b['reason']),
        _clean(b['referredByCustomer']),
        _clean(b['referredByDoctor']),
        bookedBy.isNotEmpty ? bookedBy : p.bookedBy,
        bookedByEmpId.isNotEmpty ? bookedByEmpId : p.bookedByCode,
        _createdAtText(p),
        _registeredText(p),
      ]);
    }

    return OpCsvDelivery.buildCsv(headers: headers, rows: rows);
  }

  static Future<OpCsvAction?> showActionSheet(BuildContext context) {
    return OpCsvDelivery.showActionSheet(
      context: context,
      title: 'Export OP Patient Records CSV',
      subtitle: 'Download or share walk-in patient records CSV file',
    );
  }

  static Future<String?> export({
    required List<OpWalkinPatientUi> patients,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateCsv(patients);
    final file = fileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }
}
