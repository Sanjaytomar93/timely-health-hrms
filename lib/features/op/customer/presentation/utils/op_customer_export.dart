import 'package:timelay_health/features/op/customer/presentation/models/op_customer_booking_ui.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_ui.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';

export 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart'
    show OpCsvAction;

/// Exporter for referral records and booking records (Customer & Doctor)
/// generating CSV tables strictly matching production schemas and layouts.
class OpCustomerExport {
  const OpCustomerExport._();

  // ---------------------------------------------------------------------------
  // CONTACTS HEADERS & FILENAMES
  // ---------------------------------------------------------------------------

  static const List<String> customerHeaders = [
    'Sl No',
    'Name',
    'Phone',
    'Address',
    'Service',
    'Pharmacy',
    'Lab',
    'Fees',
    'Discount Fees',
    'Discount Lab',
    'Discount Pharmacy',
    'Status',
    'Onboard Date',
  ];

  static const List<String> doctorHeaders = [
    'Sl No',
    'Name',
    'Organisation',
    'Phone',
    'Specialization',
    'Address',
    'Service',
    'Pharmacy',
    'Lab',
    'Fees',
    'Discount Fees',
    'Discount Lab',
    'Discount Pharmacy',
    'Status',
    'Onboard Date',
  ];

  static String customerFileName([DateTime? date]) =>
      'customer_referral_records_${OpCsvDelivery.dateStamp(date)}.csv';

  static String doctorFileName([DateTime? date]) =>
      'doctor_referral_records_${OpCsvDelivery.dateStamp(date)}.csv';

  // ---------------------------------------------------------------------------
  // BOOKINGS HEADERS & FILENAMES
  // ---------------------------------------------------------------------------

  static const List<String> customerBookingHeaders = [
    '#',
    'PID',
    'Created At',
    'Booking Type',
    'Appt. Date',
    'Slot',
    'Customer Name',
    'Customer Phone',
    'Address',
    'Service %',
    'Pharmacy %',
    'Lab %',
    'Fees %',
    'Patient',
    'Service Amount',
    'Pharmacy Amount',
    'Lab Amount',
    'Fees Amount',
    'Total',
    'Payment Status',
    'Payment Mode',
    'Customer Payable',
    'Referral Paid',
    'To Pay',
    'Customer Payment Status',
    'Paid At',
  ];

  static const List<String> doctorBookingHeaders = [
    '#',
    'PID',
    'Created At',
    'Booking Type',
    'Appt. Date',
    'Slot',
    'Doctor Name',
    'Doctor Phone',
    'Organization',
    'Service %',
    'Pharmacy %',
    'Lab %',
    'Fees %',
    'Patient',
    'Service Amount',
    'Pharmacy Amount',
    'Lab Amount',
    'Fees Amount',
    'Total',
    'Payment Status',
    'Payment Mode',
    'Receivables',
    'Referral Paid',
    'To Pay',
    'Doctor Payment Status',
    'Paid At',
  ];

  static String customerBookingFileName([DateTime? date]) =>
      'Customer_Referral_OP_${OpCsvDelivery.isoDateStamp(date)}.csv';

  static String doctorBookingFileName([DateTime? date]) =>
      'Doctor_Referral_OP_${OpCsvDelivery.isoDateStamp(date)}.csv';

  // ---------------------------------------------------------------------------
  // COMMON FORMATTERS
  // ---------------------------------------------------------------------------

  static String _clean(dynamic val) {
    if (val == null) return '';
    final text = val.toString().trim();
    if (text.isEmpty || text.toUpperCase() == 'N/A' || text == 'null') return '';
    return text;
  }

  static String _cleanDiscount(String val) {
    final text = val.trim();
    if (text.isEmpty || text == '0' || text.toUpperCase() == 'N/A' || text == 'null') {
      return '';
    }
    return text;
  }

  static String _numVal(dynamic v) {
    if (v == null) return '0';
    final text = v.toString().replaceAll('₹', '').replaceAll(',', '').trim();
    if (text.isEmpty || text == 'null') return '0';
    final n = num.tryParse(text);
    if (n != null) {
      return n.toInt().toString();
    }
    return text;
  }

  static String _pct(dynamic amount, dynamic type) {
    if (amount == null) return '0%';
    final suffix = type?.toString().trim() ?? '%';
    final n = num.tryParse('$amount');
    if (n == null) {
      final s = amount.toString().trim();
      if (s.isEmpty || s == 'null') return '0%';
      if (s.contains('%') || s.startsWith('₹')) return s;
      return '$s%';
    }
    if (suffix == '₹') {
      return '₹${n.toStringAsFixed(2)}';
    }
    return '${n.toInt()}%';
  }

  static String _formatDt(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yy = dt.year.toString().substring(2);
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yy $hh:$min';
  }

  static String _formatDateOnly(dynamic raw) {
    if (raw == null) return '-';
    final text = raw.toString().trim();
    if (text.isEmpty || text == 'null' || text == '-') return '-';

    // 1. Numeric epoch timestamp (e.g. 1732971720000 or 1732971720)
    final numVal = int.tryParse(text);
    if (numVal != null && text.length >= 10) {
      final ms = text.length == 10 ? numVal * 1000 : numVal;
      final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final yy = dt.year.toString().substring(2);
      return '$dd/$mm/$yy';
    }

    // 2. Standard ISO DateTime parse
    final parsed = DateTime.tryParse(text)?.toLocal();
    if (parsed != null) {
      final dd = parsed.day.toString().padLeft(2, '0');
      final mm = parsed.month.toString().padLeft(2, '0');
      final yy = parsed.year.toString().substring(2);
      return '$dd/$mm/$yy';
    }

    // 3. Custom pattern like dd/mm/yyyy, dd/mm/yy, or dd-mm-yyyy
    final m = RegExp(
      r'^(\d{1,2})[/ -](\d{1,2})[/ -](\d{2,4})',
    ).firstMatch(text);
    if (m != null) {
      final dd = m.group(1)!.padLeft(2, '0');
      final mm = m.group(2)!.padLeft(2, '0');
      var yy = m.group(3)!;
      if (yy.length == 4) yy = yy.substring(2);
      return '$dd/$mm/$yy';
    }

    return text;
  }

  static String _formatDateTime(dynamic raw) {
    if (raw == null) return '-';
    final text = raw.toString().trim();
    if (text.isEmpty || text == 'null' || text == '-') return '-';

    // 1. Numeric epoch timestamp (10 or 13 digits)
    final numVal = int.tryParse(text);
    if (numVal != null && text.length >= 10) {
      final ms = text.length == 10 ? numVal * 1000 : numVal;
      final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
      return _formatDt(dt);
    }

    // 2. Standard ISO DateTime parse (e.g. 2026-11-29T19:22:00.000Z)
    final parsed = DateTime.tryParse(text)?.toLocal();
    if (parsed != null) {
      return _formatDt(parsed);
    }

    // 3. Custom pattern like "dd/mm/yy hh:mm am/pm" or "dd/mm/yyyy hh:mm:ss"
    final m = RegExp(
      r'^(\d{1,2})[/ -](\d{1,2})[/ -](\d{2,4})(?:\s+(\d{1,2}):(\d{2})(?::\d{2})?(?:\s*([ap]m))?)?',
      caseSensitive: false,
    ).firstMatch(text);

    if (m != null) {
      final dd = m.group(1)!.padLeft(2, '0');
      final mm = m.group(2)!.padLeft(2, '0');
      var yy = m.group(3)!;
      if (yy.length == 4) yy = yy.substring(2);

      final hourStr = m.group(4);
      final minStr = m.group(5);
      final amPm = m.group(6);

      if (hourStr != null && minStr != null) {
        var h = int.tryParse(hourStr) ?? 0;
        final min = minStr.padLeft(2, '0');
        if (amPm != null) {
          final lower = amPm.toLowerCase();
          if (lower == 'pm' && h < 12) h += 12;
          if (lower == 'am' && h == 12) h = 0;
        }
        final hh = h.toString().padLeft(2, '0');
        return '$dd/$mm/$yy $hh:$min';
      }
      return '$dd/$mm/$yy 00:00';
    }

    return text;
  }

  static String _titleCase(String text) {
    final s = text.trim();
    if (s.isEmpty) return '';
    final lower = s.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  static String _paymentStatusLabel(
    Map<String, dynamic>? raw,
    bool isCustomer,
    String fallback,
  ) {
    final val = raw?[isCustomer ? 'customerPaymentStatus' : 'doctorPaymentStatus']
        ?.toString()
        .trim();
    if (val != null && val.isNotEmpty && val != 'null') {
      if (val.toUpperCase() == 'PAID') return 'Paid';
      if (val.toUpperCase() == 'PENDING') return 'Pending';
      return val;
    }
    if (fallback.toUpperCase() == 'PAID') return 'Paid';
    if (fallback.toUpperCase() == 'PENDING') return 'Pending';
    return fallback;
  }

  static String _doctorAddress(OpManagedDoctorUi doc) {
    final addr = doc.address.trim();
    if (addr.isNotEmpty && addr.toUpperCase() != 'N/A') return addr;
    final loc = doc.location.trim();
    if (loc.isNotEmpty && loc.toUpperCase() != 'N/A') return loc;
    return '';
  }

  // ---------------------------------------------------------------------------
  // CONTACTS ROW MAPPERS
  // ---------------------------------------------------------------------------

  static List<String> _customerRow(int index, OpManagedCustomerUi c) {
    return [
      '${index + 1}',
      c.name.trim(),
      _clean(c.phone),
      _clean(c.location),
      c.serviceRate.trim().isEmpty ? '0%' : c.serviceRate.trim(),
      c.pharmacyRate.trim().isEmpty ? '0%' : c.pharmacyRate.trim(),
      c.labRate.trim().isEmpty ? '0%' : c.labRate.trim(),
      c.fees.trim().isEmpty ? '0%' : c.fees.trim(),
      _cleanDiscount(c.specialFees),
      _cleanDiscount(c.specialLab),
      _cleanDiscount(c.specialPharmacy),
      c.isActive ? 'active' : 'inactive',
      c.onboardDate.trim(),
    ];
  }

  static List<String> _doctorRow(int index, OpManagedDoctorUi doc) {
    return [
      '${index + 1}',
      doc.name.trim(),
      _clean(doc.clinic),
      _clean(doc.phone),
      _clean(doc.specialization),
      _doctorAddress(doc),
      doc.serviceRate.trim().isEmpty ? '0%' : doc.serviceRate.trim(),
      doc.pharmacyRate.trim().isEmpty ? '0%' : doc.pharmacyRate.trim(),
      doc.labRate.trim().isEmpty ? '0%' : doc.labRate.trim(),
      doc.fees.trim().isEmpty ? '0%' : doc.fees.trim(),
      _cleanDiscount(doc.specialFees),
      _cleanDiscount(doc.specialLab),
      _cleanDiscount(doc.specialPharmacy),
      doc.isActive ? 'active' : 'inactive',
      doc.onboardDate.trim(),
    ];
  }

  // ---------------------------------------------------------------------------
  // BOOKINGS ROW MAPPERS
  // ---------------------------------------------------------------------------

  static List<String> _bookingRow(
    int index,
    OpCustomerBookingUi b, {
    required bool isCustomer,
  }) {
    final raw = b.rawJson;
    final contact = raw?['referralContactDetails'] is Map
        ? raw!['referralContactDetails'] as Map
        : null;

    final createdAt = _formatDateTime(raw?['createdAt'] ?? raw?['bookedAt'] ?? b.bookingDate);
    final bookingType = _clean(raw?['bookingType'] ?? b.bookingType);
    final apptDate = _formatDateOnly(raw?['date'] ?? raw?['appointmentDate'] ?? b.slotTime);

    final start = _clean(raw?['startTime']);
    final end = _clean(raw?['endTime']);
    final slot = (start.isNotEmpty && end.isNotEmpty)
        ? '$start - $end'
        : (start.isNotEmpty ? start : _clean(raw?['slotTime'] ?? '-'));

    final name = isCustomer
        ? _clean(raw?['referredByCustomer'] ?? contact?['name'] ?? b.referredByName)
        : _clean(raw?['referredByDoctor'] ?? contact?['name'] ?? b.referredByName);

    final phone = _clean(contact?['phone'] ?? raw?['referredPhone'] ?? b.referredByPhone);

    final orgOrAddress = isCustomer
        ? _clean(contact?['location'] ?? contact?['address'] ?? raw?['customerAddress'] ?? contact?['organization'] ?? b.orgName)
        : _clean(contact?['organization'] ?? contact?['clinic'] ?? raw?['doctorClinic'] ?? raw?['clinicName'] ?? b.orgName);

    final servicePct = _pct(raw?['serviceCommissionPct'], raw?['serviceCommissionType']);
    final pharmacyPct = _pct(raw?['pharmacyCommissionPct'], raw?['pharmacyCommissionType']);
    final labPct = _pct(raw?['labCommissionPct'], raw?['labCommissionType']);
    final feesPct = _pct(raw?['feesCommissionPct'], raw?['feesCommissionType']);

    final patient = _clean(b.patientName);

    final serviceAmt = _numVal(raw?['serviceAmount'] ?? b.serviceAmount);
    final pharmacyAmt = _numVal(raw?['pharmacyAmount'] ?? raw?['medicineTotal'] ?? b.pharmacyAmount);
    final labAmt = _numVal(raw?['labAmount'] ?? raw?['labTotal'] ?? b.labAmount);
    final feesAmt = _numVal(raw?['feesAmount'] ?? b.feesAmount);
    final total = _numVal(raw?['finalPayable'] ?? raw?['totalAmount'] ?? b.totalAmount);

    final payStatus = _titleCase(raw?['paymentStatus']?.toString() ?? b.paymentStatus);
    final payMode = _clean(raw?['paymentType'] ?? raw?['paymentMode'] ?? 'online');

    final payable = _numVal(raw?['partnerPayable'] ?? b.customerPayable);
    final paid = _numVal(
      raw?[isCustomer ? 'customerReferralPaidAmount' : 'doctorReferralPaidAmount'] ?? b.alreadyPaid,
    );
    final toPay = _numVal(raw?['balancePayable'] ?? b.remainingToPay);

    final referralPayStatus = _paymentStatusLabel(raw, isCustomer, b.payoutStatus);
    final paidAt = _formatDateTime(
      raw?[isCustomer ? 'customerPaymentUpdatedAt' : 'doctorPaymentUpdatedAt'] ??
          raw?['paymentUpdatedAt'] ??
          raw?['updatedAt'] ??
          raw?['paidAt'] ??
          (b.isSettled ? b.settledAt : ''),
    );

    return [
      '${index + 1}',
      b.id,
      createdAt,
      bookingType,
      apptDate,
      slot,
      name,
      phone,
      orgOrAddress,
      servicePct,
      pharmacyPct,
      labPct,
      feesPct,
      patient,
      serviceAmt,
      pharmacyAmt,
      labAmt,
      feesAmt,
      total,
      payStatus,
      payMode,
      payable,
      paid,
      toPay,
      referralPayStatus,
      paidAt,
    ];
  }

  // ---------------------------------------------------------------------------
  // PUBLIC EXPORT API (CONTACTS)
  // ---------------------------------------------------------------------------

  static String generateCustomersCsv(List<OpManagedCustomerUi> customers) {
    if (customers.isEmpty) throw Exception('No records to export');
    final rows = <List<String>>[
      for (var i = 0; i < customers.length; i++)
        _customerRow(i, customers[i]),
    ];
    return OpCsvDelivery.buildCsv(headers: customerHeaders, rows: rows);
  }

  static String generateDoctorsCsv(List<OpManagedDoctorUi> doctors) {
    if (doctors.isEmpty) throw Exception('No records to export');
    final rows = <List<String>>[
      for (var i = 0; i < doctors.length; i++)
        _doctorRow(i, doctors[i]),
    ];
    return OpCsvDelivery.buildCsv(headers: doctorHeaders, rows: rows);
  }

  static Future<String?> exportCustomers({
    required List<OpManagedCustomerUi> customers,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateCustomersCsv(customers);
    final file = customerFileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }

  static Future<String?> exportDoctors({
    required List<OpManagedDoctorUi> doctors,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateDoctorsCsv(doctors);
    final file = doctorFileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }

  // ---------------------------------------------------------------------------
  // PUBLIC EXPORT API (BOOKINGS)
  // ---------------------------------------------------------------------------

  static String generateCustomerBookingsCsv(List<OpCustomerBookingUi> bookings) {
    if (bookings.isEmpty) throw Exception('No records to export');
    final rows = <List<String>>[
      for (var i = 0; i < bookings.length; i++)
        _bookingRow(i, bookings[i], isCustomer: true),
    ];
    return OpCsvDelivery.buildCsv(headers: customerBookingHeaders, rows: rows);
  }

  static String generateDoctorBookingsCsv(List<OpCustomerBookingUi> bookings) {
    if (bookings.isEmpty) throw Exception('No records to export');
    final rows = <List<String>>[
      for (var i = 0; i < bookings.length; i++)
        _bookingRow(i, bookings[i], isCustomer: false),
    ];
    return OpCsvDelivery.buildCsv(headers: doctorBookingHeaders, rows: rows);
  }

  static Future<String?> exportCustomerBookings({
    required List<OpCustomerBookingUi> bookings,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateCustomerBookingsCsv(bookings);
    final file = customerBookingFileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }

  static Future<String?> exportDoctorBookings({
    required List<OpCustomerBookingUi> bookings,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateDoctorBookingsCsv(bookings);
    final file = doctorBookingFileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }
}
