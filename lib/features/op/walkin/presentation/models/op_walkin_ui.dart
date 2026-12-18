import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_ui.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

class OpWalkinPatientUi {
  const OpWalkinPatientUi({
    required this.index,
    required this.pid,
    required this.createdDate,
    required this.createdTime,
    required this.name,
    required this.age,
    required this.gender,
    required this.phone,
    required this.doctor,
    required this.visitDate,
    required this.rType,
    required this.status,
    required this.clinic,
    required this.lab,
    required this.pharmacy,
    required this.total,
    required this.discount,
    required this.due,
    required this.paid,
    required this.payType,
    required this.payStatus,
    required this.referredCustomer,
    required this.referredDoctor,
    required this.bookedBy,
    required this.bookedByCode,
    this.bookingId = '',
    this.invoiceUrl = '',
    this.prescriptionUrl = '',
    this.bookingData = const <String, dynamic>{},
  });

  final int index;
  final String pid;
  final String createdDate;
  final String createdTime;
  final String name;
  final int age;
  final String gender;
  final String phone;
  final String doctor;
  final String visitDate;
  final String rType;
  final String status;
  final String clinic;
  final String lab;
  final String pharmacy;
  final String total;
  final String discount;
  final String due;
  final String paid;
  final String payType;
  final String payStatus;
  final String referredCustomer;
  final String referredDoctor;
  final String bookedBy;
  final String bookedByCode;
  final String bookingId;
  final String invoiceUrl;
  final String prescriptionUrl;
  final Map<String, dynamic> bookingData;

  bool get hasInvoice => invoiceUrl.trim().isNotEmpty;
  bool get hasPrescription => prescriptionUrl.trim().isNotEmpty;

  bool get isLabBilling {
    final d = doctor.trim();
    final noDoctor =
        d.isEmpty || d == 'N/A' || d.toUpperCase().contains('DIRECT LAB');
    if (!noDoctor) return false;
    final labItems = bookingData['labItems'];
    final labTotal = double.tryParse('${bookingData['labTotal'] ?? 0}') ?? 0;
    if ((labItems is List && labItems.isNotEmpty) || labTotal > 0) return true;
    final labAmt = double.tryParse(lab.replaceAll(RegExp(r'[₹,\s]'), '')) ?? 0;
    return labAmt > 0;
  }

  bool get isActive {
    final v = bookingData['isActive'];
    if (v is bool) return v;
    if (v == null) return true;
    return '$v'.toLowerCase() != 'false';
  }

  OpWalkinPatientUi copyWith({
    String? status,
    String? invoiceUrl,
    String? prescriptionUrl,
  }) {
    return OpWalkinPatientUi(
      index: index,
      pid: pid,
      createdDate: createdDate,
      createdTime: createdTime,
      name: name,
      age: age,
      gender: gender,
      phone: phone,
      doctor: doctor,
      visitDate: visitDate,
      rType: rType,
      status: status ?? this.status,
      clinic: clinic,
      lab: lab,
      pharmacy: pharmacy,
      total: total,
      discount: discount,
      due: due,
      paid: paid,
      payType: payType,
      payStatus: payStatus,
      referredCustomer: referredCustomer,
      referredDoctor: referredDoctor,
      bookedBy: bookedBy,
      bookedByCode: bookedByCode,
      bookingId: bookingId,
      invoiceUrl: invoiceUrl ?? this.invoiceUrl,
      prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
      bookingData: bookingData,
    );
  }

  OpWalkinPatientUi copyWithBooking({
    required Map<String, dynamic> bookingData,
    String? status,
    String? invoiceUrl,
    String? prescriptionUrl,
  }) {
    return OpWalkinPatientUi(
      index: index,
      pid: pid,
      createdDate: createdDate,
      createdTime: createdTime,
      name: name,
      age: age,
      gender: gender,
      phone: phone,
      doctor: doctor,
      visitDate: visitDate,
      rType: rType,
      status: status ?? this.status,
      clinic: clinic,
      lab: lab,
      pharmacy: pharmacy,
      total: total,
      discount: discount,
      due: due,
      paid: paid,
      payType: payType,
      payStatus: payStatus,
      referredCustomer: referredCustomer,
      referredDoctor: referredDoctor,
      bookedBy: bookedBy,
      bookedByCode: bookedByCode,
      bookingId: bookingId,
      invoiceUrl: invoiceUrl ?? this.invoiceUrl,
      prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
      bookingData: bookingData,
    );
  }

  static double _itemDiscAmt(Map s) {
    final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
    final disc = double.tryParse('${s['discount'] ?? 0}') ?? 0;
    if (disc <= 0) return 0;
    final type = '${s['discountType'] ?? '₹'}';
    final amt = type.contains('%') ? price * disc / 100 : disc;
    return amt.clamp(0, price).toDouble();
  }

  static double _sumListDisc(dynamic raw) {
    if (raw is! List) return 0;
    var sum = 0.0;
    for (final s in raw) {
      if (s is Map) sum += _itemDiscAmt(s);
    }
    return sum;
  }

  static String _fmtDisc(String short, double v) {
    if (v <= 0) return '$short —';
    final n = v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);
    return '$short ₹$n';
  }

  /// Clinic / Lab / Pharmacy discounts (React `getCategoryDiscounts`).
  static (double, double, double) categoryDiscountAmounts(
    Map<String, dynamic> json,
  ) => _categoryDiscountsOf(json);

  static (double, double, double) _categoryDiscountsOf(
    Map<String, dynamic> json,
  ) {
    var clinic = 0.0, lab = 0.0, pharmacy = 0.0;
    final services = json['services'] ?? json['serviceItems'];
    if (services is List) {
      for (final s in services) {
        if (s is! Map) continue;
        final map = Map<String, dynamic>.from(s);
        final cat = (map['category'] ?? '').toString().toLowerCase();
        final amt = _itemDiscAmt(map);
        if (cat == 'lab') {
          lab += amt;
        } else if (cat == 'pharmacy') {
          pharmacy += amt;
        } else {
          clinic += amt;
        }
      }
    }
    lab += _sumListDisc(json['labItems']);
    pharmacy += _sumListDisc(json['medicineItems']);

    final bookDisc = double.tryParse('${json['discount'] ?? 0}') ?? 0;
    if (bookDisc > 0) {
      final bookType = '${json['discountType'] ?? '₹'}';
      if (bookType.contains('%')) {
        final sub =
            double.tryParse(
              '${json['subtotal'] ?? json['finalPayable'] ?? json['totalAmount'] ?? 0}',
            ) ??
            0;
        clinic += sub * bookDisc / 100;
      } else {
        clinic += bookDisc;
      }
    }
    return (clinic, lab, pharmacy);
  }

  (String, String, String) get categoryDiscounts {
    final d = _categoryDiscountsOf(bookingData);
    return (_fmtDisc('C', d.$1), _fmtDisc('L', d.$2), _fmtDisc('P', d.$3));
  }

  /// React `getCategoryStatuses` — Paid / Partial / Due / Empty per category.
  (String, String, String) get categoryStatuses {
    final s = _categoryStatusesOf(bookingData);
    return (
      s['clinic'] ?? 'Empty',
      s['lab'] ?? 'Empty',
      s['pharmacy'] ?? 'Empty',
    );
  }

  static double _svcPaidNet(Map s) {
    final net = _itemNetOf(s);
    final ps = (s['paymentStatus'] ?? '').toString().toLowerCase();
    if (ps == 'paid') return net;
    final paid = double.tryParse('${s['paidAmount'] ?? 0}') ?? 0;
    return paid.clamp(0, net).toDouble();
  }

  static bool _hasExplicitMode(List items) {
    for (final s in items) {
      if (s is! Map) continue;
      final m = (s['paymentMode'] ?? '').toString().trim().toLowerCase();
      if (m.isNotEmpty && m != 'n/a') return true;
    }
    return false;
  }

  static Map<String, String> _categoryStatusesOf(Map<String, dynamic> json) {
    final bd = _amountBreakdown(json);
    final amounts = {'clinic': bd.$1, 'lab': bd.$2, 'pharmacy': bd.$3};
    final stored = json['categoryPayment'] is Map
        ? Map<String, dynamic>.from(json['categoryPayment'] as Map)
        : <String, dynamic>{};
    final bookingPaid =
        (json['paymentStatus'] ?? '').toString().toLowerCase() == 'paid';
    final result = <String, String>{};

    for (final cat in ['clinic', 'lab', 'pharmacy']) {
      final amt = amounts[cat] ?? 0;
      if (amt <= 0) {
        result[cat] = 'Empty';
        continue;
      }

      var paidAmt = 0.0;
      var hasExplicit = false;

      if (cat == 'clinic') {
        final raw = json['serviceItems'] ?? json['services'];
        final list = raw is List
            ? raw.whereType<Map>().where((s) {
                final c = (s['category'] ?? '').toString().toLowerCase();
                return c != 'lab' && c != 'pharmacy';
              }).toList()
            : <Map>[];
        hasExplicit = _hasExplicitMode(list);
        if (hasExplicit && list.isNotEmpty) {
          for (final s in list) {
            paidAmt += _svcPaidNet(s);
          }
        } else {
          final node = stored['clinic'];
          paidAmt = node is Map
              ? (double.tryParse('${node['paidAmount'] ?? 0}') ?? 0)
              : 0;
        }
      } else if (cat == 'lab') {
        final list = json['labItems'] is List
            ? (json['labItems'] as List).whereType<Map>().toList()
            : <Map>[];
        if (list.isNotEmpty) {
          hasExplicit = _hasExplicitMode(list);
          if (hasExplicit) {
            for (final s in list) {
              paidAmt += _svcPaidNet(s);
            }
          } else {
            final node = stored['lab'];
            paidAmt = node is Map
                ? (double.tryParse('${node['paidAmount'] ?? 0}') ?? 0)
                : 0;
          }
        } else {
          final node = stored['lab'];
          paidAmt = node is Map
              ? (double.tryParse('${node['paidAmount'] ?? 0}') ?? 0)
              : 0;
        }
      } else {
        final list = json['medicineItems'] is List
            ? (json['medicineItems'] as List).whereType<Map>().toList()
            : <Map>[];
        if (list.isNotEmpty) {
          hasExplicit = _hasExplicitMode(list);
          if (hasExplicit) {
            for (final s in list) {
              paidAmt += _svcPaidNet(s);
            }
          } else {
            final node = stored['pharmacy'];
            paidAmt = node is Map
                ? (double.tryParse('${node['paidAmount'] ?? 0}') ?? 0)
                : 0;
          }
        } else {
          final node = stored['pharmacy'];
          paidAmt = node is Map
              ? (double.tryParse('${node['paidAmount'] ?? 0}') ?? 0)
              : 0;
        }
      }

      if (!hasExplicit && bookingPaid && paidAmt <= 0 && amt > 0) {
        paidAmt = amt;
      }

      if (paidAmt >= amt - 0.5) {
        result[cat] = 'Paid';
      } else if (paidAmt > 0) {
        result[cat] = 'Partial';
      } else {
        result[cat] = 'Due';
      }
    }
    return result;
  }

  static double _itemNetOf(Map s) {
    final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
    return (price - _itemDiscAmt(s)).clamp(0, double.infinity).toDouble();
  }

  static double _itemDueOf(Map s, {bool useExplicitDue = false}) {
    final net = _itemNetOf(s);
    if (useExplicitDue && s.containsKey('dueAmount')) {
      final explicit = double.tryParse('${s['dueAmount']}') ?? 0;
      return explicit.clamp(0, double.infinity).toDouble();
    }
    var paid = double.tryParse('${s['paidAmount'] ?? 0}') ?? 0;
    final ps = (s['paymentStatus'] ?? '').toString().toLowerCase();
    if (paid <= 0 && ps == 'paid') paid = net;
    return (net - paid).clamp(0, double.infinity).toDouble();
  }

  static double _finalPayableOf(Map<String, dynamic> json) {
    final finalPay =
        double.tryParse(
          '${json['finalPayable'] ?? json['finalPayableAmount'] ?? json['grandTotal'] ?? json['totalAmount'] ?? 0}',
        ) ??
        0;
    if (finalPay > 0) return finalPay;
    final bd = _amountBreakdown(json);
    final bookDisc = double.tryParse('${json['discount'] ?? 0}') ?? 0;
    final bookType = '${json['discountType'] ?? '₹'}';
    final sub = bd.$1 + bd.$2 + bd.$3;
    final disc = bookType.contains('%') ? sub * bookDisc / 100 : bookDisc;
    return (sub - disc).clamp(0, double.infinity).toDouble();
  }

  /// React `getBookingPaidInfo` — item dues first, else booking status.
  static ({double finalPay, double paid, double balance, String status})
  _bookingPaidInfo(Map<String, dynamic> json) {
    final finalPay = _finalPayableOf(json);
    if (finalPay <= 0) {
      return (finalPay: 0, paid: 0, balance: 0, status: 'Due');
    }

    var totalDue = 0.0;
    var hasExplicitDue = false;

    final labItems = json['labItems'];
    if (labItems is List && labItems.isNotEmpty) {
      for (final s in labItems) {
        if (s is Map) totalDue += _itemDueOf(s, useExplicitDue: true);
      }
      hasExplicitDue = true;
    }

    final medItems = json['medicineItems'];
    if (medItems is List && medItems.isNotEmpty) {
      for (final s in medItems) {
        if (s is Map) totalDue += _itemDueOf(s, useExplicitDue: true);
      }
      hasExplicitDue = true;
    }

    final rawSvc = json['serviceItems'] ?? json['services'];
    if (rawSvc is List && rawSvc.isNotEmpty) {
      var clinicDue = 0.0;
      var hasClinicExplicit = false;
      for (final s in rawSvc) {
        if (s is! Map) continue;
        final map = Map<String, dynamic>.from(s);
        final cat = (map['category'] ?? '').toString().toLowerCase();
        if (cat == 'lab' || cat == 'pharmacy') continue;
        clinicDue += _itemDueOf(map);
        if (map.containsKey('dueAmount') ||
            map.containsKey('paidAmount') ||
            (map['paymentStatus'] ?? '').toString().toLowerCase() == 'paid') {
          hasClinicExplicit = true;
        }
      }
      if (hasClinicExplicit) {
        totalDue += clinicDue;
        hasExplicitDue = true;
      }
    }

    double paid;
    double balance;
    final rawBookingPs = (json['paymentStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final bookingAmountPaid =
        double.tryParse(
          '${json['amountPaid'] ?? json['partialAmount'] ?? 0}',
        ) ??
        0;

    if (hasExplicitDue) {
      balance = totalDue;
      paid = (finalPay - balance).clamp(0, double.infinity).toDouble();
      // Edit/referral glitch: items unpaid but booking still Paid → trust booking
      if (rawBookingPs == 'paid' && paid < finalPay - 0.5) {
        paid = finalPay;
        balance = 0;
      } else if (bookingAmountPaid >= finalPay - 0.5 &&
          bookingAmountPaid > 0 &&
          paid < finalPay - 0.5) {
        paid = finalPay;
        balance = 0;
      }
    } else {
      var status = (json['paymentStatus'] ?? 'Due').toString();
      if (status == 'Pending') status = 'Due';
      if (status == 'Paid') {
        paid = finalPay;
        balance = 0;
      } else if (status == 'Partial') {
        paid = bookingAmountPaid;
        balance = (finalPay - paid).clamp(0, double.infinity).toDouble();
      } else {
        paid = 0;
        balance = finalPay;
      }
    }

    var status = 'Due';
    if (paid >= finalPay - 0.5 && paid > 0) {
      status = 'Paid';
    } else if (paid > 0) {
      status = 'Partial';
    } else if (rawBookingPs == 'paid') {
      status = 'Paid';
      paid = finalPay;
      balance = 0;
    }

    return (finalPay: finalPay, paid: paid, balance: balance, status: status);
  }

  static String _fmtMoney(double v) {
    if (v == v.roundToDouble()) return '₹${v.toInt()}';
    return '₹${v.toStringAsFixed(2)}';
  }

  /// Payment modes are collected from paid item rows so the customer card can
  /// accurately show split receipts such as CASH/ONLINE after a due is cleared.
  static String _paymentModesOf(Map<String, dynamic> json) {
    final modes = <String>[];
    void collect(dynamic source) {
      if (source is! List) return;
      for (final raw in source) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        final paid = double.tryParse('${item['paidAmount'] ?? 0}') ?? 0;
        final mode = (item['paymentMode'] ?? '').toString().trim();
        if (paid <= 0 || mode.isEmpty || mode.toLowerCase() == 'n/a') continue;
        final label = mode.toUpperCase();
        if (!modes.contains(label)) modes.add(label);
      }
    }

    collect(json['services'] ?? json['serviceItems']);
    collect(json['labItems']);
    collect(json['medicineItems']);
    if (modes.isNotEmpty) return modes.join('/');

    final fallback = (json['paymentType'] ?? json['paymentMode'] ?? 'CASH')
        .toString()
        .trim();
    return fallback.isEmpty ? 'CASH' : fallback.toUpperCase();
  }

  static String _referralName(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is Map) {
        for (final nameKey in [
          'name',
          'fullName',
          'patientName',
          'doctorName',
        ]) {
          final name = (value[nameKey] ?? '').toString().trim();
          if (name.isNotEmpty) return name;
        }
      }
      final name = (value ?? '').toString().trim();
      if (name.isNotEmpty && name.toLowerCase() != 'self') return name;
    }
    return '';
  }

  static (double, double, double) _amountBreakdown(Map<String, dynamic> json) {
    double clinic = 0, lab = 0, pharmacy = 0;
    double netOf(Map s) {
      final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
      return (price - _itemDiscAmt(s)).clamp(0, double.infinity).toDouble();
    }

    final services = json['services'] ?? json['serviceItems'];
    if (services is List) {
      for (final s in services) {
        if (s is! Map) continue;
        final cat = (s['category'] ?? '').toString().toLowerCase();
        final net = netOf(Map<String, dynamic>.from(s));
        if (cat == 'lab') {
          lab += net;
        } else if (cat == 'pharmacy') {
          pharmacy += net;
        } else {
          clinic += net;
        }
      }
    }

    final labItems = json['labItems'];
    if (labItems is List && labItems.isNotEmpty) {
      lab = 0;
      for (final s in labItems) {
        if (s is Map) lab += netOf(Map<String, dynamic>.from(s));
      }
    } else {
      lab += double.tryParse('${json['labTotal'] ?? 0}') ?? 0;
    }

    final medItems = json['medicineItems'];
    if (medItems is List && medItems.isNotEmpty) {
      pharmacy = 0;
      for (final s in medItems) {
        if (s is Map) pharmacy += netOf(Map<String, dynamic>.from(s));
      }
    } else {
      pharmacy += double.tryParse('${json['medicineTotal'] ?? 0}') ?? 0;
    }

    if (clinic + lab + pharmacy <= 0) {
      clinic =
          double.tryParse(
            '${json['finalPayable'] ?? json['totalAmount'] ?? json['totalFee'] ?? 0}',
          ) ??
          0;
    }
    return (clinic, lab, pharmacy);
  }

  static String prescriptionUrlFromJson(Map<String, dynamic> json) {
    final raw =
        json['prescriptionUrl'] ??
        json['prescriptionFileUrl'] ??
        (json['prescription'] is Map
            ? (json['prescription'] as Map)['url']
            : null) ??
        json['prescriptionImage'] ??
        '';
    return raw.toString().trim();
  }

  String get initial {
    final parts = name.trim().split(RegExp(r'\s+'));
    for (final p in parts.reversed) {
      if (p.isEmpty) continue;
      final c = p[0].toUpperCase();
      if (RegExp(r'[A-Z]').hasMatch(c)) return c;
    }
    return '#';
  }

  Color get payStatusColor =>
      payStatus.toUpperCase() == 'PAID' ? OpColors.green : OpColors.orange;

  factory OpWalkinPatientUi.fromJson(
    Map<String, dynamic> json, {
    int index = 1,
  }) {
    final title = (json['patientTitle']?.toString() ?? '').trim();
    final pName = (json['patientName']?.toString() ?? '').trim();
    final displayName = title.isNotEmpty
        ? (pName.toLowerCase().startsWith(title.toLowerCase())
              ? pName
              : '$title $pName')
        : (pName.isNotEmpty ? pName : 'Unknown Patient');

    final slot = json['slotDetails'] is Map
        ? Map<String, dynamic>.from(json['slotDetails'] as Map)
        : (json['slotId'] is Map
              ? Map<String, dynamic>.from(json['slotId'] as Map)
              : null);

    final slotDoc = slot?['doctorName']?.toString().trim() ?? '';
    final topDoc = json['doctorName']?.toString().trim() ?? '';
    final docName = slotDoc.isNotEmpty ? slotDoc : topDoc;
    final doctor = docName.isNotEmpty ? docName : 'N/A';

    final slotStart = slot?['startTime']?.toString().trim() ?? '';
    final topStart = json['startTime']?.toString().trim() ?? '';
    final startTime = slotStart.isNotEmpty ? slotStart : topStart;

    final slotEnd = slot?['endTime']?.toString().trim() ?? '';
    final topEnd = json['endTime']?.toString().trim() ?? '';
    final endTime = slotEnd.isNotEmpty ? slotEnd : topEnd;
    String visitDate = 'N/A';
    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      visitDate = '$startTime – $endTime';
    } else if (startTime.isNotEmpty) {
      visitDate = startTime;
    }

    final createdRaw =
        json['createdAt']?.toString() ?? json['bookedAt']?.toString() ?? '';
    String createdDate = '';
    String createdTime = '';
    if (createdRaw.isNotEmpty) {
      try {
        final dt = DateTime.tryParse(createdRaw)?.toLocal();
        if (dt != null) {
          createdDate =
              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year.toString().substring(2)}';
          final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
          final minute = dt.minute.toString().padLeft(2, '0');
          final amPm = dt.hour >= 12 ? 'pm' : 'am';
          createdTime = '$hour:$minute $amPm';
        }
      } catch (_) {}
    }
    if (createdDate.isEmpty) {
      createdDate = json['appointmentDate']?.toString() ?? 'N/A';
    }

    final breakdown = _amountBreakdown(json);
    final clinicVal = breakdown.$1.round();
    final labVal = breakdown.$2.round();
    final pharmVal = breakdown.$3.round();

    final paidInfo = _bookingPaidInfo(json);
    final catDisc = _categoryDiscountsOf(json);
    final discountTotal = catDisc.$1 + catDisc.$2 + catDisc.$3;

    final addedBy = json['addedBy'] is Map
        ? Map<String, dynamic>.from(json['addedBy'] as Map)
        : null;
    final rawBookedBy = (addedBy?['name'] ?? json['bookedBy'] ?? '')
        .toString()
        .trim();
    final bookedByName = rawBookedBy.isNotEmpty ? rawBookedBy : 'Staff';
    final bookedByEmpId = addedBy?['empId']?.toString() ?? '';

    final refCustomer = _referralName(json, const [
      'referredByCustomer',
      'referrerCustomer',
      'referredCustomer',
    ]);
    final refDoctor = _referralName(json, const [
      'referredByDoctor',
      'referrerDoctor',
      'referredDoctor',
    ]);

    final bookingId = json['_id']?.toString() ?? json['id']?.toString() ?? '';
    final invoiceUrl = (json['invoiceUrl']?.toString() ?? '').trim();
    final prescriptionUrl = prescriptionUrlFromJson(json);

    return OpWalkinPatientUi(
      index: index,
      pid: json['customPID']?.toString().trim().isNotEmpty == true
          ? json['customPID'].toString().trim()
          : (bookingId.isNotEmpty ? bookingId : 'PID'),
      createdDate: createdDate,
      createdTime: createdTime,
      name: displayName,
      age: int.tryParse(json['patientAge']?.toString() ?? '') ?? 0,
      gender: json['patientGender']?.toString().trim().isNotEmpty == true
          ? json['patientGender'].toString().trim()
          : 'N/A',
      phone: json['patientPhone']?.toString().trim() ?? '',
      doctor: doctor,
      visitDate: visitDate,
      rType: (json['bookingType']?.toString() ?? 'R-WALKIN').toUpperCase(),
      status: (json['status']?.toString() ?? 'CONFIRMED').toUpperCase(),
      clinic: '₹$clinicVal',
      lab: '₹$labVal',
      pharmacy: '₹$pharmVal',
      total: _fmtMoney(paidInfo.finalPay),
      discount: discountTotal > 0
          ? '₹${discountTotal == discountTotal.roundToDouble() ? discountTotal.toInt() : discountTotal.toStringAsFixed(2)}'
          : '—',
      due: _fmtMoney(paidInfo.balance),
      paid: _fmtMoney(paidInfo.paid),
      payType: _paymentModesOf(json),
      payStatus: paidInfo.status.toUpperCase(),
      referredCustomer: refCustomer,
      referredDoctor: refDoctor,
      bookedBy: bookedByName,
      bookedByCode: bookedByEmpId,
      bookingId: bookingId,
      invoiceUrl: invoiceUrl,
      prescriptionUrl: prescriptionUrl,
      bookingData: Map<String, dynamic>.from(json),
    );
  }
}

class OpWalkinUi {
  const OpWalkinUi({
    required this.periodFilters,
    required this.selectedPeriod,
    required this.metrics,
    required this.patients,
    this.extraFilters = const ['Revenue', 'Date', 'Month'],
  });

  final List<String> periodFilters;
  final List<String> extraFilters;
  final String selectedPeriod;
  final List<OpMetricUi> metrics;
  final List<OpWalkinPatientUi> patients;

  static OpWalkinUi get demo => const OpWalkinUi(
    periodFilters: [
      'All',
      'Today',
      'Yesterday',
      'Last 7 Days',
      'This Month',
      'Last Month',
      'This Year',
    ],
    selectedPeriod: 'Today',
    metrics: [
      OpMetricUi(
        title: 'TOTAL CLINIC CUSTOMERS',
        value: '930',
        accent: Color(0xFF4F46E5),
        icon: Icons.people_outline_rounded,
        tint: Color(0xFFEEF2FF),
      ),
      OpMetricUi(
        title: 'PAID',
        value: '906',
        subtitle: 'completed payments',
        accent: Color(0xFF059669),
        icon: Icons.person_outline_rounded,
        tint: Color(0xFFECFDF5),
      ),
      OpMetricUi(
        title: 'PARTIAL',
        value: '5',
        subtitle: 'partially paid',
        accent: Color(0xFF2563EB),
        icon: Icons.access_time_rounded,
        tint: Color(0xFFEFF6FF),
      ),
      OpMetricUi(
        title: 'DUE',
        value: '19',
        subtitle: 'overdue payments',
        accent: Color(0xFFEA580C),
        icon: Icons.cancel_outlined,
        tint: Color(0xFFFFF7ED),
      ),
    ],
    patients: [
      OpWalkinPatientUi(
        index: 1,
        pid: 'TH2611109',
        createdDate: '16/11/26',
        createdTime: '12:12 pm',
        name: 'Mrs. ADILAKSHMI',
        age: 40,
        gender: 'Female',
        phone: '9642809761',
        doctor: 'DR VAMSHI KRISHNA',
        visitDate: '12:20 PM – 12:40 PM',
        rType: 'R-WALKIN',
        status: 'CONFIRMED',
        clinic: '₹300',
        lab: '₹100',
        pharmacy: '₹0',
        total: '₹400',
        discount: '—',
        due: '₹0',
        paid: '₹400',
        payType: 'ONLINE',
        payStatus: 'PAID',
        referredCustomer: 'Ref: Self',
        referredDoctor: 'No Doctor',
        bookedBy: 'srikanth',
        bookedByCode: 'TH062',
      ),
      OpWalkinPatientUi(
        index: 2,
        pid: 'TH2611109',
        createdDate: '16/11/26',
        createdTime: '10:49 am',
        name: 'Mr. V SANTOSH KUMAR',
        age: 43,
        gender: 'Male',
        phone: '7813447584',
        doctor: 'N/A (Direct Lab)',
        visitDate: 'N/A',
        rType: 'N-WALKIN',
        status: 'CONFIRMED',
        clinic: '₹0',
        lab: '₹899',
        pharmacy: '₹0',
        total: '₹899',
        discount: '—',
        due: '₹0',
        paid: '₹899',
        payType: 'ONLINE',
        payStatus: 'PAID',
        referredCustomer: 'Ref: Self',
        referredDoctor: 'No Doctor',
        bookedBy: 'srikanth',
        bookedByCode: 'TH062',
      ),
    ],
  );
}
