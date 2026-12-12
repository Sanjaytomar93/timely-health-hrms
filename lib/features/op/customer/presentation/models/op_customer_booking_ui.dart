import 'package:flutter/material.dart';

class OpCustomerBookingUi {
  const OpCustomerBookingUi({
    required this.id,
    required this.bookingDate,
    required this.paymentStatus, // 'PAID', 'PARTIAL', 'PENDING'
    required this.isCustomerReferral, // true: Customer, false: Doctor
    required this.referredByName,
    required this.referredByPhone,
    this.orgName = '',
    this.address = '',
    required this.patientName,
    required this.patientAgeGender,
    required this.patientPhone,
    required this.doctorName,
    required this.slotTime,
    this.bookingType = 'N-WALKIN',
    required this.totalAmount,
    this.serviceAmount = '',
    this.pharmacyAmount = '',
    this.labAmount = '',
    this.feesAmount = '',
    this.breakdownText = '',
    required this.customerPayable,
    required this.payoutStatus, // 'PENDING', 'PAID'
    required this.payoutPercentage,
    this.isSettled = false,
    this.settledAt = '',
    this.serviceReceived = '₹80',
    this.pharmacyReceived = '₹651',
    this.labReceived = '₹0',
    this.feesReceived = '₹1,800',
    this.totalPayableAll = '₹2,531',
    this.alreadyPaid = '₹1,497',
    this.remainingToPay = '₹1,034',
    this.avatarColor = const Color(0xFF26204A),
    this.apiBookingId = '',
    this.paymentQrImage = '',
    this.isFreeRevisit = false,
    this.freeRevisitTill = '',
    this.isTotalPayableZero = false,
    this.isFreeRevisitZero = false,
    this.isDiscountAdjusted = false,
    this.isWithin48Hours = false,
    this.rawJson,
  });

  final String id;
  final String bookingDate;
  final String paymentStatus;
  final bool isCustomerReferral;
  final String referredByName;
  final String referredByPhone;
  final String orgName;
  final String address;
  final String patientName;
  final String patientAgeGender;
  final String patientPhone;
  final String doctorName;
  final String slotTime;
  final String bookingType;
  final String totalAmount;
  final String serviceAmount;
  final String pharmacyAmount;
  final String labAmount;
  final String feesAmount;
  final String breakdownText;
  final String customerPayable;
  final String payoutStatus;
  final String payoutPercentage;
  final bool isSettled;
  final String settledAt;
  final String serviceReceived;
  final String pharmacyReceived;
  final String labReceived;
  final String feesReceived;
  final String totalPayableAll;
  final String alreadyPaid;
  final String remainingToPay;
  final Color avatarColor;
  final String apiBookingId;
  final String paymentQrImage;
  final bool isFreeRevisit;
  final String freeRevisitTill;
  final bool isTotalPayableZero;
  final bool isFreeRevisitZero;
  final bool isDiscountAdjusted;
  final bool isWithin48Hours;
  final Map<String, dynamic>? rawJson;

  bool get isNoPayable => !isSettled && (isFreeRevisitZero || isDiscountAdjusted);

  factory OpCustomerBookingUi.fromJson(Map<String, dynamic> json) {
    final contact = json['referralContactDetails'] is Map
        ? Map<String, dynamic>.from(json['referralContactDetails'] as Map)
        : const <String, dynamic>{};
    final referralType =
        (json['referralType'] ?? contact['referralType'] ?? 'customer')
            .toString()
            .toLowerCase();
    final isCustomer = referralType != 'doctor';

    final referredName = _str(
      json,
      isCustomer ? 'referredByCustomer' : 'referredByDoctor',
      fallback: _str(contact, 'name', fallback: _str(json, 'referredBy')),
    );
    final referredPhone = _firstNonEmpty([
      (contact, 'phone'),
      (json, 'referralPhone'),
      (json, 'referredPhone'),
      (contact, isCustomer ? 'customerPhone' : 'doctorPhone'),
    ]);
    final org = _firstNonEmpty([
      (contact, 'organization'),
      (contact, 'customerOrganization'),
      (contact, 'doctorOrganization'),
      (contact, 'clinic'),
      (contact, 'clinicName'),
      (json, 'customerOrganization'),
      (json, 'doctorOrganization'),
      (json, 'doctorClinic'),
      (json, 'clinicName'),
      (json, 'organization'),
    ]);
    final address = _firstNonEmpty([
      (contact, 'customerAddress'),
      (contact, 'address'),
      (contact, 'location'),
      (contact, 'doctorAddress'),
      (json, 'customerAddress'),
      (json, 'doctorAddress'),
      (json, 'location'),
      (json, 'address'),
    ]);

    final title = _str(json, 'patientTitle');
    final pName = _str(json, 'patientName', fallback: 'Unknown Patient');
    final patientName = title.isEmpty
        ? pName
        : (pName.toLowerCase().startsWith(title.toLowerCase())
            ? pName
            : '$title $pName');

    final age = json['patientAge'];
    final gender = _str(json, 'patientGender', fallback: 'N/A');
    final ageLabel = age == null || '$age'.isEmpty ? 'N/A' : '$age yrs';

    final payRaw =
        _str(json, 'paymentStatus', fallback: 'PENDING').toUpperCase();
    // Check UNPAID before PAID — "UNPAID".contains("PAID") is true.
    final String paymentStatus;
    if (payRaw.contains('PARTIAL')) {
      paymentStatus = 'PARTIAL';
    } else if (payRaw.contains('UNPAID') ||
        payRaw.contains('PENDING') ||
        payRaw == 'DUE' ||
        payRaw.isEmpty) {
      paymentStatus = 'PENDING';
    } else if (payRaw.contains('PAID')) {
      paymentStatus = 'PAID';
    } else {
      paymentStatus = 'PENDING';
    }

    final payoutRaw = _str(
      json,
      isCustomer ? 'customerPaymentStatus' : 'doctorPaymentStatus',
      fallback: 'PENDING',
    ).toUpperCase();
    final String payoutStatus;
    if (payoutRaw.contains('PARTIAL')) {
      payoutStatus = 'PARTIAL';
    } else if (payoutRaw.contains('UNPAID') ||
        payoutRaw.contains('PENDING') ||
        payoutRaw == 'DUE' ||
        payoutRaw.isEmpty) {
      payoutStatus = 'PENDING';
    } else if (payoutRaw.contains('PAID')) {
      payoutStatus = 'PAID';
    } else {
      payoutStatus = 'PENDING';
    }
    final alreadyPaidNum = _num(
      json[isCustomer
          ? 'customerReferralPaidAmount'
          : 'doctorReferralPaidAmount'],
    );
    final payableNum = _num(json['partnerPayable']);
    final remaining = (payableNum - alreadyPaidNum).clamp(0, payableNum);

    var finalPayableNum = _num(
      json['finalPayable'] ??
          json['finalPayableAmount'] ??
          json['grandTotal'] ??
          json['totalAmount'],
    );
    if (finalPayableNum <= 0) {
      final rawItems = json['serviceItems'] ?? json['services'];
      if (rawItems is List && rawItems.isNotEmpty) {
        num itemsSum = 0;
        for (final item in rawItems) {
          if (item is Map) itemsSum += _num(item['price']);
        }
        finalPayableNum = itemsSum -
            _num(json['commissionAmount']) -
            _num(json['discount']);
      }
    }
    final isFreeRevisit = json['isFreeRevisit'] == true;
    final rawFreeRevisitTill = _str(json, 'freeRevisitTill');
    final rawValidity = _str(json, 'validity');
    final freeRevisitTill = rawFreeRevisitTill.isNotEmpty
        ? _formatShortDate(rawFreeRevisitTill)
        : (DateTime.tryParse(rawValidity) != null
            ? _formatShortDate(rawValidity)
            : '');
    final isTotalPayableZero = payableNum <= 0;
    final isFreeRevisitZero =
        isFreeRevisit && isTotalPayableZero && finalPayableNum <= 0;
    final isDiscountAdjusted = isTotalPayableZero &&
        const [
          'serviceCommissionAmount',
          'pharmacyCommissionAmount',
          'labCommissionAmount',
          'feesCommissionAmount',
        ].any((k) => _num(json[k]) > 0);

    final serviceAmt = _num(json['serviceAmount']);
    final pharmacyAmt = _num(json['pharmacyAmount'] ?? json['medicineTotal']);
    final labAmt = _num(json['labAmount'] ?? json['labTotal']);
    final feesAmt = _num(json['feesAmount']);
    final servicePay = _num(json['servicePayable']);
    final pharmacyPay = _num(json['pharmacyPayable']);
    final labPay = _num(json['labPayable']);
    final feesPay = _num(json['feesPayable']);
    final payoutPct = _num(json['referralPayoutPct']);

    final date = _str(json, 'date', fallback: _str(json, 'appointmentDate'));
    final start = _str(json, 'startTime');
    final end = _str(json, 'endTime');
    final slotTime = [
      if (date.isNotEmpty) _formatShortDate(date),
      if (start.isNotEmpty && end.isNotEmpty)
        '$start - $end'
      else if (start.isNotEmpty)
        start,
    ].join(' ');

    final rawCreatedAt = _str(
      json,
      'createdAt',
      fallback: _str(json, 'bookedAt'),
    );
    final created = _formatDateTime(rawCreatedAt);
    final createdParsed = DateTime.tryParse(rawCreatedAt);
    final isWithin48Hours = createdParsed != null &&
        DateTime.now()
                .toUtc()
                .difference(createdParsed.toUtc())
                .inMilliseconds <
            48 * 3600 * 1000;

    final categories = [
      (
        label: 'Service',
        amt: serviceAmt,
        pay: servicePay,
        pct: json['serviceCommissionPct'],
        type: json['serviceCommissionType'],
      ),
      (
        label: 'Pharmacy',
        amt: pharmacyAmt,
        pay: pharmacyPay,
        pct: json['pharmacyCommissionPct'],
        type: json['pharmacyCommissionType'],
      ),
      (
        label: 'Lab',
        amt: labAmt,
        pay: labPay,
        pct: json['labCommissionPct'],
        type: json['labCommissionType'],
      ),
      (
        label: 'Fees',
        amt: feesAmt,
        pay: feesPay,
        pct: json['feesCommissionPct'],
        type: json['feesCommissionType'],
      ),
    ];

    final breakdown = <String>[];
    for (final cat in categories) {
      if (cat.amt <= 0 && cat.pay <= 0) continue;
      final rateText = _pct(cat.pct, cat.type);
      final amountText = _inr(cat.amt);
      final payableText = _inr(cat.pay);
      breakdown.add('${cat.label} ($rateText): $amountText -> $payableText');
    }

    final id = _str(json, 'customPID', fallback: _str(json, '_id'));
    final apiId = _str(json, '_id', fallback: id);
    final qr = _str(
      json,
      'paymentQrImage',
      fallback: _str(contact, 'paymentQrImage'),
    );

    return OpCustomerBookingUi(
      id: id,
      bookingDate: created.isEmpty ? slotTime : created,
      paymentStatus: paymentStatus,
      isCustomerReferral: isCustomer,
      referredByName: referredName.isEmpty ? 'N/A' : referredName,
      referredByPhone: referredPhone.isEmpty ? 'N/A' : referredPhone,
      orgName: org,
      address: address,
      patientName: patientName,
      patientAgeGender: '$ageLabel • $gender',
      patientPhone: _str(json, 'patientPhone'),
      doctorName: _str(json, 'doctorName', fallback: 'N/A'),
      slotTime: slotTime.isEmpty ? created : slotTime,
      bookingType: _str(json, 'bookingType', fallback: 'R-WALKIN').toUpperCase(),
      totalAmount: _inr(finalPayableNum < 0 ? 0 : finalPayableNum),
      serviceAmount: serviceAmt > 0 ? _inr(serviceAmt) : '',
      pharmacyAmount: pharmacyAmt > 0 ? _inr(pharmacyAmt) : '',
      labAmount: labAmt > 0 ? _inr(labAmt) : '',
      feesAmount: feesAmt > 0 ? _inr(feesAmt) : '',
      breakdownText: breakdown.join('\n'),
      customerPayable: _inr(payableNum),
      payoutStatus: payoutStatus,
      payoutPercentage: '${_trimNum(payoutPct)}%',
      isSettled: payoutStatus == 'PAID',
      settledAt: _formatDateTime(
        _str(
          json,
          isCustomer ? 'customerPaymentUpdatedAt' : 'doctorPaymentUpdatedAt',
        ),
      ),
      serviceReceived: _inr(servicePay),
      pharmacyReceived: _inr(pharmacyPay),
      labReceived: _inr(labPay),
      feesReceived: _inr(feesPay),
      totalPayableAll: _inr(payableNum),
      alreadyPaid: _inr(alreadyPaidNum),
      remainingToPay: _inr(remaining),
      avatarColor: _avatarColor(id),
      apiBookingId: apiId,
      paymentQrImage: qr,
      isFreeRevisit: isFreeRevisit,
      freeRevisitTill: freeRevisitTill,
      isTotalPayableZero: isTotalPayableZero,
      isFreeRevisitZero: isFreeRevisitZero,
      isDiscountAdjusted: isDiscountAdjusted,
      isWithin48Hours: isWithin48Hours,
      rawJson: json,
    );
  }

  OpCustomerBookingUi copyWith({
    String? id,
    String? bookingDate,
    String? paymentStatus,
    bool? isCustomerReferral,
    String? referredByName,
    String? referredByPhone,
    String? orgName,
    String? address,
    String? patientName,
    String? patientAgeGender,
    String? patientPhone,
    String? doctorName,
    String? slotTime,
    String? bookingType,
    String? totalAmount,
    String? serviceAmount,
    String? pharmacyAmount,
    String? labAmount,
    String? feesAmount,
    String? breakdownText,
    String? customerPayable,
    String? payoutStatus,
    String? payoutPercentage,
    bool? isSettled,
    String? settledAt,
    String? serviceReceived,
    String? pharmacyReceived,
    String? labReceived,
    String? feesReceived,
    String? totalPayableAll,
    String? alreadyPaid,
    String? remainingToPay,
    Color? avatarColor,
    String? apiBookingId,
    String? paymentQrImage,
    bool? isFreeRevisit,
    String? freeRevisitTill,
    bool? isTotalPayableZero,
    bool? isFreeRevisitZero,
    bool? isDiscountAdjusted,
    bool? isWithin48Hours,
    Map<String, dynamic>? rawJson,
  }) {
    return OpCustomerBookingUi(
      id: id ?? this.id,
      bookingDate: bookingDate ?? this.bookingDate,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isCustomerReferral: isCustomerReferral ?? this.isCustomerReferral,
      referredByName: referredByName ?? this.referredByName,
      referredByPhone: referredByPhone ?? this.referredByPhone,
      orgName: orgName ?? this.orgName,
      address: address ?? this.address,
      patientName: patientName ?? this.patientName,
      patientAgeGender: patientAgeGender ?? this.patientAgeGender,
      patientPhone: patientPhone ?? this.patientPhone,
      doctorName: doctorName ?? this.doctorName,
      slotTime: slotTime ?? this.slotTime,
      bookingType: bookingType ?? this.bookingType,
      totalAmount: totalAmount ?? this.totalAmount,
      serviceAmount: serviceAmount ?? this.serviceAmount,
      pharmacyAmount: pharmacyAmount ?? this.pharmacyAmount,
      labAmount: labAmount ?? this.labAmount,
      feesAmount: feesAmount ?? this.feesAmount,
      breakdownText: breakdownText ?? this.breakdownText,
      customerPayable: customerPayable ?? this.customerPayable,
      payoutStatus: payoutStatus ?? this.payoutStatus,
      payoutPercentage: payoutPercentage ?? this.payoutPercentage,
      isSettled: isSettled ?? this.isSettled,
      settledAt: settledAt ?? this.settledAt,
      serviceReceived: serviceReceived ?? this.serviceReceived,
      pharmacyReceived: pharmacyReceived ?? this.pharmacyReceived,
      labReceived: labReceived ?? this.labReceived,
      feesReceived: feesReceived ?? this.feesReceived,
      totalPayableAll: totalPayableAll ?? this.totalPayableAll,
      alreadyPaid: alreadyPaid ?? this.alreadyPaid,
      remainingToPay: remainingToPay ?? this.remainingToPay,
      avatarColor: avatarColor ?? this.avatarColor,
      apiBookingId: apiBookingId ?? this.apiBookingId,
      paymentQrImage: paymentQrImage ?? this.paymentQrImage,
      isFreeRevisit: isFreeRevisit ?? this.isFreeRevisit,
      freeRevisitTill: freeRevisitTill ?? this.freeRevisitTill,
      isTotalPayableZero: isTotalPayableZero ?? this.isTotalPayableZero,
      isFreeRevisitZero: isFreeRevisitZero ?? this.isFreeRevisitZero,
      isDiscountAdjusted: isDiscountAdjusted ?? this.isDiscountAdjusted,
      isWithin48Hours: isWithin48Hours ?? this.isWithin48Hours,
      rawJson: rawJson ?? this.rawJson,
    );
  }
}

class OpCustomerBookingData {
  static const List<OpCustomerBookingUi> demoBookings = [
    OpCustomerBookingUi(
      id: 'TH2611100',
      bookingDate: '18/11/26 09:00 am',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'K Anurag Sai',
      referredByPhone: '6301181430',
      orgName: 'SRI CHAITANYA COLLEGE',
      patientName: 'Mr. BENNY',
      patientAgeGender: '45 yrs • Male',
      patientPhone: '9550293669',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '18/11/26 09:00 - 09:15 AM',
      totalAmount: '₹300',
      feesAmount: '₹150',
      breakdownText: 'Fees: (₹150)  ₹300 -> ₹150',
      customerPayable: '₹150',
      payoutStatus: 'PENDING',
      payoutPercentage: '50%',
      isSettled: false,
      serviceReceived: '₹80',
      pharmacyReceived: '₹651',
      labReceived: '₹0',
      feesReceived: '₹1,800',
      totalPayableAll: '₹2,531',
      alreadyPaid: '₹1,497',
      remainingToPay: '₹1,034',
    ),
    OpCustomerBookingUi(
      id: 'TR2611010',
      bookingDate: '17/11/26 02:47 pm',
      paymentStatus: 'PARTIAL',
      isCustomerReferral: true,
      referredByName: 'K Anurag Sai',
      referredByPhone: '6301181430',
      orgName: 'SRI CHAITANYA COLLEGE',
      patientName: 'Mr. SHANMUKH',
      patientAgeGender: '32 yrs • Male',
      patientPhone: '9849278945',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '17/11/26 02:50 - 03:10 PM',
      totalAmount: '₹440',
      pharmacyAmount: '₹140',
      feesAmount: '₹300',
      breakdownText: 'Pharmacy (10%): ₹140 -> ₹14\nFees (₹150): ₹300 -> ₹150',
      customerPayable: '₹168',
      payoutStatus: 'PENDING',
      payoutPercentage: '55.75%',
      isSettled: false,
      serviceReceived: '₹80',
      pharmacyReceived: '₹651',
      labReceived: '₹0',
      feesReceived: '₹1,800',
      totalPayableAll: '₹2,531',
      alreadyPaid: '₹1,497',
      remainingToPay: '₹1,034',
    ),
    OpCustomerBookingUi(
      id: 'TR2611008',
      bookingDate: '17/11/26 12:45 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'RAMESH',
      referredByPhone: '8553588055',
      patientName: 'Mr. SAI KUMAR REDDY',
      patientAgeGender: '40 yrs • Male',
      patientPhone: '9491844028',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '17/11/26 12:30 - 12:45 PM',
      totalAmount: '₹1040',
      serviceAmount: '₹550',
      pharmacyAmount: '₹190',
      feesAmount: '₹300',
      breakdownText: 'Service (10%) & Pharmacy (10%) -> ₹74\nFees (₹150): ₹300 -> ₹150',
      customerPayable: '₹180',
      payoutStatus: 'PENDING',
      payoutPercentage: '9.12%',
      isSettled: false,
    ),
    OpCustomerBookingUi(
      id: 'TR2611007',
      bookingDate: '17/11/26 10:20 am',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'K Anurag Sai',
      referredByPhone: '6301181430',
      patientName: 'Mr. SALMAN',
      patientAgeGender: '28 yrs • Male',
      patientPhone: '9989849517',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '17/11/26 10:45 - 11:00 AM',
      totalAmount: '₹620',
      pharmacyAmount: '₹125',
      feesAmount: '₹150',
      breakdownText: 'Pharmacy (10%): ₹125 -> ₹12.5 | Fees: ₹150',
      customerPayable: '₹162',
      payoutStatus: 'PENDING',
      payoutPercentage: '18.1%',
      isSettled: false,
    ),
    OpCustomerBookingUi(
      id: 'TR2611005',
      bookingDate: '15/11/26 11:07 am',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'K Anurag Sai',
      referredByPhone: '6301181430',
      patientName: 'Mr. VEERU',
      patientAgeGender: '50 yrs • Male',
      patientPhone: '9666060212',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '15/11/26 11:15 - 11:30 AM',
      totalAmount: '₹700',
      pharmacyAmount: '₹170',
      feesAmount: '₹150',
      breakdownText: 'Customer Payable: Pharmacy ₹17 + Fees ₹150',
      customerPayable: '₹187',
      payoutStatus: 'PAID',
      payoutPercentage: '28.71%',
      isSettled: true,
      settledAt: '15/11/26 09:45 am',
    ),
    OpCustomerBookingUi(
      id: 'TR2611002',
      bookingDate: '10/11/26 03:20 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'SRINIVAS',
      referredByPhone: '9579866226',
      orgName: 'MADHAPUR',
      patientName: 'Mr. PRATHEEK',
      patientAgeGender: '22 yrs • Male',
      patientPhone: '9553406245',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '10/11/26 03:40 - 04:00 PM',
      totalAmount: '₹710',
      pharmacyAmount: '₹260',
      feesAmount: '₹450',
      breakdownText: 'Customer Payable: Pharmacy ₹26 + Fees ₹450',
      customerPayable: '₹510',
      payoutStatus: 'PAID',
      payoutPercentage: '71.78%',
      isSettled: true,
      settledAt: '14/11/26 10:19 am',
    ),
    OpCustomerBookingUi(
      id: 'TR2611001',
      bookingDate: '09/11/26 04:17 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: true,
      referredByName: 'Naveen Naidu',
      referredByPhone: '8374328363',
      patientName: 'Mr. NAVEEN',
      patientAgeGender: '37 yrs • Male',
      patientPhone: '7829983566',
      doctorName: 'Dr. MALATHI',
      bookingType: 'N-WALKIN',
      slotTime: '09/11/26 04:40 - 05:00 PM',
      totalAmount: '₹864',
      pharmacyAmount: '₹90',
      feesAmount: '₹100',
      breakdownText: 'Customer Payable: Pharmacy ₹9 + Fees ₹100',
      customerPayable: '₹100',
      payoutStatus: 'PAID',
      payoutPercentage: '28.32%',
      isSettled: true,
      settledAt: '15/11/26 09:31 am',
    ),

    OpCustomerBookingUi(
      id: 'TH2611134',
      bookingDate: '04/11/26 10:48 am',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr MURALI BHASKAR',
      referredByPhone: '9876543210',
      orgName: 'AM CLINICS',
      patientName: 'Mrs. RAMADEVI',
      patientAgeGender: '78 yrs • Female',
      patientPhone: '7900000000',
      doctorName: 'Dr MURALI BHASKAR',
      bookingType: 'R-WALKIN',
      slotTime: '04/11/26 10:48 AM',
      labAmount: '₹1300',
      totalAmount: '₹1300',
      breakdownText: 'Lab: (40%) ₹1300 -> ₹520\nTOTAL: ₹520',
      customerPayable: '₹520',
      payoutStatus: 'PAID',
      payoutPercentage: '40%',
      isSettled: true,
      settledAt: '14/11/26 10:19 am',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹520',
      feesReceived: '₹0',
      totalPayableAll: '₹520',
      alreadyPaid: '₹520',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH261189',
      bookingDate: '01/11/26 01:14 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr MURALI BHASKAR',
      referredByPhone: '9876543210',
      orgName: 'AM CLINICS',
      patientName: 'Mrs. RAMADEVI',
      patientAgeGender: '78 yrs • Female',
      patientPhone: '7900000000',
      doctorName: 'Dr MURALI BHASKAR',
      bookingType: 'N-WALKIN',
      slotTime: '01/11/26 01:15 PM',
      labAmount: '₹3050',
      totalAmount: '₹3050',
      breakdownText: 'Lab: (40%) ₹3050 -> ₹1220\nTOTAL: ₹1220',
      customerPayable: '₹1220',
      payoutStatus: 'PAID',
      payoutPercentage: '40%',
      isSettled: true,
      settledAt: '14/11/26 10:09 am',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹1220',
      feesReceived: '₹0',
      totalPayableAll: '₹1220',
      alreadyPaid: '₹1220',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH2619100',
      bookingDate: '30/10/26 08:23 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr SWETHA CHAVAN',
      referredByPhone: '8309657861',
      orgName: 'CHAVANS CLINIC',
      patientName: 'Mr. S MADHU NABU',
      patientAgeGender: '27 yrs • Male',
      patientPhone: '8309657861',
      doctorName: 'Dr SWETHA CHAVAN',
      bookingType: 'N-WALKIN',
      slotTime: '28/09/26 08:30 PM',
      labAmount: '₹1800',
      totalAmount: '₹1800',
      breakdownText: 'Lab: (50%) ₹1800 -> ₹900\nTOTAL: ₹900',
      customerPayable: '₹900',
      payoutStatus: 'PENDING',
      payoutPercentage: '50%',
      isSettled: false,
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹900',
      feesReceived: '₹0',
      totalPayableAll: '₹900',
      alreadyPaid: '₹0',
      remainingToPay: '₹900',
    ),
    OpCustomerBookingUi(
      id: 'TH2619101',
      bookingDate: '30/10/26 10:43 am',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'DR G VIJAY KUMAR',
      referredByPhone: '7396639211',
      orgName: 'PULSE HEALTH CLINIC',
      patientName: 'Mr. ROHITH MALLIK',
      patientAgeGender: '27 yrs • Male',
      patientPhone: '7396639211',
      doctorName: 'DR G VIJAY KUMAR',
      bookingType: 'N-WALKIN',
      slotTime: '30/10/26 10:45 AM',
      labAmount: '₹1510',
      totalAmount: '₹1510',
      breakdownText: 'Lab: (40%) ₹1510 -> ₹604\nTOTAL: ₹604',
      customerPayable: '₹604',
      payoutStatus: 'PAID',
      payoutPercentage: '40%',
      isSettled: true,
      settledAt: '01/11/26 08:00 pm',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹604',
      feesReceived: '₹0',
      totalPayableAll: '₹604',
      alreadyPaid: '₹604',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH2619102',
      bookingDate: '28/10/26 12:40 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'DR G VIJAY KUMAR',
      referredByPhone: '7396639211',
      orgName: 'PULSE HEALTH CLINIC',
      patientName: 'Mr. SHIVANG',
      patientAgeGender: '27 yrs • Male',
      patientPhone: '7396639211',
      doctorName: 'DR G VIJAY KUMAR',
      bookingType: 'N-WALKIN',
      slotTime: '12/10/26 12:45 PM',
      labAmount: '₹1600',
      totalAmount: '₹1600',
      breakdownText: 'Lab: (40%) ₹1600 -> ₹640\nTOTAL: ₹640',
      customerPayable: '₹640',
      payoutStatus: 'PAID',
      payoutPercentage: '40%',
      isSettled: true,
      settledAt: '01/11/26 08:00 pm',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹640',
      feesReceived: '₹0',
      totalPayableAll: '₹640',
      alreadyPaid: '₹640',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH2619103',
      bookingDate: '24/10/26 10:12 am',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr SWETHA CHAVAN',
      referredByPhone: '8309657861',
      orgName: 'CHAVANS CLINIC',
      patientName: 'Mr. SHIVA KUMAR',
      patientAgeGender: '29 yrs • Male',
      patientPhone: '8309657861',
      doctorName: 'Dr SWETHA CHAVAN',
      bookingType: 'R-WALKIN',
      slotTime: '23/10/26 10:15 AM',
      labAmount: '₹2000',
      totalAmount: '₹2000',
      breakdownText: 'Lab: (50%) ₹2000 -> ₹1000\nTOTAL: ₹1000',
      customerPayable: '₹1000',
      payoutStatus: 'PAID',
      payoutPercentage: '50%',
      isSettled: true,
      settledAt: '01/11/26 08:12 pm',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹1000',
      feesReceived: '₹0',
      totalPayableAll: '₹1000',
      alreadyPaid: '₹1000',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH261853',
      bookingDate: '19/10/26 03:41 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr SWETHA CHAVAN',
      referredByPhone: '8309657861',
      orgName: 'CHAVANS CLINIC',
      patientName: 'Mr. MD. ABRAR',
      patientAgeGender: '24 yrs • Male',
      patientPhone: '8309657861',
      doctorName: 'Dr SWETHA CHAVAN',
      bookingType: 'R-WALKIN',
      slotTime: '19/10/26 03:45 PM',
      labAmount: '₹2000',
      totalAmount: '₹2000',
      breakdownText: 'Lab: (50%) ₹2000 -> ₹1000\nTOTAL: ₹1000',
      customerPayable: '₹1000',
      payoutStatus: 'PAID',
      payoutPercentage: '50%',
      isSettled: true,
      settledAt: '01/11/26 08:12 pm',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹1000',
      feesReceived: '₹0',
      totalPayableAll: '₹1000',
      alreadyPaid: '₹1000',
      remainingToPay: '₹0',
    ),
    OpCustomerBookingUi(
      id: 'TH261834',
      bookingDate: '14/10/26 06:34 pm',
      paymentStatus: 'PAID',
      isCustomerReferral: false,
      referredByName: 'Dr SWETHA CHAVAN',
      referredByPhone: '8309657861',
      orgName: 'CHAVANS CLINIC',
      patientName: 'Mr. NANAJI',
      patientAgeGender: '31 yrs • Male',
      patientPhone: '8309657861',
      doctorName: 'Dr SWETHA CHAVAN',
      bookingType: 'R-WALKIN',
      slotTime: '14/10/26 06:40 PM',
      labAmount: '₹2000',
      totalAmount: '₹2000',
      breakdownText: 'Lab: (50%) ₹2000 -> ₹1000\nTOTAL: ₹1000',
      customerPayable: '₹1000',
      payoutStatus: 'PAID',
      payoutPercentage: '50%',
      isSettled: true,
      settledAt: '01/11/26 08:12 pm',
      serviceReceived: '₹0',
      pharmacyReceived: '₹0',
      labReceived: '₹1000',
      feesReceived: '₹0',
      totalPayableAll: '₹1000',
      alreadyPaid: '₹1000',
      remainingToPay: '₹0',
    ),
  ];
}

String _firstNonEmpty(List<(Map<String, dynamic>, String)> candidates) {
  for (final (map, key) in candidates) {
    final val = _str(map, key);
    if (val.isNotEmpty) return val;
  }
  return '';
}

String _str(Map<String, dynamic> json, String key, {String fallback = ''}) {
  final value = json[key]?.toString().trim();
  return value == null || value.isEmpty || value == 'null' ? fallback : value;
}

num _num(dynamic value) {
  if (value is num) return value;
  return num.tryParse('$value') ?? 0;
}

String _trimNum(num value) {
  if (value % 1 == 0) return value.toInt().toString();
  return value.toStringAsFixed(2);
}

String _inr(num value) {
  final rounded = value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
  return '₹$rounded';
}

String _pct(dynamic amount, dynamic type) {
  final suffix = type?.toString() ?? '%';
  final value = _trimNum(_num(amount));
  return suffix == '₹' ? '₹$value' : '$value$suffix';
}

String _formatShortDate(String raw) {
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw;
  return '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/'
      '${parsed.year.toString().substring(2)}';
}

String _formatDateTime(String raw) {
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw;
  final hour = parsed.hour % 12 == 0 ? 12 : parsed.hour % 12;
  final minute = parsed.minute.toString().padLeft(2, '0');
  final amPm = parsed.hour >= 12 ? 'pm' : 'am';
  return '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/'
      '${parsed.year.toString().substring(2)} '
      '$hour:$minute $amPm';
}

Color _avatarColor(String id) {
  const colors = [
    Color(0xFF26204A),
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
  ];
  return colors[id.hashCode.abs() % colors.length];
}
