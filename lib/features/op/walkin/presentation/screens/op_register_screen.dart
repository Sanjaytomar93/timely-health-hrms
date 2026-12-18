import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_back_button.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/appointments/data/datasources/op_slots_remote_datasource.dart';
import 'package:timelay_health/features/op/appointments/presentation/models/op_slots_ui.dart';
import 'package:timelay_health/features/op/customer/data/datasources/op_customer_remote_datasource.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_ui.dart';
import 'package:timelay_health/features/op/customer/presentation/screens/op_customer_management_screen.dart';
import 'package:timelay_health/features/op/doctors/data/datasources/op_doctors_remote_datasource.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';
import 'package:timelay_health/features/op/services/data/datasources/op_services_remote_datasource.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_booking_success_dialog.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_registration_datetime_card.dart';

class OpRegisterScreen extends StatefulWidget {
  const OpRegisterScreen({super.key, this.onMenuTap, this.editPatient});

  final VoidCallback? onMenuTap;
  final OpWalkinPatientUi? editPatient;

  @override
  State<OpRegisterScreen> createState() => _OpRegisterScreenState();
}

class _OpRegisterScreenState extends State<OpRegisterScreen> {
  int _step = 0;

  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _address = TextEditingController();
  final _landmark = TextEditingController();
  final _pincode = TextEditingController();
  final _city = TextEditingController();
  final _service = TextEditingController();
  final _price = TextEditingController();
  final _reason = TextEditingController();
  final _amountReceived = TextEditingController();
  final _discount = TextEditingController();
  final _transactionId = TextEditingController();

  String? _title;
  String _gender = 'Male';
  String? _customer;
  String? _refDoctor;
  String? _referralCustomerId;
  String? _referralDoctorId;
  String? _doctor;
  String? _doctorId;
  String? _slot;
  String _paymentMode = 'Select Mode';
  String _discountType = '₹ (Rupees)';
  String? _serviceType;
  DateTime? _dob;
  DateTime _appointmentDate = DateTime.now();
  late DateTime _regDate;
  late TimeOfDay _regTime;
  bool _regCustomized = false;
  bool _apptTouched = false;
  final List<({String name, String price})> _services = [];
  final List<_LabAmountItem> _labItems = [];
  final List<_LabAmountItem> _pharmacyItems = [];
  final OpServicesRemoteDataSource _servicesRemote =
      OpServicesRemoteDataSource();
  final OpCustomerRemoteDataSource _customerRemote =
      OpCustomerRemoteDataSource();
  final OpDoctorsRemoteDataSource _doctorsRemote = OpDoctorsRemoteDataSource();
  final OpSlotsRemoteDataSource _slotsRemote = OpSlotsRemoteDataSource();
  final OpWalkinRemoteDataSource _walkinRemote = OpWalkinRemoteDataSource();
  List<OpServiceUi> _catalogServices = const [];
  bool _loadingServices = false;
  String? _servicesError;
  bool _saving = false;
  bool _searchingExisting = false;
  bool _showExistingBanner = false;
  Map<String, dynamic>? _existingPatient;
  Timer? _phoneLookupTimer;
  int _phoneLookupReq = 0;
  Timer? _pincodeTimer;
  int _pincodeReq = 0;
  bool _fetchingCity = false;
  List<({String area, String district, String state, String pincode})>
      _citySuggestions = const [];
  bool _showCitySuggestions = false;

  bool get _isEdit => widget.editPatient != null;
  bool get _isAdmin => AuthSession.currentEmployee?.isAdmin ?? false;
  bool get _lockAmounts => _isEdit;
  bool get _lockServices => _isEdit && !_isAdmin;
  List<({String id, String name})> _referralCustomers = const [];
  List<({String id, String name})> _referralDoctors = const [];
  List<OpDoctorUi> _opDoctorList = const [];
  List<String> _availableSlots = const [];
  List<OpSlotUi> _slotObjects = const [];
  String? _slotId;
  bool _loadingReferrals = false;
  bool _loadingOpDoctors = false;
  bool _loadingSlots = false;
  int? _doctorFee;
  double _editLabTotal = 0;
  double _editMedicineTotal = 0;
  double _editReferralCommission = 0;
  double _editClinicItemDisc = 0;

  static const _titles = [
    'Mr.',
    'Mrs.',
    'Ms.',
    'Miss.',
    'Master',
    'Baby',
    'Dr.',
  ];
  static const _genders = ['Male', 'Female', 'Other'];
  static const _modes = ['Cash', 'Online', 'Card', 'Due'];
  static const _itemPaymentTypes = [
    'Cash',
    'Online',
    'Wallet',
    'Credit Card',
  ];
  static const _discountTypes = ['₹ (Rupees)', '% (Percent)'];
  static const _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _serviceTypes = [
    (
      'Clinic Service',
      'Clinic services with payment.',
      Icons.local_hospital_outlined,
    ),
    (
      'Doctor Consultation',
      'Choose doctor, date & slot.',
      Icons.medical_services_outlined,
    ),
    ('Lab', 'Lab amounts with payment.', Icons.science_outlined),
    ('Pharmacy', 'Medicines with payment.', Icons.local_pharmacy_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _regDate = DateTime(now.year, now.month, now.day);
    _regTime = TimeOfDay(hour: now.hour, minute: now.minute);
    if (_isEdit) _prefillFromEditPatient();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus();
      if (_isEdit &&
          _serviceType == 'Doctor Consultation' &&
          (_doctorId ?? '').isNotEmpty) {
        _loadOpDoctors();
        _loadDoctorSlots(clearSelection: false);
      }
    });
  }

  String _idOf(dynamic value) {
    if (value == null) return '';
    if (value is Map) {
      return (value['_id'] ?? value['id'] ?? '').toString().trim();
    }
    final s = value.toString().trim();
    if (s.isEmpty || s == 'null' || s.startsWith('{')) return '';
    return s;
  }

  DateTime? _parseBookingDate(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.isEmpty) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    if (m != null) {
      return DateTime(
        int.parse(m.group(1)!),
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
      );
    }
    return DateTime.tryParse(s)?.toLocal();
  }

  void _onPhoneChanged(String raw) {
    setState(() {});
    _phoneLookupTimer?.cancel();
    if (_isEdit) {
      setState(() {
        _existingPatient = null;
        _showExistingBanner = false;
        _searchingExisting = false;
      });
      return;
    }
    final phone = raw.replaceAll(RegExp(r'\D'), '');
    if (phone.length < 7) {
      setState(() {
        _existingPatient = null;
        _showExistingBanner = false;
        _searchingExisting = false;
      });
      return;
    }
    setState(() => _searchingExisting = true);
    final req = ++_phoneLookupReq;
    _phoneLookupTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final bookings = await _walkinRemote.getBookingsByPhone(phone);
        if (!mounted || req != _phoneLookupReq) return;
        final matches = bookings.where((b) {
          final p = (b['patientPhone'] ?? '').toString().replaceAll(
            RegExp(r'\D'),
            '',
          );
          return p == phone || p.endsWith(phone) || phone.endsWith(p);
        }).toList();
        matches.sort((a, b) {
          final da = DateTime.tryParse('${a['createdAt'] ?? ''}') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final db = DateTime.tryParse('${b['createdAt'] ?? ''}') ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });
        final latest = matches.isEmpty ? null : matches.first;
        setState(() {
          _existingPatient = latest;
          _showExistingBanner = latest != null;
          _searchingExisting = false;
        });
      } catch (_) {
        if (!mounted || req != _phoneLookupReq) return;
        setState(() {
          _existingPatient = null;
          _showExistingBanner = false;
          _searchingExisting = false;
        });
      }
    });
  }

  void _autoFillExistingCustomer() {
    final b = _existingPatient;
    if (b == null) return;

    final title = (b['patientTitle'] ?? '').toString().trim();
    final gender = (b['patientGender'] ?? '').toString().trim();
    final refC = (b['referredByCustomer'] ?? '').toString().trim();
    final refD = (b['referredByDoctor'] ?? '').toString().trim();
    final refCId = (b['referralCustomerId'] ?? '').toString().trim();
    final refDId = (b['referralDoctorId'] ?? '').toString().trim();
    final name = (b['patientName'] ?? '').toString().trim();

    setState(() {
      _title = _titles.contains(title) ? title : null;
      _name.text = name.toUpperCase();
      _age.text = '${b['patientAge'] ?? ''}';
      _gender = _genders.contains(gender) ? gender : _gender;
      _phone.text = (b['patientPhone'] ?? _phone.text).toString();
      _address.text = (b['patientAddress'] ?? '').toString();
      _landmark.text = (b['patientLandmark'] ?? '').toString();
      _city.text = (b['patientCity'] ?? '').toString();
      _pincode.text = (b['patientPincode'] ?? '').toString();
      _dob = DateTime.tryParse((b['patientDob'] ?? '').toString());
      _customer = refC.isEmpty ? null : refC;
      _refDoctor = refD.isEmpty ? null : refD;
      _referralCustomerId = refCId.isEmpty ? null : refCId;
      _referralDoctorId = refDId.isEmpty ? null : refDId;
      _showExistingBanner = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Basic details auto-filled for customer ${name.isEmpty ? 'found' : name}! Please add services now.',
          style: portalText(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1D4ED8),
      ),
    );
  }

  String _fmtDisplayDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  void _prefillFromEditPatient() {
    final p = widget.editPatient;
    if (p == null) return;
    final b = p.bookingData;

    final title = (b['patientTitle'] ?? '').toString().trim();
    _title = _titles.contains(title) ? title : null;
    _name.text = (b['patientName'] ?? p.name).toString().toUpperCase();
    _age.text = (b['patientAge'] ?? p.age).toString();
    final gender = (b['patientGender'] ?? p.gender).toString().trim();
    _gender = _genders.contains(gender) ? gender : 'Male';
    _phone.text = (b['patientPhone'] ?? p.phone).toString();
    _address.text = (b['patientAddress'] ?? '').toString();
    _landmark.text = (b['patientLandmark'] ?? '').toString();
    _city.text = (b['patientCity'] ?? '').toString();
    _pincode.text = (b['patientPincode'] ?? '').toString();
    _reason.text = (b['purpose'] ?? '').toString();
    _dob = DateTime.tryParse((b['patientDob'] ?? '').toString());

    final appt = _parseBookingDate(b['appointmentDate'] ?? b['date']);
    if (appt != null) _appointmentDate = appt;

    final refC = (b['referredByCustomer'] ?? '').toString().trim();
    _customer = refC.isEmpty ? null : refC;
    final refD = (b['referredByDoctor'] ?? '').toString().trim();
    _refDoctor = refD.isEmpty ? null : refD;
    final refCId = (b['referralCustomerId'] ?? '').toString().trim();
    _referralCustomerId = refCId.isEmpty ? null : refCId;
    final refDId = (b['referralDoctorId'] ?? '').toString().trim();
    _referralDoctorId = refDId.isEmpty ? null : refDId;

    final pay = (b['paymentType'] ?? b['paymentMode'] ?? '').toString().trim();
    if (pay.isNotEmpty && pay.toLowerCase() != 'n/a') {
      _paymentMode = _modes.firstWhere(
        (m) => m.toLowerCase() == pay.toLowerCase(),
        orElse: () => 'Select Mode',
      );
    }

    final rawPs = (b['paymentStatus'] ?? '').toString().trim().toLowerCase();
    var paidAmt = double.tryParse('${b['amountPaid'] ?? b['partialAmount'] ?? ''}');
    if ((paidAmt == null || paidAmt <= 0) && rawPs == 'paid') {
      paidAmt = double.tryParse(
            '${b['finalPayable'] ?? b['finalPayableAmount'] ?? b['grandTotal'] ?? b['totalAmount'] ?? 0}',
          ) ??
          0;
    }
    if (paidAmt != null && paidAmt > 0) {
      _amountReceived.text = paidAmt == paidAmt.roundToDouble()
          ? '${paidAmt.toInt()}'
          : paidAmt.toStringAsFixed(2);
    }
    final disc = b['discount'];
    if (disc != null && '$disc' != '0') _discount.text = '$disc';
    if ((b['discountType'] ?? '').toString().contains('%')) {
      _discountType = '% (Percent)';
    }
    final txn = (b['transactionId'] ?? '').toString();
    if (txn.isNotEmpty) _transactionId.text = txn;

    final slotDetails = b['slotDetails'];
    final slotMap = slotDetails is Map ? slotDetails : null;
    final slotObj = b['slotId'] is Map ? b['slotId'] as Map : null;
    var doctorId = _idOf(b['doctorId']);
    if (doctorId.isEmpty) doctorId = _idOf(slotMap?['doctorId']);
    if (doctorId.isEmpty) doctorId = _idOf(slotObj?['doctorId']);
    final doctorName = () {
      final d = (b['doctorName'] ?? '').toString().trim();
      if (d.isNotEmpty) return d;
      final fromSlot = (slotMap?['doctorName'] ?? '').toString().trim();
      if (fromSlot.isNotEmpty) return fromSlot;
      return (slotObj?['doctorName'] ?? '').toString().trim();
    }();
    final labItems = b['labItems'];
    final medItems = b['medicineItems'];
    final labTotal = double.tryParse('${b['labTotal'] ?? 0}') ?? 0;
    final medTotal = double.tryParse('${b['medicineTotal'] ?? 0}') ?? 0;
    _editLabTotal = labTotal;
    _editMedicineTotal = medTotal;
    _editReferralCommission =
        double.tryParse('${b['referralCommission'] ?? 0}') ?? 0;

    if (doctorId.isNotEmpty || doctorName.isNotEmpty) {
      _serviceType = 'Doctor Consultation';
      _doctorId = doctorId.isEmpty ? null : doctorId;
      _doctor = doctorName.isEmpty ? null : doctorName;
      final fee = b['consultationFee'] ??
          slotMap?['consultationFee'] ??
          slotObj?['consultationFee'];
      _doctorFee = int.tryParse('$fee');
      final s = (slotMap?['startTime'] ?? slotObj?['startTime'] ?? '')
          .toString()
          .trim();
      final e = (slotMap?['endTime'] ?? slotObj?['endTime'] ?? '')
          .toString()
          .trim();
      if (s.isNotEmpty && e.isNotEmpty) {
        _slot = '$s – $e';
      } else if (s.isNotEmpty) {
        _slot = s;
      }
      final sidFromDetails = _idOf(slotMap);
      final sidFromField = _idOf(b['slotId']);
      final sid = sidFromDetails.isNotEmpty
          ? sidFromDetails
          : (sidFromField.isNotEmpty ? sidFromField : _idOf(slotObj));
      if (sid.isNotEmpty) _slotId = sid;
    } else if ((labItems is List && labItems.isNotEmpty) || labTotal > 0) {
      _serviceType = 'Lab';
    } else if ((medItems is List && medItems.isNotEmpty) || medTotal > 0) {
      _serviceType = 'Pharmacy';
    } else {
      _serviceType = 'Clinic Service';
    }

    final services = b['services'] ?? b['serviceItems'];
    _editClinicItemDisc = 0;
    if (services is List) {
      for (final s in services) {
        if (s is! Map) continue;
        final name = (s['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        final cat = (s['category'] ?? '').toString().toLowerCase();
        if (cat == 'lab' || cat == 'pharmacy') continue;
        final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
        final dRaw = double.tryParse('${s['discount'] ?? 0}') ?? 0;
        final dType =
            (s['discountType'] ?? '₹').toString().contains('%') ? '%' : '₹';
        final dAmt = dType == '%' ? price * dRaw / 100 : dRaw;
        _editClinicItemDisc += dAmt < 0 ? 0 : dAmt;
        _services.add((name: name, price: '${s['price'] ?? 0}'));
      }
    }
    if (_services.isEmpty &&
        _serviceType == 'Doctor Consultation' &&
        (_doctorFee ?? 0) > 0) {
      _services.add((name: 'Doctor Consultation', price: '$_doctorFee'));
    }

    _prefillBillItems(_labItems, labItems);
    _prefillBillItems(_pharmacyItems, medItems);
  }

  void _prefillBillItems(List<_LabAmountItem> target, dynamic raw) {
    if (raw is! List) return;
    for (final item in raw) {
      if (item is! Map) continue;
      target.add(
        _LabAmountItem(
          name: (item['name'] ??
                  item['testName'] ??
                  item['medicineName'] ??
                  '')
              .toString(),
          amount: '${item['amount'] ?? item['price'] ?? 0}',
          discount: '${item['discount'] ?? ''}',
          discType: (item['discountType'] ?? '₹').toString().contains('%')
              ? '%'
              : '₹',
          payment: '${item['paidAmount'] ?? item['payment'] ?? ''}',
          paymentType:
              (item['paymentMode'] ?? item['paymentType'] ?? '').toString(),
        ),
      );
    }
  }

  String _fmtApiDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime? _parseSlotStart(String raw) {
    final cleaned = raw.trim().toUpperCase();
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)?$',
    ).firstMatch(cleaned);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? 0;
    final minute = int.tryParse(match.group(2)!) ?? 0;
    final period = match.group(3);
    if (period == 'AM') {
      if (hour == 12) hour = 0;
    } else if (period == 'PM') {
      if (hour != 12) hour += 12;
    }
    final d = _appointmentDate;
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  bool _isUpcomingSlot(OpSlotUi slot) {
    final start = _parseSlotStart(slot.startTime);
    if (start == null) return true;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final slotDay = DateTime(start.year, start.month, start.day);
    // React parity: only hide past times when appointment date is today
    if (slotDay != today) return true;
    return !start.isBefore(now);
  }

  String _slotLabel(OpSlotUi s) {
    final start = s.startTime.trim();
    final end = s.endTime.trim();
    final fee = s.fee > 0 ? s.fee : (_doctorFee ?? 0);
    final base = end.isEmpty
        ? (fee > 0 ? '$start (₹$fee)' : start)
        : (fee > 0 ? '$start – $end (₹$fee)' : '$start – $end');
    if (s.status == OpSlotStatus.booked) return '$base (Booked)';
    if (s.status == OpSlotStatus.blocked) return '$base (Blocked)';
    return base;
  }

  Future<void> _loadDoctorSlots({bool clearSelection = true}) async {
    final doctorId = (_doctorId ?? '').trim();
    if (doctorId.isEmpty) {
      setState(() {
        _availableSlots = const [];
        _slotObjects = const [];
        if (clearSelection) {
          _slot = null;
          _slotId = null;
        }
      });
      return;
    }
    final keepSlotId = clearSelection ? null : _slotId;
    final keepSlotLabel = clearSelection ? null : _slot;
    setState(() {
      _loadingSlots = true;
      if (clearSelection) {
        _slot = null;
        _slotId = null;
      }
      _availableSlots = const [];
      _slotObjects = const [];
    });
    try {
      final date = _fmtApiDate(_appointmentDate);
      final dayOfWeek = _weekDays[_appointmentDate.weekday - 1];
      final response = await _slotsRemote.getAppointmentSlots(
        date: date,
        doctorId: doctorId,
        dayOfWeek: dayOfWeek,
      );
      if (!mounted) return;
      final keepId = (keepSlotId ?? '').trim();
      final seen = <String>{};
      final objs = <OpSlotUi>[];
      for (final s in response.slots) {
        if (s.startTime.trim().isEmpty) continue;
        final slotDate = s.date.trim();
        final matchesDate = slotDate.isNotEmpty
            ? slotDate.startsWith(date)
            : (s.day.trim().isEmpty ||
                s.day.toLowerCase() == dayOfWeek.toLowerCase());
        if (!matchesDate && s.id != keepId) continue;
        if (s.status == OpSlotStatus.blocked && s.id != keepId) continue;
        if (keepId.isNotEmpty && s.id == keepId) {
          objs.add(s);
          seen.add(s.startTime.trim());
          continue;
        }
        if (!_isUpcomingSlot(s)) continue;
        final key = s.startTime.trim();
        if (seen.contains(key)) continue;
        seen.add(key);
        objs.add(s);
      }
      objs.sort((a, b) {
        final am = _parseSlotStart(a.startTime);
        final bm = _parseSlotStart(b.startTime);
        if (am == null && bm == null) return 0;
        if (am == null) return 1;
        if (bm == null) return -1;
        return am.compareTo(bm);
      });
      String? nextSlotId = keepId.isEmpty ? null : keepId;
      String? nextSlotLabel = keepSlotLabel;
      if (nextSlotId != null) {
        final idx = objs.indexWhere((s) => s.id == nextSlotId);
        if (idx >= 0) {
          nextSlotLabel = _slotLabel(objs[idx]);
        } else if ((nextSlotLabel ?? '').trim().isEmpty) {
          nextSlotId = null;
        }
      }
      setState(() {
        _slotObjects = objs;
        _availableSlots = objs.map(_slotLabel).toList(growable: false);
        _slotId = nextSlotId;
        _slot = nextSlotLabel;
        _loadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _availableSlots = const [];
        _slotObjects = const [];
        _loadingSlots = false;
      });
    }
  }

  @override
  void dispose() {
    _phoneLookupTimer?.cancel();
    _pincodeTimer?.cancel();
    _phone.dispose();
    _name.dispose();
    _age.dispose();
    _address.dispose();
    _landmark.dispose();
    _pincode.dispose();
    _city.dispose();
    _service.dispose();
    _price.dispose();
    _reason.dispose();
    _amountReceived.dispose();
    _discount.dispose();
    _transactionId.dispose();
    super.dispose();
  }

  void _onPincodeChanged(String raw) {
    if (_isEdit) return;
    final value = raw.replaceAll(RegExp(r'\D'), '');
    _pincodeTimer?.cancel();
    if (value.length < 6) {
      setState(() {
        _citySuggestions = const [];
        _showCitySuggestions = false;
        _fetchingCity = false;
        if (_city.text.trim().isNotEmpty &&
            (_city.text.contains(',') || _city.text == 'Auto City')) {
          _city.clear();
        }
      });
      return;
    }
    setState(() => _fetchingCity = true);
    final req = ++_pincodeReq;
    _pincodeTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final uri = Uri.parse(
          'https://api.postalpincode.in/pincode/${Uri.encodeComponent(value)}',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 20));
        if (!mounted || req != _pincodeReq) return;
        if (res.statusCode < 200 || res.statusCode >= 300) {
          setState(() {
            _fetchingCity = false;
            _citySuggestions = const [];
            _showCitySuggestions = false;
          });
          return;
        }
        final decoded = jsonDecode(res.body);
        if (decoded is! List || decoded.isEmpty) {
          setState(() {
            _fetchingCity = false;
            _citySuggestions = const [];
            _showCitySuggestions = false;
          });
          return;
        }
        final first = decoded.first;
        if (first is! Map || first['Status']?.toString() != 'Success') {
          setState(() {
            _fetchingCity = false;
            _citySuggestions = const [];
            _showCitySuggestions = false;
          });
          return;
        }
        final offices = first['PostOffice'];
        if (offices is! List || offices.isEmpty) {
          setState(() {
            _fetchingCity = false;
            _citySuggestions = const [];
            _showCitySuggestions = false;
          });
          return;
        }
        final suggestions = offices
            .whereType<Map>()
            .map((o) {
              final area = (o['Name'] ?? '').toString().trim();
              final district = (o['District'] ?? '').toString().trim();
              final state = (o['State'] ?? '').toString().trim();
              final pin = (o['Pincode'] ?? value).toString().trim();
              return (
                area: area,
                district: district,
                state: state,
                pincode: pin,
              );
            })
            .where((e) => e.area.isNotEmpty || e.district.isNotEmpty)
            .toList(growable: false);
        final top = suggestions.isNotEmpty ? suggestions.first : null;
        final fullCity = top == null
            ? ''
            : [top.area, top.district, top.state]
                .where((e) => e.isNotEmpty)
                .join(', ');
        setState(() {
          _fetchingCity = false;
          _citySuggestions = suggestions;
          _showCitySuggestions = suggestions.length > 1;
          if (fullCity.isNotEmpty) _city.text = fullCity;
        });
      } catch (_) {
        if (!mounted || req != _pincodeReq) return;
        setState(() {
          _fetchingCity = false;
          _citySuggestions = const [];
          _showCitySuggestions = false;
        });
      }
    });
  }

  void _selectCitySuggestion(
    ({String area, String district, String state, String pincode}) sug,
  ) {
    final full = [sug.area, sug.district, sug.state]
        .where((e) => e.isNotEmpty)
        .join(', ');
    setState(() {
      if (full.isNotEmpty) _city.text = full;
      if (sug.pincode.isNotEmpty) _pincode.text = sug.pincode;
      _showCitySuggestions = false;
    });
  }

  void _pop() {
    final fn = widget.onMenuTap;
    if (fn != null) {
      fn();
      return;
    }
    Navigator.of(context).maybePop();
  }

  List<_LabAmountItem> get _activeBillItems {
    if (_serviceType == 'Lab') return _labItems;
    if (_serviceType == 'Pharmacy') return _pharmacyItems;
    return const [];
  }

  bool get _usesItemPayments =>
      _serviceType == 'Lab' || _serviceType == 'Pharmacy';

  double get _servicesTotal => _services.fold<double>(
        0,
        (sum, e) => sum + (double.tryParse(e.price.trim()) ?? 0),
      );

  double get _subtotal {
    double base;
    if (_usesItemPayments) {
      base =
          _activeBillItems.fold<double>(0, (sum, e) => sum + e.amountValue);
    } else if (_serviceType == 'Doctor Consultation') {
      base = _servicesTotal > 0
          ? _servicesTotal
          : (_doctorFee ?? 0).toDouble();
    } else {
      base = _servicesTotal;
    }
    if (_isEdit && _editClinicItemDisc > 0) {
      final net = base - _editClinicItemDisc;
      return net < 0 ? 0 : net;
    }
    return base;
  }

  double get _labDiscountTotal =>
      _activeBillItems.fold<double>(0, (sum, e) => sum + e.discountValue);

  double get _labPaymentTotal =>
      _activeBillItems.fold<double>(0, (sum, e) => sum + e.paymentValue);

  double get _labDueTotal =>
      _activeBillItems.fold<double>(0, (sum, e) => sum + e.dueValue);

  double get _discountValue {
    final raw = double.tryParse(_discount.text.trim()) ?? 0;
    if (raw <= 0) return 0;
    final computed =
        _discountType.startsWith('%') ? _subtotal * (raw / 100) : raw;
    if (computed <= 0) return 0;
    if (computed > _subtotal) return _subtotal;
    return computed;
  }

  double get _payable {
    if (_usesItemPayments) {
      final v = _subtotal - _labDiscountTotal;
      return v < 0 ? 0 : v;
    }
    final v = _subtotal - _discountValue;
    return v < 0 ? 0 : v;
  }

  double get _editServicesSubtotal {
    double gross = 0;
    if (_services.isNotEmpty) {
      gross = _servicesTotal;
    } else if (_serviceType == 'Doctor Consultation') {
      gross = (_doctorFee ?? 0).toDouble();
    }
    final net = gross - _editClinicItemDisc;
    return net < 0 ? 0 : net;
  }

  double get _editLabAmount {
    if (_labItems.isNotEmpty) {
      return _labItems.fold<double>(0, (s, e) => s + e.amountValue);
    }
    return _editLabTotal;
  }

  double get _editMedicineAmount {
    if (_pharmacyItems.isNotEmpty) {
      return _pharmacyItems.fold<double>(0, (s, e) => s + e.amountValue);
    }
    return _editMedicineTotal;
  }

  double get _editSubtotal =>
      _editServicesSubtotal + _editLabAmount + _editMedicineAmount;

  double get _editCommissionAmount {
    final pct = _editReferralCommission;
    if (pct <= 0 || _editSubtotal <= 0) return 0;
    return (_editSubtotal * pct) / 100;
  }

  double get _editDiscountAmount {
    final raw = double.tryParse(_discount.text.trim()) ?? 0;
    if (raw <= 0) return 0;
    final computed =
        _discountType.startsWith('%') ? _editSubtotal * (raw / 100) : raw;
    if (computed <= 0) return 0;
    if (computed > _editSubtotal) return _editSubtotal;
    return computed;
  }

  double get _editPayable {
    final v =
        _editSubtotal - _editCommissionAmount - _editDiscountAmount;
    return v < 0 ? 0 : v;
  }

  double get _editReceived =>
      double.tryParse(_amountReceived.text.trim()) ?? 0;

  double get _editDue {
    final v = _editPayable - _editReceived;
    return v < 0 ? 0 : v;
  }

  String get _paymentModeApi {
    switch (_paymentMode) {
      case 'Cash':
        return 'cash';
      case 'Online':
        return 'online';
      case 'Card':
        return 'card';
      case 'Due':
        return 'due';
      default:
        return _paymentMode.toLowerCase();
    }
  }

  String _paymentStatusOf(double received, double payable) {
    if (payable <= 0) return 'Due';
    if (received <= 0) return 'Due';
    if (received >= payable) return 'Paid';
    return 'Partial';
  }

  double _amountPaidOf(double received, double payable) {
    final status = _paymentStatusOf(received, payable);
    if (status == 'Paid') return payable;
    if (status == 'Partial') {
      return received > payable ? payable : received;
    }
    return 0;
  }

  String _modeDisplay(String mode) {
    final s = mode.trim().toLowerCase();
    if (s == 'cash') return 'Cash';
    if (s == 'online') return 'Online';
    if (s == 'card' || s == 'credit card') return 'Credit Card';
    if (s == 'wallet') return 'Wallet';
    if (s == 'due') return 'Due';
    if (mode.isEmpty) return 'Cash';
    return mode;
  }

  double get _received {
    if (_usesItemPayments) return _labPaymentTotal;
    return double.tryParse(_amountReceived.text.trim()) ?? 0;
  }

  double get _due {
    if (_usesItemPayments) return _labDueTotal < 0 ? 0 : _labDueTotal;
    final v = _payable - _received;
    return v < 0 ? 0 : v;
  }

  void _syncEnterAmountToPayable() {
    if (_isEdit) return;
    if (_paymentMode == 'Due') {
      if (_amountReceived.text != '0' && _amountReceived.text != '0.0') {
        _amountReceived.text = '0';
      }
      return;
    }
    final p = _payable;
    if (p <= 0) {
      if (_amountReceived.text.isNotEmpty) _amountReceived.clear();
      return;
    }
    final text =
        p == p.roundToDouble() ? '${p.toInt()}' : p.toStringAsFixed(2);
    if (_amountReceived.text == text) return;
    _amountReceived.text = text;
  }

  bool get _hasPaymentMode => _paymentMode != 'Select Mode';

  bool get _isDuePayment => _paymentMode == 'Due';

  String _clinicPayStatusLabel({
    required double received,
    required double payable,
  }) {
    if (!_hasPaymentMode) return 'Select Mode';
    if (_isDuePayment) return 'Due';
    return _paymentStatusOf(received, payable);
  }

  bool get _hasBillItems {
    if (_usesItemPayments) return _activeBillItems.isNotEmpty;
    if (_serviceType == 'Doctor Consultation') {
      return _services.isNotEmpty || (_doctorFee ?? 0) > 0;
    }
    return _services.isNotEmpty;
  }

  bool get _phoneValid =>
      _phone.text.replaceAll(RegExp(r'\D'), '').length >= 10;

  Future<void> _pickDate({required bool dob}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final apptInitial = _appointmentDate.isBefore(today) ? today : _appointmentDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: dob ? (_dob ?? DateTime(1995, 1, 1)) : apptInitial,
      firstDate: dob ? DateTime(1920) : today,
      lastDate: dob ? now : now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: OpColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: OpColors.heading,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      if (dob) {
        _dob = picked;
        final years = now.year - picked.year;
        final before = now.month < picked.month ||
            (now.month == picked.month && now.day < picked.day);
        _age.text = '${before ? years - 1 : years}';
      } else {
        _appointmentDate = picked;
        _apptTouched = true;
        _slot = null;
        _slotId = null;
        _availableSlots = const [];
        _slotObjects = const [];
      }
    });
    if (!dob) _loadDoctorSlots();
  }

  void _applyRegistrationDateTime(
    DateTime date, {
    TimeOfDay? time,
    required bool customized,
  }) {
    final nextDate = DateTime(date.year, date.month, date.day);
    final syncAppt = !_apptTouched && nextDate != _appointmentDate;
    setState(() {
      _regDate = nextDate;
      if (time != null) _regTime = time;
      _regCustomized = customized;
      if (syncAppt) {
        _appointmentDate = nextDate;
        _slot = null;
        _slotId = null;
        _availableSlots = const [];
        _slotObjects = const [];
      }
    });
    if (syncAppt &&
        _serviceType == 'Doctor Consultation' &&
        (_doctorId ?? '').isNotEmpty) {
      _loadDoctorSlots();
    }
  }

  Future<void> _pickRegistrationDate() async {
    final picked = await showOpRegistrationDatePicker(
      context: context,
      initialDate: _regDate,
    );
    if (!mounted || picked == null) return;
    _applyRegistrationDateTime(picked, customized: true);
  }

  Future<void> _pickRegistrationTime() async {
    final picked = await showOpRegistrationTimePicker(
      context: context,
      initialTime: _regTime,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _regTime = picked;
      _regCustomized = true;
    });
  }

  void _resetRegistrationDateTimeToNow() {
    final now = DateTime.now();
    _applyRegistrationDateTime(
      now,
      time: TimeOfDay(hour: now.hour, minute: now.minute),
      customized: false,
    );
  }

  static String? _genderFromTitle(String title) {
    switch (title) {
      case 'Mr.':
      case 'Master':
        return 'Male';
      case 'Mrs.':
      case 'Ms.':
      case 'Miss.':
        return 'Female';
      default:
        return null;
    }
  }

  Future<void> _pickOption({
    required String label,
    required List<String> options,
    required String? current,
    required ValueChanged<String> onSelect,
    bool compact = false,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OpPickerSheet(
        label: label,
        options: options,
        selected: current,
        compact: compact,
      ),
    );
    if (result != null) onSelect(result);
  }

  Future<void> _confirm() async {
    HapticFeedback.lightImpact();
    if (_isEdit) {
      await _saveEdit();
      return;
    }
    await _saveBook();
  }

  void _toastError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OpColors.red,
        content: Text(
          msg,
          style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Future<void> _saveBook() async {
    if ((_title ?? '').trim().isEmpty) {
      _toastError('Please select title');
      return;
    }
    if (_name.text.trim().isEmpty || !_phoneValid) {
      _toastError('Name and valid phone are required');
      return;
    }
    if ((_serviceType ?? '').isEmpty) {
      _toastError('Please select a service type');
      return;
    }
    final isClinic = _serviceType == 'Clinic Service';
    final isDoctor = _serviceType == 'Doctor Consultation';
    final isLab = _serviceType == 'Lab';
    final isPharmacy = _serviceType == 'Pharmacy';

    if (isClinic && _services.isEmpty) {
      _toastError('Please add at least one clinic service.');
      return;
    }
    if (isDoctor && (_doctorId == null || _doctorId!.isEmpty)) {
      _toastError('Please select a doctor for the consultation.');
      return;
    }
    if (isDoctor && (_slotId == null || _slotId!.isEmpty)) {
      _toastError('Please select a slot for the selected doctor.');
      return;
    }
    if (isLab && _labItems.isEmpty) {
      _toastError('Please add at least one lab amount.');
      return;
    }
    if (isPharmacy && _pharmacyItems.isEmpty) {
      _toastError('Please add at least one pharmacy amount.');
      return;
    }
    if ((isClinic || isDoctor) &&
        _paymentMode == 'Select Mode' &&
        _payable > 0) {
      _toastError('Please select payment mode.');
      return;
    }

    setState(() => _saving = true);
    try {
      final payable = _payable;
      final received =
          (!_usesItemPayments && _isDuePayment) ? 0.0 : _received;
      final status = (!_usesItemPayments && _isDuePayment)
          ? 'Due'
          : _paymentStatusOf(received, payable);
      final amountPaid =
          (!_usesItemPayments && _isDuePayment) ? 0.0 : _amountPaidOf(received, payable);
      final balance = payable - amountPaid < 0 ? 0.0 : payable - amountPaid;
      final discAmt = _usesItemPayments ? _labDiscountTotal : _discountValue;
      final discTypeRaw = _discountType.startsWith('%') ? '%' : '₹';

      List<Map<String, dynamic>> svcPayload = [];
      var bookingDiscountOut = discAmt;
      var bookingDiscountTypeOut = _usesItemPayments ? '₹' : discTypeRaw;
      var subtotalOut = _subtotal;
      if (!_usesItemPayments) {
        var remainingPaid = amountPaid;
        final itemMode =
            _isDuePayment ? '' : _modeDisplay(_paymentModeApi);
        final sourceServices = List<({String name, String price})>.from(
          _services,
        );
        if (sourceServices.isEmpty &&
            isDoctor &&
            (_doctorFee ?? 0) > 0) {
          sourceServices.add((
            name: 'Doctor Consultation',
            price: '$_doctorFee',
          ));
        }
        final prices = sourceServices
            .map((s) => double.tryParse(s.price) ?? 0)
            .toList();
        final sumPrice =
            prices.fold<double>(0, (a, b) => a + b);
        final distributeDisc = discAmt > 0 && sumPrice > 0;
        var remainingDisc = discAmt;
        var sumNetAfter = 0.0;
        svcPayload = [
          for (var i = 0; i < sourceServices.length; i++)
            () {
              final s = sourceServices[i];
              final price = prices[i];
              var itemDisc = 0.0;
              var itemDiscType = '₹';
              if (distributeDisc) {
                if (discTypeRaw == '%') {
                  itemDisc =
                      double.tryParse(_discount.text.trim()) ?? 0;
                  itemDiscType = '%';
                } else {
                  final share = i == sourceServices.length - 1
                      ? remainingDisc
                      : ((discAmt * price) / sumPrice * 100).round() /
                          100;
                  remainingDisc =
                      ((remainingDisc - share) * 100).round() / 100;
                  itemDisc = share;
                  itemDiscType = '₹';
                }
              }
              final discValue = itemDiscType == '%'
                  ? price * itemDisc / 100
                  : itemDisc;
              final net =
                  (price - discValue).clamp(0, double.infinity).toDouble();
              sumNetAfter += net;
              var paidAmount = 0.0;
              if (status == 'Paid') {
                paidAmount = net;
              } else if (status == 'Partial') {
                paidAmount = net < remainingPaid ? net : remainingPaid;
                if (paidAmount < 0) paidAmount = 0;
                remainingPaid -= paidAmount;
              }
              final itemStatus = net > 0 && paidAmount >= net - 0.01
                  ? 'Paid'
                  : paidAmount > 0
                      ? 'Partial'
                      : 'Due';
              return <String, dynamic>{
                'serviceId': '',
                'name': s.name,
                'price': price,
                'discount': itemDisc,
                'discountType': itemDiscType,
                'description': '',
                'category': 'clinic',
                'paymentMode': paidAmount > 0 ? itemMode : '',
                'paymentStatus': itemStatus,
                'paidAmount': paidAmount,
              };
            }(),
        ];
        if (distributeDisc) {
          bookingDiscountOut = 0;
          bookingDiscountTypeOut = '₹';
          subtotalOut = (sumNetAfter * 100).round() / 100;
        }
      }

      final emp = AuthSession.currentEmployee;
      final bookingPaymentMode = _usesItemPayments
          ? (_activeBillItems
                  .where((e) => e.paymentValue > 0 && e.paymentType.isNotEmpty)
                  .map((e) => e.paymentType.toLowerCase())
                  .followedBy([''])
                  .first)
          : (_paymentMode == 'Select Mode' || _isDuePayment
              ? ''
              : _paymentModeApi);
      final doctorId = (_doctorId ?? '').trim();
      final slotId = (_slotId ?? '').trim();
      final ageText = _age.text.trim();
      final ageNum = int.tryParse(ageText);
      final regIso = _regCustomized
          ? DateTime(
              _regDate.year,
              _regDate.month,
              _regDate.day,
              _regTime.hour,
              _regTime.minute,
            ).toUtc().toIso8601String()
          : null;

      final payload = <String, dynamic>{
        'patientTitle': _title ?? '',
        'patientName': _name.text.trim(),
        'patientPhone': _phone.text.trim(),
        'patientAge': ageNum ?? ageText,
        'patientDob': _dob == null ? '' : _fmtApiDate(_dob!),
        'patientGender': _gender,
        'patientAddress': _address.text.trim(),
        'patientLandmark': _landmark.text.trim(),
        'patientCity': _city.text.trim(),
        'patientPincode': _pincode.text.trim(),
        'purpose': _reason.text.trim(),
        'paymentMode': bookingPaymentMode,
        'paymentStatus': status,
        'partialAmount': received,
        'amountPaid': amountPaid,
        'balanceAmount': balance,
        'subtotal': subtotalOut,
        'commissionAmount': 0,
        'discount': bookingDiscountOut,
        'discountType': bookingDiscountTypeOut,
        'offerDeduction': 0,
        'finalPayable': payable,
        'finalPayableAmount': payable,
        'grandTotal': payable,
        'totalAmount': payable,
        'appointmentDate': _fmtApiDate(_appointmentDate),
        if (regIso != null) ...{
          'createdAt': regIso,
          'bookedAt': regIso,
          'registrationDate': regIso,
        },
        'isOP': true,
        'status': 'confirmed',
        'serviceItems': svcPayload,
        'services': svcPayload,
        'referredByCustomer': _customer ?? '',
        'referredByDoctor': _refDoctor ?? '',
        'referralCustomerId': _referralCustomerId ?? '',
        'referralDoctorId': _resolvedReferralDoctorId(),
        'referralCommission': 0,
        'referralCommissionType': '',
        'offerApplied': null,
        'transactionId': _transactionId.text.trim(),
        'addedBy': {
          'name': (emp?.name.trim().isNotEmpty == true)
              ? emp!.name.trim()
              : 'Admin',
          'empId': emp?.employeeId.trim() ?? '',
        },
      };
      if (doctorId.isNotEmpty) payload['doctorId'] = doctorId;
      if (slotId.isNotEmpty) payload['slotId'] = slotId;

      if (isLab || isPharmacy) {
        final items = _activeBillItems
            .map(
              (e) => {
                'serviceId': '',
                'name': e.name,
                'price': e.amountValue,
                'discount': e.discountRaw,
                'discountType': e.discType.contains('%') ? '%' : '₹',
                'paidAmount': e.paymentValue,
                'dueAmount': e.dueValue < 0 ? 0 : e.dueValue,
                'description': '',
                'category': isLab ? 'lab' : 'pharmacy',
                'paymentMode': e.paymentType,
                'paymentStatus': e.isPaid
                    ? 'Paid'
                    : (e.paymentValue > 0 ? 'Partial' : 'Due'),
                'transactionId': '',
              },
            )
            .toList();
        final total =
            _activeBillItems.fold<double>(0, (s, e) => s + e.amountValue);
        final paidTotal =
            _activeBillItems.fold<double>(0, (s, e) => s + e.paymentValue);
        payload.addAll({
          'labItems': isLab ? items : [],
          'labTotal': isLab ? total : 0,
          'medicineItems': isPharmacy ? items : [],
          'medicineTotal': isPharmacy ? total : 0,
          'categoryPayment': {
            'clinic': {'paidAmount': 0},
            'lab': {'paidAmount': isLab ? paidTotal : 0},
            'pharmacy': {'paidAmount': isPharmacy ? paidTotal : 0},
          },
          'serviceItems': <Map<String, dynamic>>[],
          'services': <Map<String, dynamic>>[],
          'discount': 0,
          'discountType': '₹',
        });
      }

      await _walkinRemote.bookOp(payload: payload);
      if (!mounted) return;
      final bookedName = _name.text.trim();
      final amountText = _payable <= 0
          ? null
          : '₹${_payable == _payable.roundToDouble() ? _payable.toInt() : _payable.toStringAsFixed(2)}';
      await showOpBookingSuccessDialog(
        context: context,
        patientName: '${_title ?? ''} $bookedName'.trim(),
        doctorName: (_doctor ?? '').trim().isEmpty ? null : _doctor,
        slotLabel: (_slot ?? '').trim().isEmpty ? null : _slot,
        appointmentDate: _fmtApiDate(_appointmentDate),
        amountLabel: amountText,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _toastError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveEdit() async {
    final patient = widget.editPatient;
    final bookingId = patient?.bookingId.trim() ?? '';
    if (patient == null || bookingId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.red,
          content: Text(
            'Booking id missing',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }
    if (_name.text.trim().isEmpty || !_phoneValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.red,
          content: Text(
            'Name and valid phone are required',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final existing = Map<String, dynamic>.from(patient.bookingData);
      final existingSvcs = <Map<String, dynamic>>[];
      final rawExistingSvcs = existing['serviceItems'] ?? existing['services'];
      if (rawExistingSvcs is List) {
        for (final s in rawExistingSvcs) {
          if (s is Map) {
            existingSvcs.add(Map<String, dynamic>.from(s));
          }
        }
      }

      Map<String, dynamic>? matchExistingSvc(String name, int index) {
        if (index >= 0 && index < existingSvcs.length) {
          final byIdx = existingSvcs[index];
          final n = (byIdx['name'] ?? '').toString().trim();
          if (n.isEmpty || n.toLowerCase() == name.toLowerCase()) {
            return byIdx;
          }
        }
        for (final s in existingSvcs) {
          if ((s['name'] ?? '').toString().trim().toLowerCase() ==
              name.toLowerCase()) {
            return s;
          }
        }
        return null;
      }

      final existingPs =
          (existing['paymentStatus'] ?? '').toString().trim().toLowerCase();
      final existingPaid = double.tryParse(
            '${existing['amountPaid'] ?? existing['partialAmount'] ?? 0}',
          ) ??
          0;
      final existingFinal = double.tryParse(
            '${existing['finalPayable'] ?? existing['finalPayableAmount'] ?? existing['grandTotal'] ?? existing['totalAmount'] ?? 0}',
          ) ??
          0;
      var payable = _editPayable;
      if (payable <= 0 && existingFinal > 0) payable = existingFinal;
      if (payable <= 0) {
        final fb = _editServicesSubtotal > 0
            ? _editServicesSubtotal
            : (_doctorFee ?? 0).toDouble();
        if (fb > 0) payable = fb;
      }

      var received = _editReceived;
      if (received <= 0 && existingPaid > 0) received = existingPaid;
      if (received <= 0 && existingFinal > 0 && existingPs == 'paid') {
        received = existingFinal;
      }
      if (received <= 0 && payable > 0 && existingPs == 'paid') {
        received = payable;
      }

      // Edit locks payment UI — never demote Paid → Due on referral-only update
      final wasPaid = existingPs == 'paid' ||
          existingSvcs.any(
            (s) =>
                (s['paymentStatus'] ?? '').toString().toLowerCase() == 'paid',
          ) ||
          (existingPaid > 0 &&
              payable > 0 &&
              existingPaid >= payable - 0.5);
      final wasPartial =
          !wasPaid && (existingPs == 'partial' || existingPaid > 0);

      String payStatus;
      double amountPaid;
      double balance;
      if (wasPaid) {
        payStatus = 'Paid';
        amountPaid =
            payable > 0 ? payable : (received > 0 ? received : existingPaid);
        if (payable <= 0 && amountPaid > 0) payable = amountPaid;
        balance = 0;
        received = amountPaid;
      } else if (wasPartial) {
        amountPaid = received > 0 ? received : existingPaid;
        if (payable > 0 && amountPaid > payable) amountPaid = payable;
        balance = payable - amountPaid < 0 ? 0.0 : payable - amountPaid;
        if (payable > 0 && balance <= 0.009) {
          payStatus = 'Paid';
          amountPaid = payable;
          balance = 0;
          received = payable;
        } else {
          payStatus = 'Partial';
        }
      } else {
        payStatus = _paymentStatusOf(received, payable);
        amountPaid = _amountPaidOf(received, payable);
        balance = payable - amountPaid < 0 ? 0.0 : payable - amountPaid;
      }

      final commissionAmt = _editCommissionAmount;
      final discAmt = _editDiscountAmount;
      final discType = _discountType.startsWith('%') ? '%' : '₹';
      final itemMode = _paymentMode == 'Select Mode'
          ? ''
          : _modeDisplay(_paymentModeApi);
      final existingMode = (existing['paymentMode'] ??
              existing['paymentType'] ??
              '')
          .toString()
          .trim();
      final fallbackMode = itemMode.isNotEmpty
          ? itemMode
          : (existingMode.isNotEmpty ? _modeDisplay(existingMode) : 'Cash');

      final sourceServices = List<({String name, String price})>.from(_services);
      if (sourceServices.isEmpty &&
          _serviceType == 'Doctor Consultation' &&
          (_doctorFee ?? 0) > 0) {
        sourceServices.add((
          name: 'Doctor Consultation',
          price: '$_doctorFee',
        ));
      }
      if (sourceServices.isEmpty && existingSvcs.isNotEmpty) {
        for (final s in existingSvcs) {
          final name = (s['name'] ?? '').toString().trim();
          if (name.isEmpty) continue;
          sourceServices.add((name: name, price: '${s['price'] ?? 0}'));
        }
      }

      final servicePayload = <Map<String, dynamic>>[];
      for (var i = 0; i < sourceServices.length; i++) {
        final s = sourceServices[i];
        final prev = matchExistingSvc(s.name, i);
        final price = double.tryParse(s.price) ?? 0;
        final prevPaid = double.tryParse('${prev?['paidAmount'] ?? 0}') ?? 0;
        var prevStatus =
            (prev?['paymentStatus'] ?? '').toString().trim();
        if (prevStatus.toLowerCase() == 'pending') prevStatus = '';
        final prevMode = (prev?['paymentMode'] ?? '').toString().trim();

        double paidAmount;
        String itemStatus;
        if (payStatus == 'Paid' || wasPaid) {
          paidAmount = price;
          itemStatus = 'Paid';
        } else if (prev != null &&
            (prevPaid > 0 || prevStatus.toLowerCase() == 'paid')) {
          paidAmount = prevStatus.toLowerCase() == 'paid' && prevPaid <= 0
              ? price
              : prevPaid;
          itemStatus = prevStatus.isNotEmpty
              ? (prevStatus.toLowerCase() == 'pending' ? 'Due' : prevStatus)
              : (paidAmount >= price - 0.01 && price > 0
                  ? 'Paid'
                  : (paidAmount > 0 ? 'Partial' : 'Due'));
        } else if (payStatus == 'Partial') {
          paidAmount = 0;
          itemStatus = 'Due';
        } else {
          paidAmount = 0;
          itemStatus = 'Due';
        }
        if (itemStatus.toLowerCase() == 'paid' &&
            paidAmount <= 0 &&
            price > 0) {
          paidAmount = price;
        }
        final modeOut = paidAmount > 0
            ? (prevMode.isNotEmpty && prevMode.toLowerCase() != 'n/a'
                ? prevMode
                : fallbackMode)
            : '';
        servicePayload.add({
          'serviceId': prev?['serviceId'] ?? prev?['_id'] ?? '',
          'name': s.name,
          'price': price,
          'discount': double.tryParse('${prev?['discount'] ?? 0}') ?? 0,
          'discountType':
              (prev?['discountType'] ?? '').toString().contains('%')
                  ? '%'
                  : '₹',
          'description': (prev?['description'] ?? '').toString(),
          'category': (prev?['category'] ?? '').toString(),
          'paymentMode': modeOut,
          'paymentStatus': itemStatus,
          'paidAmount': paidAmount,
          'transactionId': (prev?['transactionId'] ?? '').toString(),
          if (prev?['addedAt'] != null) 'addedAt': prev!['addedAt'],
        });
      }

      // Partial: distribute remaining paid across items (React create-style)
      if (payStatus == 'Partial' && amountPaid > 0) {
        var remaining = amountPaid;
        for (final item in servicePayload) {
          final price = double.tryParse('${item['price'] ?? 0}') ?? 0;
          final curStatus =
              (item['paymentStatus'] ?? '').toString().toLowerCase();
          if (curStatus == 'paid') {
            item['paidAmount'] = price;
            remaining -= price;
            continue;
          }
          final paid = price < remaining ? price : remaining;
          remaining -= paid;
          item['paidAmount'] = paid < 0 ? 0 : paid;
          final p = (item['paidAmount'] as num).toDouble();
          item['paymentStatus'] = price > 0 && p >= price - 0.01
              ? 'Paid'
              : p > 0
                  ? 'Partial'
                  : 'Due';
          if (p > 0 &&
              (item['paymentMode'] == null ||
                  '${item['paymentMode']}'.isEmpty)) {
            item['paymentMode'] = fallbackMode;
          }
        }
      }

      List<Map<String, dynamic>> labPayload;
      if (_labItems.isNotEmpty) {
        labPayload = _labItems
            .map(
              (e) => <String, dynamic>{
                'name': e.name,
                'amount': e.amountValue,
                'price': e.amountValue,
                'discount': e.discountRaw,
                'discountType': e.discType,
                'paidAmount': e.paymentValue,
                'paymentMode': e.paymentType,
                'paymentStatus': e.isPaid
                    ? 'Paid'
                    : (e.paymentValue > 0 ? 'Partial' : 'Due'),
              },
            )
            .toList();
      } else if (existing['labItems'] is List) {
        labPayload = (existing['labItems'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        labPayload = const [];
      }

      List<Map<String, dynamic>> medPayload;
      if (_pharmacyItems.isNotEmpty) {
        medPayload = _pharmacyItems
            .map(
              (e) => <String, dynamic>{
                'name': e.name,
                'amount': e.amountValue,
                'price': e.amountValue,
                'discount': e.discountRaw,
                'discountType': e.discType,
                'paidAmount': e.paymentValue,
                'paymentMode': e.paymentType,
                'paymentStatus': e.isPaid
                    ? 'Paid'
                    : (e.paymentValue > 0 ? 'Partial' : 'Due'),
              },
            )
            .toList();
      } else if (existing['medicineItems'] is List) {
        medPayload = (existing['medicineItems'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        medPayload = const [];
      }

      final payMode = _paymentMode == 'Select Mode'
          ? (existing['paymentMode'] ?? existing['paymentType'] ?? fallbackMode)
          : _paymentMode;

      final oldCat = existing['categoryPayment'] is Map
          ? Map<String, dynamic>.from(existing['categoryPayment'] as Map)
          : <String, dynamic>{};
      double catPaid(String key) {
        final node = oldCat[key];
        if (node is Map) {
          return double.tryParse('${node['paidAmount'] ?? 0}') ?? 0;
        }
        return 0;
      }

      final clinicPaidSnap = payStatus == 'Paid'
          ? (_editServicesSubtotal > 0
              ? _editServicesSubtotal
              : amountPaid)
          : (payStatus == 'Partial' ? amountPaid : catPaid('clinic'));
      final labPaidSnap = labPayload.isNotEmpty
          ? labPayload.fold<double>(0, (s, e) {
              final ps = (e['paymentStatus'] ?? '').toString().toLowerCase();
              final price =
                  double.tryParse('${e['price'] ?? e['amount'] ?? 0}') ?? 0;
              final paid = double.tryParse('${e['paidAmount'] ?? 0}') ?? 0;
              if (ps == 'paid') return s + price;
              return s + paid;
            })
          : catPaid('lab');
      final pharmPaidSnap = medPayload.isNotEmpty
          ? medPayload.fold<double>(0, (s, e) {
              final ps = (e['paymentStatus'] ?? '').toString().toLowerCase();
              final price =
                  double.tryParse('${e['price'] ?? e['amount'] ?? 0}') ?? 0;
              final paid = double.tryParse('${e['paidAmount'] ?? 0}') ?? 0;
              if (ps == 'paid') return s + price;
              return s + paid;
            })
          : catPaid('pharmacy');

      final payload = <String, dynamic>{
        ...existing,
        'patientTitle': _title ?? '',
        'patientName': _name.text.trim(),
        'patientAge': _age.text.trim(),
        'patientGender': _gender,
        'patientPhone': _phone.text.trim(),
        'patientAddress': _address.text.trim(),
        'patientLandmark': _landmark.text.trim(),
        'patientCity': _city.text.trim(),
        'patientPincode': _pincode.text.trim(),
        'patientDob': _dob == null ? (existing['patientDob'] ?? '') : _fmtApiDate(_dob!),
        'purpose': _reason.text.trim(),
        'appointmentDate': _fmtApiDate(_appointmentDate),
        'doctorId': _doctorId ?? existing['doctorId'] ?? '',
        'doctorName': _doctor ?? existing['doctorName'] ?? '',
        'slotId': (_slotId ?? '').trim().isNotEmpty
            ? _slotId
            : (existing['slotId'] ?? ''),
        'paymentMode': payMode,
        'paymentType': payMode,
        'paymentStatus': payStatus,
        'amountPaid': amountPaid,
        'partialAmount': received,
        'discount': discAmt,
        'discountType': discType,
        'subtotal': _editSubtotal > 0 ? _editSubtotal : payable,
        'commissionAmount': commissionAmt,
        'finalPayable': payable,
        'finalPayableAmount': payable,
        'grandTotal': payable,
        'totalAmount': payable,
        'balanceAmount': balance,
        'transactionId': _transactionId.text.trim(),
        'replaceReferral': true,
        'referredByCustomer': _customer ?? '',
        'referredByDoctor': _refDoctor ?? '',
        'referralCustomerId': _referralCustomerId ?? '',
        'referralDoctorId': _resolvedReferralDoctorId(),
        'referralCommission': _editReferralCommission > 0
            ? _editReferralCommission
            : (existing['referralCommission'] ?? ''),
        'referralCommissionType':
            existing['referralCommissionType'] ?? '',
        'services': servicePayload,
        'serviceItems': servicePayload,
        'labItems': labPayload,
        'medicineItems': medPayload,
        'labTotal': labPayload.isNotEmpty
            ? labPayload.fold<double>(
                0,
                (s, e) =>
                    s + (double.tryParse('${e['price'] ?? e['amount'] ?? 0}') ?? 0),
              )
            : _editLabTotal,
        'medicineTotal': medPayload.isNotEmpty
            ? medPayload.fold<double>(
                0,
                (s, e) =>
                    s + (double.tryParse('${e['price'] ?? e['amount'] ?? 0}') ?? 0),
              )
            : _editMedicineTotal,
        'categoryPayment': {
          'clinic': {'paidAmount': clinicPaidSnap},
          'lab': {'paidAmount': labPaidSnap},
          'pharmacy': {'paidAmount': pharmPaidSnap},
        },
        'isOP': true,
        'status': existing['status'] ?? 'confirmed',
      };
      payload.remove('_id');
      payload.remove('id');
      payload.remove('createdAt');
      payload.remove('updatedAt');
      payload.remove('__v');

      await _walkinRemote.updateOp(bookingId: bookingId, payload: payload);
      if (!mounted) return;

      final updatedData = Map<String, dynamic>.from(existing)
        ..addAll(payload)
        ..['_id'] = bookingId;

      final updated = OpWalkinPatientUi.fromJson(updatedData, index: patient.index)
          .copyWith(
        invoiceUrl: patient.invoiceUrl,
        prescriptionUrl: patient.prescriptionUrl,
      );

      final bookedName = _name.text.trim();
      final amountText = payable <= 0
          ? null
          : '₹${payable == payable.roundToDouble() ? payable.toInt() : payable.toStringAsFixed(2)}';
      await showOpBookingSuccessDialog(
        context: context,
        title: 'Appointment Updated!',
        subtitle: 'Changes saved successfully',
        patientName: '${_title ?? ''} $bookedName'.trim(),
        doctorName: (_doctor ?? '').trim().isEmpty ? null : _doctor,
        slotLabel: (_slot ?? '').trim().isEmpty ? null : _slot,
        appointmentDate: _fmtApiDate(_appointmentDate),
        amountLabel: amountText,
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.red,
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _money(double v) => '₹${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 0)}';

  void _goStep(int i) {
    if (i < 0 || i > 1) return;
    if (i == 1) {
      if ((_title ?? '').trim().isEmpty) {
        _toastError('Please select title');
        return;
      }
      if (_name.text.trim().isEmpty || !_phoneValid) {
        _toastError('Name and valid phone are required');
        return;
      }
    }
    setState(() => _step = i);
    if (i == 1) {
      _loadReferralContacts();
      if (_serviceType == 'Clinic Service') {
        _loadCatalogServices();
      }
      if (_serviceType == 'Doctor Consultation') {
        _loadOpDoctors();
        _loadDoctorSlots(clearSelection: false);
      }
    }
  }

  Future<void> _loadOpDoctors({bool force = false}) async {
    if (_loadingOpDoctors) return;
    if (!force && _opDoctorList.isNotEmpty) return;
    setState(() => _loadingOpDoctors = true);
    try {
      final response = await _doctorsRemote.getAllDoctorsForOp(
        page: 1,
        limit: 1000,
      );
      if (!mounted) return;
      final doctors = response.doctors
          .map(OpDoctorUi.fromJson)
          .where((d) => d.name.trim().isNotEmpty)
          .toList(growable: false);
      setState(() {
        _opDoctorList = doctors;
        _loadingOpDoctors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOpDoctors = false);
    }
  }

  Future<void> _pickOpDoctor() async {
    await _loadOpDoctors();
    if (!mounted) return;
    if (_opDoctorList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.primary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'No doctor found',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }
    final options = _opDoctorList
        .map((d) => '${d.name} — ${d.feeLabel}')
        .toList(growable: false);
    String? current;
    if (_doctor != null) {
      for (final o in options) {
        if (o.startsWith('$_doctor —')) {
          current = o;
          break;
        }
      }
    }
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _NamePickerSheet(
        label: 'Select Doctor',
        options: options,
        selected: current,
      ),
    );
    if (result == null || !mounted) return;
    final idx = options.indexOf(result);
    if (idx < 0) return;
    final selected = _opDoctorList[idx];
    setState(() {
      _doctor = selected.name;
      _doctorId = selected.id;
      _doctorFee = selected.fee;
      _slot = null;
      _slotId = null;
      _availableSlots = const [];
      _slotObjects = const [];
      _discount.clear();
      _services
        ..clear()
        ..add((
          name: 'Doctor Consultation',
          price: '${selected.fee}',
        ));
      _syncEnterAmountToPayable();
    });
    await _loadDoctorSlots();
  }

  Future<void> _loadReferralContacts({bool force = false}) async {
    if (_loadingReferrals) return;
    if (!force &&
        _referralCustomers.isNotEmpty &&
        _referralDoctors.isNotEmpty) {
      return;
    }
    setState(() => _loadingReferrals = true);

    var customers = _referralCustomers;
    var doctors = _referralDoctors;

    try {
      final customerRes = await _customerRemote.getReferralContacts(
        type: 'customer',
        page: 1,
        limit: 1000,
        status: 'active',
      );
      final seen = <String>{};
      customers = customerRes.contacts
          .map((c) {
            final u = OpManagedCustomerUi.fromJson(c.json);
            final name = u.name.trim();
            final id = u.id.trim();
            if (name.isEmpty || id.isEmpty) return null;
            if (!seen.add(id)) return null;
            return (id: id, name: name);
          })
          .whereType<({String id, String name})>()
          .toList(growable: false);
    } catch (_) {}

    try {
      final doctorRes = await _customerRemote.getReferralContacts(
        type: 'doctor',
        page: 1,
        limit: 1000,
        status: 'active',
      );
      final seen = <String>{};
      doctors = doctorRes.contacts
          .map((c) {
            final d = OpManagedDoctorUi.fromJson(c.json);
            final name = d.name.trim();
            final id = d.id.trim();
            if (name.isEmpty || id.isEmpty) return null;
            if (!seen.add(id)) return null;
            final spec = d.specialization.trim();
            final label = (spec.isEmpty || spec.toUpperCase() == 'N/A')
                ? name
                : '$name ($spec)';
            return (id: id, name: label);
          })
          .whereType<({String id, String name})>()
          .toList(growable: false);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _referralCustomers = customers;
      _referralDoctors = doctors;
      _loadingReferrals = false;
      if ((_referralCustomerId == null || _referralCustomerId!.isEmpty) &&
          (_customer?.trim().isNotEmpty ?? false)) {
        _referralCustomerId = _findReferralCustomerId(_customer!);
      }
      if ((_referralDoctorId == null || _referralDoctorId!.isEmpty) &&
          (_refDoctor?.trim().isNotEmpty ?? false)) {
        _referralDoctorId = _findReferralDoctorId(_refDoctor!);
      }
    });
  }

  String _doctorDisplayName(String name, String specialization) {
    final n = name.trim();
    if (n.isEmpty) return '';
    final s = specialization.trim();
    if (s.isEmpty || s.toUpperCase() == 'N/A') return n;
    return '$n ($s)';
  }

  String? _findReferralCustomerId(String name) {
    final n = name.trim().toLowerCase();
    if (n.isEmpty) return null;
    for (final c in _referralCustomers) {
      if (c.name.trim().toLowerCase() == n) return c.id;
    }
    return null;
  }

  String? _findReferralDoctorId(String name) {
    final raw = name.trim();
    if (raw.isEmpty || raw.toLowerCase() == 'self') return null;
    final n = raw.toLowerCase();
    final base = raw.split('(').first.trim().toLowerCase();
    for (final d in _referralDoctors) {
      final full = d.name.trim().toLowerCase();
      final dBase = d.name.split('(').first.trim().toLowerCase();
      if (full == n || dBase == n || full == base || dBase == base) {
        return d.id;
      }
    }
    return null;
  }

  String _resolvedReferralDoctorId() {
    final existing = (_referralDoctorId ?? '').trim();
    if (existing.isNotEmpty) return existing;
    return _findReferralDoctorId(_refDoctor ?? '') ?? '';
  }

  Future<void> _pickReferral({
    required String label,
    required String? current,
    required ValueChanged<String> onSelect,
  }) async {
    if (label == 'Doctor') {
      await _pickReferralDoctor(current: current, onSelect: onSelect);
      return;
    }
    await _loadReferralContacts();
    if (!mounted) return;
    final list = _referralCustomers.map((e) => e.name).toList(growable: false);
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.primary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            'No customer found',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _NamePickerSheet(
        label: 'Select Customer',
        options: list,
        selected: current,
      ),
    );
    if (result != null) onSelect(result);
  }

  Future<void> _pickReferralDoctor({
    required String? current,
    required ValueChanged<String> onSelect,
  }) async {
    await Future.wait([
      _loadReferralContacts(),
      _loadOpDoctors(),
    ]);
    if (!mounted) return;
    final referral =
        _referralDoctors.map((e) => e.name).toList(growable: false);
    final all = _opDoctorList
        .map((d) => _doctorDisplayName(d.name, d.specialization))
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList(growable: false);
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _NamePickerSheet(
        label: 'Select Doctor',
        options: const ['Self'],
        selected: current,
        sections: [
          (header: 'Referral Doctors', items: referral),
          (header: 'All Doctors', items: all),
        ],
        includeSelf: true,
      ),
    );
    if (result != null) onSelect(result);
  }

  Future<void> _loadCatalogServices({bool force = false}) async {
    if (_loadingServices) return;
    if (!force && _catalogServices.isNotEmpty) return;
    setState(() {
      _loadingServices = true;
      _servicesError = null;
    });
    try {
      final response = await _servicesRemote.getAllServices();
      final list = response.services
          .map(OpServiceUi.fromJson)
          .where((e) => e.name.trim().isNotEmpty)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _catalogServices = list;
        _loadingServices = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingServices = false;
        _servicesError = 'Failed to load services';
      });
    }
  }

  Future<void> _pickCatalogService() async {
    await _loadCatalogServices();
    if (!mounted) return;
    if (_catalogServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.primary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(
            _servicesError ?? 'No services found',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<OpServiceUi>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ServicePickerSheet(
        services: _catalogServices,
        selectedName: _service.text.trim(),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _service.text = selected.name;
      _price.text = '${selected.price}';
    });
  }

  void _addClinicService() {
    final name = _service.text.trim();
    final price = _price.text.trim();
    if (name.isEmpty || price.isEmpty) return;
    setState(() {
      _services.add((name: name, price: price));
      _service.clear();
      _price.clear();
      _syncEnterAmountToPayable();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF6F8FC),
      child: Column(
        children: [
          _Header(
            title: _isEdit
                ? 'Edit Customer Details'
                : 'Register OPD Customer & Book Slot',
            subtitle: _isEdit
                ? (_lockAmounts
                    ? 'Customer info editable — amount/lab/medicine locked'
                    : 'Update customer and payment details')
                : 'Fill in patient and consultation details',
            onBack: () {
              if (_step > 0) {
                _goStep(0);
              } else {
                _pop();
              }
            },
          ),
          _StepBar(step: _step, onTap: _goStep),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey<int>(_step),
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  if (_step == 0) ..._step1() else ..._step2(),
                ],
              ),
            ),
          ),
          if (_step == 0)
            _BottomStep1(
              onCancel: _pop,
              onNext: () => _goStep(1),
            )
          else
            _BottomStep2(
              onCancel: _pop,
              onBack: () => _goStep(0),
              onConfirm: _saving ? null : _confirm,
              confirmLabel:
                  _isEdit ? 'Save Changes' : 'Confirm & Book Slot',
              confirmLoading: _saving,
            ),
        ],
      ),
    );
  }

  List<Widget> _step1() {
    return [
      if (!_isEdit) ...[
        OpRegistrationDateTimeCard(
          date: _regDate,
          time: _regTime,
          onPickDate: _pickRegistrationDate,
          onPickTime: _pickRegistrationTime,
          onResetNow: _regCustomized ? _resetRegistrationDateTimeToNow : null,
        ),
        const SizedBox(height: 12),
      ],
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: OpColors.primaryTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 17,
                    color: OpColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer Details',
                        style: portalText(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E1B4B),
                        ),
                      ),
                      Text(
                        'Basic identification & contact data',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _formLabel('Phone Number', required: true),
            _softBox(
              child: Row(
                children: [
                  _chipPrefix('+91'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _phone,
                      autofocus: false,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      style: _formText,
                      decoration: _plainHint('98765 43210'),
                      onChanged: _onPhoneChanged,
                    ),
                  ),
                  if (_searchingExisting)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (_phoneValid)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: Color(0xFF16A34A),
                    ),
                ],
              ),
            ),
            if (_showExistingBanner &&
                _existingPatient != null &&
                !_isEdit &&
                _step == 0) ...[
              const SizedBox(height: 8),
              _ExistingCustomerBanner(
                booking: _existingPatient!,
                formatDate: _fmtDisplayDate,
                onAutoFill: _autoFillExistingCustomer,
                onClose: () => setState(() => _showExistingBanner = false),
              ),
            ],
            const SizedBox(height: 10),
            _formLabel('Patient Name', required: true),
            _softBox(
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _pickOption(
                      label: 'Select Title',
                      options: _titles,
                      current: _title,
                      compact: true,
                      onSelect: (v) => setState(() {
                        _title = v;
                        final g = _genderFromTitle(v);
                        if (g != null) _gender = g;
                      }),
                    ),
                    child: _titleChip(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.characters,
                      style: _formText,
                      decoration: _plainHint('Enter patient full name'),
                      inputFormatters: const [_UpperCaseTextFormatter()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('DOB'),
                      _softBox(
                        locked: _isEdit,
                        onTap: _isEdit ? null : () => _pickDate(dob: true),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dob == null ? 'dd/mm/yyyy' : _fmtDate(_dob!),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _formText.copyWith(
                                  color: _dob == null
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF0F172A),
                                  fontWeight: _dob == null
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('Age', required: true),
                      _softBox(
                        locked: _isEdit,
                        child: TextField(
                          controller: _age,
                          enabled: !_isEdit,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(3),
                          ],
                          style: _formText,
                          decoration: _plainHint('Enter age'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _formLabel('Gender', required: true),
            IgnorePointer(ignoring: _isEdit, child: Opacity(
              opacity: _isEdit ? 0.55 : 1,
              child: _genderPills(),
            )),
            const SizedBox(height: 10),
            _formLabel('Address'),
            _softBox(
              locked: _isEdit,
              child: Row(
                children: [
                  const Icon(
                    Icons.home_outlined,
                    size: 18,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _address,
                      enabled: !_isEdit,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      style: _formText,
                      decoration: _plainHint('House no, street, area...'),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _formLabel('Landmark'),
            _softBox(
              locked: _isEdit,
              child: TextField(
                controller: _landmark,
                enabled: !_isEdit,
                textCapitalization: TextCapitalization.sentences,
                style: _formText,
                decoration: _plainHint('Near hospital, temple, school...'),
              ),
            ),
            const SizedBox(height: 10),
            _formLabel('Pincode'),
            _softBox(
              locked: _isEdit,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pincode,
                      enabled: !_isEdit,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      style: _formText,
                      decoration: _plainHint('6-digit pincode'),
                      onChanged: _onPincodeChanged,
                    ),
                  ),
                  if (_fetchingCity)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _formLabel('City'),
            _softBox(
              locked: _isEdit,
              minHeight: 56,
              alignTop: true,
              child: TextField(
                controller: _city,
                enabled: !_isEdit,
                maxLines: 2,
                style: _formText,
                decoration: _plainHint('Auto-filled from pincode'),
                onTap: () {
                  if (!_isEdit && _citySuggestions.isNotEmpty) {
                    setState(() => _showCitySuggestions = true);
                  }
                },
              ),
            ),
            if (!_isEdit &&
                _showCitySuggestions &&
                _citySuggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 180),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                      child: Text(
                        '${_citySuggestions.length} area${_citySuggestions.length > 1 ? 's' : ''} found — select to fill city',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1D4ED8),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: _citySuggestions.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final s = _citySuggestions[i];
                          final sub = [s.district, s.state]
                              .where((e) => e.isNotEmpty)
                              .join(', ');
                          return InkWell(
                            onTap: () => _selectCitySuggestion(s),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.area.isEmpty ? sub : s.area,
                                          style: portalText(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                        if (s.area.isNotEmpty &&
                                            sub.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            sub,
                                            style: portalText(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFBFDBFE),
                                      ),
                                    ),
                                    child: Text(
                                      s.pincode,
                                      style: portalText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF2563EB),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  TextStyle get _formText => portalText(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF0F172A),
      );

  InputDecoration _plainHint(String text) => InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintText: text,
        hintStyle: portalText(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF94A3B8),
        ),
      );

  Widget _formLabel(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5, left: 1),
      child: RichText(
        text: TextSpan(
          text: text,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF64748B),
          ),
          children: required
              ? [
                  TextSpan(
                    text: ' *',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE11D48),
                    ),
                  ),
                ]
              : null,
        ),
      ),
    );
  }

  Widget _titleChip() {
    final selected = (_title ?? '').trim().isNotEmpty;
    return _chipPrefix(
      selected ? _title! : 'Select Title',
      dropdown: true,
      muted: !selected,
    );
  }

  Widget _chipPrefix(
    String text, {
    bool dropdown = false,
    bool muted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE7E9F2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: muted ? const Color(0xFF94A3B8) : OpColors.primary,
            ),
          ),
          if (dropdown) ...[
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: muted ? const Color(0xFF94A3B8) : OpColors.primary,
            ),
          ],
        ],
      ),
    );
  }

  Widget _softBox({
    required Widget child,
    double minHeight = 44,
    bool alignTop = false,
    bool locked = false,
    VoidCallback? onTap,
  }) {
    final box = Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: alignTop ? 10 : 0,
      ),
      alignment: alignTop ? Alignment.topLeft : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFF1F5F9) : const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: locked ? const Color(0xFFE2E8F0) : const Color(0xFFE6E8F0),
        ),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }

  Widget _genderPills() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final gender in _genders)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = gender),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        _gender == gender ? OpColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    gender,
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _gender == gender
                          ? Colors.white
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _step2() {
    final isClinic = _serviceType == 'Clinic Service';
    final isDoctor = _serviceType == 'Doctor Consultation';
    final isLab = _serviceType == 'Lab';
    final isPharmacy = _serviceType == 'Pharmacy';

    if (_isEdit) {
      return [
        _servicesPickerCard(),
        const SizedBox(height: 12),
        if (isDoctor) ...[
          _doctorSlotCard(),
          const SizedBox(height: 12),
          _clinicServiceRow(),
          const SizedBox(height: 12),
          _referredCard(),
          const SizedBox(height: 12),
          _reasonCard(),
          const SizedBox(height: 12),
          _clinicPaymentCard(),
        ] else if (isLab) ...[
          _labItemsCard(),
          const SizedBox(height: 12),
          _referredCard(),
          const SizedBox(height: 12),
          _clinicPaymentCard(),
        ] else if (isPharmacy) ...[
          _pharmacyItemsCard(),
          const SizedBox(height: 12),
          _referredCard(),
          const SizedBox(height: 12),
          _clinicPaymentCard(),
        ] else ...[
          _clinicServiceRow(),
          const SizedBox(height: 12),
          _referredCard(),
          const SizedBox(height: 12),
          _clinicPaymentCard(),
        ],
      ];
    }

    return [
      _servicesPickerCard(),
      const SizedBox(height: 12),
      if (isClinic) ...[
        _clinicServiceRow(),
        const SizedBox(height: 12),
        _referredCard(),
        const SizedBox(height: 12),
        _clinicPaymentCard(),
      ] else if (isDoctor) ...[
        _doctorSlotCard(),
        const SizedBox(height: 12),
        _referredCard(),
        const SizedBox(height: 12),
        _reasonCard(),
        const SizedBox(height: 12),
        _clinicPaymentCard(),
      ] else if (isLab) ...[
        _labItemsCard(),
        const SizedBox(height: 12),
        _referredCard(),
        const SizedBox(height: 12),
        _simplePaymentSummary(
          subtitle: 'Calculated from the lab items above',
          totalLabel: 'LAB TOTAL',
          accent: const Color(0xFF7C3AED),
        ),
      ] else if (isPharmacy) ...[
        _pharmacyItemsCard(),
        const SizedBox(height: 12),
        _referredCard(),
        const SizedBox(height: 12),
        _simplePaymentSummary(
          subtitle: 'Calculated from the pharmacy items above',
          totalLabel: 'PHARMACY TOTAL',
          accent: const Color(0xFF059669),
        ),
      ] else ...[
        _referredCard(),
      ],
    ];
  }

  Widget _servicesPickerCard() {
    final types = _isEdit
        ? _serviceTypes.where((e) => e.$1 != 'Clinic Service').toList()
        : _serviceTypes;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.medical_services_outlined,
            iconColor: Color(0xFF7C3AED),
            title: 'Services',
          ),
          const SizedBox(height: 2),
          Text(
            'Select the type of service.',
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < types.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _ServiceChip(
                    title: switch (types[i].$1) {
                      'Clinic Service' => 'Clinic',
                      'Doctor Consultation' => 'Doctor',
                      _ => types[i].$1,
                    },
                    icon: types[i].$3,
                    selected: _serviceType == types[i].$1,
                    disabled: _isEdit &&
                        (types[i].$1 == 'Lab' || types[i].$1 == 'Pharmacy'),
                    accent: types[i].$1 == 'Pharmacy'
                        ? const Color(0xFF059669)
                        : types[i].$1 == 'Clinic Service'
                            ? OpColors.primary
                            : const Color(0xFF7C3AED),
                    onTap: () {
                      // React parity: edit me Lab/Pharmacy locked, Doctor open
                      if (_isEdit &&
                          (types[i].$1 == 'Lab' ||
                              types[i].$1 == 'Pharmacy')) {
                        return;
                      }
                      if (types[i].$1 == _serviceType) return;
                      setState(() {
                        _serviceType = types[i].$1;
                        _services.clear();
                        _editClinicItemDisc = 0;
                        _labItems.clear();
                        _pharmacyItems.clear();
                        _price.clear();
                        _service.clear();
                        _discount.clear();
                        _amountReceived.clear();
                        _transactionId.clear();
                        _paymentMode = 'Select Mode';
                        if (_serviceType != 'Doctor Consultation') {
                          _doctor = null;
                          _doctorId = null;
                          _doctorFee = null;
                          _slot = null;
                          _slotId = null;
                          _availableSlots = const [];
                          _slotObjects = const [];
                        }
                      });
                      if (types[i].$1 == 'Clinic Service') {
                        _loadCatalogServices();
                      }
                      if (types[i].$1 == 'Doctor Consultation') {
                        _loadOpDoctors();
                        if ((_doctorId ?? '').isNotEmpty) {
                          _loadDoctorSlots(clearSelection: false);
                        }
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _clinicServiceRow() {
    final lockSvc = _lockServices;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: _SectionTitle(
                  icon: Icons.playlist_add_check_rounded,
                  iconColor: Color(0xFF2563EB),
                  title: 'Service Details',
                ),
              ),
              if (_loadingServices)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: _Select(
                  value: _service.text.trim().isEmpty
                      ? 'Select'
                      : _service.text.trim(),
                  muted: _service.text.trim().isEmpty,
                  enabled: !lockSvc,
                  onTap: _pickCatalogService,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _Field(
                  filled: lockSvc
                      ? const Color(0xFFF1F5F9)
                      : const Color(0xFFF8FAFC),
                  child: Text(
                    _price.text.trim().isEmpty ? 'Price' : _price.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inputStyle.copyWith(
                      color: _price.text.trim().isEmpty || lockSvc
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Opacity(
                opacity: lockSvc ? 0.5 : 1,
                child: GestureDetector(
                  onTap: lockSvc ? null : _addClinicService,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '+ Add',
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_services.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _services.length; i++)
                  Container(
                    padding: EdgeInsets.fromLTRB(10, 6, lockSvc ? 10 : 4, 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_services[i].name} ₹${_services[i].price}',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                        if (!lockSvc) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => setState(() {
                              _services.removeAt(i);
                              _syncEnterAmountToPayable();
                            }),
                            child: const Icon(
                              Icons.remove_circle,
                              size: 18,
                              color: Color(0xFFE11D48),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Subtotal:',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const Spacer(),
                Text(
                  _money(_servicesTotal),
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _clinicPaymentCard() {
    final lockPay = _lockAmounts;
    final useEditFin = _isEdit;
    return _Card(
      accent: const Color(0xFFECFDF5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle(
                      icon: Icons.payments_rounded,
                      iconColor: Color(0xFF059669),
                      title: 'Payment Details',
                      large: true,
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 44),
                      child: Text(
                        'Enter paid amount, mode, discount & review bill',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (lockPay)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_outline,
                          size: 12, color: Color(0xFFB45309)),
                      const SizedBox(width: 4),
                      Text(
                        'Amount Locked',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Label(
                            text: 'Enter Amount',
                            color: Color(0xFFB45309),
                          ),
                          _Field(
                            filled: Colors.white,
                            borderColor: const Color(0xFFFDE68A),
                            child: TextField(
                              controller: _amountReceived,
                              enabled: !lockPay,
                              autofocus: false,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: _inputStyle,
                              decoration: _hint('₹ 0 for Due'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Label(
                            text: 'Payment Mode',
                            color: Color(0xFF2563EB),
                          ),
                          _Select(
                            value: _paymentMode,
                            muted: _paymentMode == 'Select Mode',
                            onTap: lockPay
                                ? () {}
                                : () => _pickOption(
                                      label: 'Payment Mode',
                                      options: _modes,
                                      current: _paymentMode == 'Select Mode'
                                          ? null
                                          : _paymentMode,
                                      onSelect: (v) => setState(() {
                                        _paymentMode = v;
                                        if (v != 'Online' && v != 'Card') {
                                          _transactionId.clear();
                                        }
                                        if (v == 'Due') {
                                          _amountReceived.text = '0';
                                        } else {
                                          _syncEnterAmountToPayable();
                                        }
                                      }),
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Label(
                            text: 'Discount',
                            color: Color(0xFF7C3AED),
                          ),
                          _Field(
                            filled: Colors.white,
                            borderColor: const Color(0xFFE9D5FF),
                            child: TextField(
                              controller: _discount,
                              enabled: !lockPay,
                              autofocus: false,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => _syncEnterAmountToPayable(),
                              style: _inputStyle,
                              decoration: _hint('Enter amount'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Label(
                            text: 'Discount Type',
                            color: Color(0xFF7C3AED),
                          ),
                          _Select(
                            value: _discountType,
                            onTap: lockPay
                                ? () {}
                                : () => _pickOption(
                                      label: 'Discount Type',
                                      options: _discountTypes,
                                      current: _discountType,
                                      onSelect: (v) {
                                        setState(() => _discountType = v);
                                        _syncEnterAmountToPayable();
                                      },
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: Listenable.merge([_amountReceived, _discount]),
                  builder: (context, _) {
                    final due = useEditFin ? _editDue : _due;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Label(
                          text: 'Due Amount',
                          color: Color(0xFFDC2626),
                        ),
                        _Field(
                          filled: const Color(0xFFFEF2F2),
                          borderColor: const Color(0xFFFECACA),
                          child: Text(
                            _money(due),
                            style: _inputStyle.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (_paymentMode == 'Online' || _paymentMode == 'Card') ...[
                  const SizedBox(height: 12),
                  const _Label(
                    text: 'Transaction ID',
                    color: Color(0xFF2563EB),
                  ),
                  _Field(
                    filled: Colors.white,
                    borderColor: const Color(0xFFBFDBFE),
                    child: TextField(
                      controller: _transactionId,
                      enabled: !lockPay,
                      style: _inputStyle,
                      decoration: _hint('Enter Transaction ID'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: Listenable.merge([_amountReceived, _discount]),
            builder: (context, _) {
              final subtotal = useEditFin ? _editSubtotal : _subtotal;
              final discountAmt =
                  useEditFin ? _editDiscountAmount : _discountValue;
              final payable = useEditFin ? _editPayable : _payable;
              final received = useEditFin ? _editReceived : _received;
              final due = useEditFin ? _editDue : _due;
              final hasMode = useEditFin || _hasPaymentMode;
              final payStatus = useEditFin
                  ? _paymentStatusOf(received, payable)
                  : _clinicPayStatusLabel(
                      received: received,
                      payable: payable,
                    );
              final statusPaid = hasMode && payStatus == 'Paid';
              final statusPartial = hasMode && payStatus == 'Partial';
              final discLabel = _discountType.startsWith('%')
                  ? '% Discount'
                  : '₹ Discount';
              final badgeBg = !hasMode
                  ? const Color(0xFFF1F5F9)
                  : statusPaid
                      ? OpColors.greenTint
                      : statusPartial
                          ? const Color(0xFFFFFBEB)
                          : OpColors.redTint;
              final badgeBorder = !hasMode
                  ? const Color(0xFFE2E8F0)
                  : statusPaid
                      ? OpColors.green.withValues(alpha: 0.35)
                      : statusPartial
                          ? const Color(0xFFFDE68A)
                          : OpColors.red.withValues(alpha: 0.35);
              final badgeColor = !hasMode
                  ? const Color(0xFF64748B)
                  : statusPaid
                      ? OpColors.green
                      : statusPartial
                          ? const Color(0xFFD97706)
                          : OpColors.red;
              final badgeText = !hasMode
                  ? 'Select Mode'
                  : statusPaid
                      ? '✓ Paid'
                      : payStatus;
              return Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: OpColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: OpColors.border, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: OpColors.primary.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: OpColors.heroGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(14.8),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'BILL SUMMARY',
                              style: portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: badgeBorder),
                            ),
                            child: Text(
                              badgeText,
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_services.isEmpty &&
                              !(useEditFin &&
                                  (_editLabAmount > 0 ||
                                      _editMedicineAmount > 0)) &&
                              !(_serviceType == 'Doctor Consultation' &&
                                  (_doctorFee ?? 0) > 0))
                            Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: OpColors.primaryTint,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: OpColors.border),
                              ),
                              child: Text(
                                'No services added yet',
                                style: portalText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: OpColors.muted,
                                ),
                              ),
                            )
                          else ...[
                            if (_services.isNotEmpty) ...[
                              Text(
                                'CLINIC SERVICES',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: OpColors.primary,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            for (var i = 0; i < _services.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: OpColors.primaryTint,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: OpColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: OpColors.surface,
                                        borderRadius:
                                            BorderRadius.circular(8),
                                        border: Border.all(
                                          color: OpColors.border,
                                        ),
                                      ),
                                      child: Text(
                                        '${i + 1}',
                                        style: portalText(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: OpColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _services[i].name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: portalText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: OpColors.heading,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '₹${_services[i].price}',
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: OpColors.primary,
                                      ),
                                    ),
                                    if (!lockPay) ...[
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () => setState(() {
                                          _services.removeAt(i);
                                          _syncEnterAmountToPayable();
                                        }),
                                        child: const Icon(
                                          Icons.remove_circle_outline,
                                          size: 18,
                                          color: OpColors.red,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            if (_services.isEmpty &&
                                _serviceType == 'Doctor Consultation' &&
                                (_doctorFee ?? 0) > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: OpColors.primaryTint,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: OpColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _doctor ?? 'Doctor Consultation',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: portalText(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: OpColors.heading,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '₹$_doctorFee',
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: OpColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (useEditFin && _editLabAmount > 0) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE9D5FF),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Lab Total',
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF7C3AED),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _money(_editLabAmount),
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF7C3AED),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (useEditFin && _editMedicineAmount > 0) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFA7F3D0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Pharmacy Total',
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF059669),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _money(_editMedicineAmount),
                                      style: portalText(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF059669),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                          const SizedBox(height: 14),
                          _billRow('SUBTOTAL', _money(subtotal)),
                          if (useEditFin && _editCommissionAmount > 0) ...[
                            const SizedBox(height: 8),
                            _billRow(
                              'Commission',
                              '- ${_money(_editCommissionAmount)}',
                              valueColor: OpColors.red,
                            ),
                          ],
                          const SizedBox(height: 8),
                          _billRow(
                            discLabel,
                            '- ${_money(discountAmt)}',
                            valueColor: OpColors.red,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF059669),
                                  Color(0xFF0D9488),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'PAYABLE AMOUNT',
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.3,
                                    color: Colors.white,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  payable > 0 ? _money(payable) : '—',
                                  style: portalText(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _billStatTile(
                                  label: 'PAID',
                                  value: hasMode ? _money(received) : '—',
                                  bg: OpColors.greenTint,
                                  border: OpColors.green
                                      .withValues(alpha: 0.35),
                                  color: OpColors.green,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _billStatTile(
                                  label: 'DUE',
                                  value: hasMode ? _money(due) : '—',
                                  bg: !hasMode
                                      ? const Color(0xFFF8FAFC)
                                      : (due > 0.009
                                          ? OpColors.redTint
                                          : const Color(0xFFF8FAFC)),
                                  border: !hasMode
                                      ? OpColors.border
                                      : (due > 0.009
                                          ? OpColors.red
                                              .withValues(alpha: 0.35)
                                          : OpColors.border),
                                  color: !hasMode
                                      ? OpColors.muted
                                      : (due > 0.009
                                          ? OpColors.red
                                          : OpColors.muted),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _billRow(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: OpColors.muted,
            letterSpacing: 0.2,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: valueColor ?? OpColors.heading,
          ),
        ),
      ],
    );
  }

  Widget _billStatTile({
    required String label,
    required String value,
    required Color bg,
    required Color border,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: color.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: portalText(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _doctorSlotCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.event_available_rounded,
            iconColor: Color(0xFF7C3AED),
            title: 'Doctor & Appointment Slot',
          ),
          const SizedBox(height: 2),
          Text(
            'Select the doctor, date and available slot.',
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'SELECT DOCTOR',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF64748B),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              if (_loadingOpDoctors)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _Select(
                  value: _doctor ?? 'Select Doctor',
                  muted: _doctor == null,
                  onTap: _pickOpDoctor,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 88,
                child: _Field(
                  filled: const Color(0xFFF8FAFC),
                  child: Text(
                    _doctorFee == null ? 'Price' : '₹$_doctorFee',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inputStyle.copyWith(
                      color: _doctorFee == null
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF0F766E),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Label(text: 'Appointment Date'),
                    _Select(
                      value: _fmtDate(_appointmentDate),
                      icon: Icons.calendar_today_outlined,
                      onTap: () => _pickDate(dob: false),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(child: _Label(text: 'Slot')),
                        if (_loadingSlots)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    _Select(
                      value: _slot ??
                          ((_doctorId ?? '').isEmpty
                              ? 'Select doctor & date first'
                              : (_loadingSlots
                                  ? 'Loading slots...'
                                  : (_availableSlots.isEmpty
                                      ? 'No slots available'
                                      : 'Select slot'))),
                      muted: _slot == null,
                      enabled: (_doctorId ?? '').isNotEmpty && !_loadingSlots,
                      onTap: () async {
                        if ((_doctorId ?? '').isEmpty || _loadingSlots) return;
                        if (_availableSlots.isEmpty) {
                          await _loadDoctorSlots(clearSelection: false);
                          if (!mounted || _availableSlots.isEmpty) return;
                        }
                        await _pickOption(
                          label: 'Select Slot',
                          options: _availableSlots,
                          current: _slot,
                          onSelect: (v) {
                            final idx = _availableSlots.indexOf(v);
                            setState(() {
                              _slot = v;
                              _slotId = (idx >= 0 &&
                                      idx < _slotObjects.length)
                                  ? _slotObjects[idx].id
                                  : null;
                            });
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _addLabAmount() {
    final price = _price.text.trim();
    if (price.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _labItems.add(
        _LabAmountItem(
          name: 'Lab Test ${_labItems.length + 1}',
          amount: price,
        ),
      );
      _price.clear();
    });
  }

  Widget _labItemsCard() {
    const accent = Color(0xFF7C3AED);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.science_outlined,
            iconColor: accent,
            title: 'Lab Items',
          ),
          const SizedBox(height: 12),
          Text(
            '+ ADD NEW LAB AMOUNT:',
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF64748B),
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _Field(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    style: _inputStyle,
                    decoration: _hint('Enter amount (₹)'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _addLabAmount,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+ Add',
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_labItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                'No lab amounts added yet. Enter amount above and click Add.',
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ).copyWith(fontStyle: FontStyle.italic),
              ),
            )
          else ...[
            for (var i = 0; i < _labItems.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _LabItemCard(
                key: ObjectKey(_labItems[i]),
                index: i + 1,
                item: _labItems[i],
                accent: accent,
                paymentModes: _itemPaymentTypes,
                onChanged: () => setState(() {}),
                onRemove: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _labItems.removeAt(i));
                },
              ),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE9D5FF)),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'TOTAL',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  Text(
                    _money(_subtotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  Text(
                    _money(_labDiscountTotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE11D48),
                    ),
                  ),
                  Text(
                    _money(_labPaymentTotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF059669),
                    ),
                  ),
                  Builder(
                    builder: (_) {
                      final duePaid = _labDueTotal <= 0.009 && _subtotal > 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: duePaid
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _money(_labDueTotal),
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: duePaid
                                ? const Color(0xFF059669)
                                : const Color(0xFFE11D48),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _addPharmacyAmount() {
    final price = _price.text.trim();
    if (price.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _pharmacyItems.add(
        _LabAmountItem(
          name: 'Medicine ${_pharmacyItems.length + 1}',
          amount: price,
        ),
      );
      _price.clear();
    });
  }

  Widget _pharmacyItemsCard() {
    const accent = Color(0xFF059669);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.local_pharmacy_outlined,
            iconColor: accent,
            title: 'Pharmacy Items',
          ),
          const SizedBox(height: 12),
          Text(
            '+ ADD NEW MEDICINE AMOUNT:',
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF64748B),
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _Field(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    style: _inputStyle,
                    decoration: _hint('Enter amount (₹)'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _addPharmacyAmount,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '+ Add',
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_pharmacyItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                'No medicine amounts added yet. Enter amount above and click Add.',
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ).copyWith(fontStyle: FontStyle.italic),
              ),
            )
          else ...[
            for (var i = 0; i < _pharmacyItems.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _LabItemCard(
                key: ObjectKey(_pharmacyItems[i]),
                index: i + 1,
                item: _pharmacyItems[i],
                accent: accent,
                paymentModes: _itemPaymentTypes,
                onChanged: () => setState(() {}),
                onRemove: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _pharmacyItems.removeAt(i));
                },
              ),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'TOTAL',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  Text(
                    _money(_subtotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  Text(
                    _money(_labDiscountTotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE11D48),
                    ),
                  ),
                  Text(
                    _money(_labPaymentTotal),
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF059669),
                    ),
                  ),
                  Builder(
                    builder: (_) {
                      final duePaid = _labDueTotal <= 0.009 && _subtotal > 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: duePaid
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _money(_labDueTotal),
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: duePaid
                                ? const Color(0xFF059669)
                                : const Color(0xFFE11D48),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openReferralManagement() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const OpCustomerManagementScreen(),
      ),
    );
    if (!mounted) return;
    await _loadReferralContacts(force: true);
  }

  Widget _referredCard() {
    return _Card(
      accent: const Color(0xFFF5F3FF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: _SectionTitle(
                  icon: Icons.share_rounded,
                  iconColor: Color(0xFF7C3AED),
                  title: 'Referred By',
                  large: true,
                ),
              ),
              if (_loadingReferrals)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _referralFieldBlock(
            label: 'Customer',
            value: _customer,
            placeholder: '-- Select Customer --',
            accent: const Color(0xFF2563EB),
            tint: const Color(0xFFEFF6FF),
            border: const Color(0xFFBFDBFE),
            onPick: () => _pickReferral(
              label: 'Customer',
              current: _customer,
              onSelect: (v) => setState(() {
                _customer = v;
                _referralCustomerId = _findReferralCustomerId(v);
              }),
            ),
            onAdd: _openReferralManagement,
            onClear: () => setState(() {
              _customer = null;
              _referralCustomerId = null;
            }),
          ),
          const SizedBox(height: 12),
          _referralFieldBlock(
            label: 'Doctor',
            value: _refDoctor,
            placeholder: '-- Select Doctor --',
            accent: const Color(0xFF7C3AED),
            tint: const Color(0xFFF5F3FF),
            border: const Color(0xFFE9D5FF),
            onPick: () => _pickReferral(
              label: 'Doctor',
              current: _refDoctor,
              onSelect: (v) => setState(() {
                _refDoctor = v;
                _referralDoctorId = _findReferralDoctorId(v);
              }),
            ),
            onAdd: _openReferralManagement,
            onClear: () => setState(() {
              _refDoctor = null;
              _referralDoctorId = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _referralFieldBlock({
    required String label,
    required String? value,
    required String placeholder,
    required Color accent,
    required Color tint,
    required Color border,
    required VoidCallback onPick,
    required VoidCallback onAdd,
    required VoidCallback onClear,
  }) {
    final hasValue = value != null && value.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label(text: label, color: accent),
          Row(
            children: [
              Expanded(
                child: _Select(
                  value: hasValue ? value : placeholder,
                  muted: !hasValue,
                  onTap: onPick,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '+ Add',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
              ),
              if (hasValue) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onClear,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _reasonCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.edit_note_rounded,
            iconColor: Color(0xFFD97706),
            title: 'Reason / Symptoms',
          ),
          const SizedBox(height: 2),
          Text(
            'Chief complaint or purpose of visit',
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          _Field(
            minHeight: 88,
            child: TextField(
              controller: _reason,
              maxLines: 4,
              style: _inputStyle,
              decoration: _hint('Enter reason or symptoms'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _simplePaymentSummary({
    required String subtitle,
    required String totalLabel,
    required Color accent,
  }) {
    final payable = _payable;
    final received = _received;
    final balance = _due;
    final status = !_hasBillItems
        ? '—'
        : _paymentStatusOf(received, payable);
    final fullyPaid = status == 'Paid';
    final isPartial = status == 'Partial';
    final labTotal = _usesItemPayments ? _payable : _subtotal;
    final statusColor = !_hasBillItems
        ? const Color(0xFF64748B)
        : fullyPaid
            ? const Color(0xFF059669)
            : isPartial
                ? const Color(0xFFD97706)
                : const Color(0xFFE11D48);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            icon: Icons.payments_outlined,
            iconColor: accent,
            title: 'Payment Summary',
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: totalLabel,
                  value: _money(labTotal),
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'PAYABLE',
                  value: payable > 0 ? _money(payable) : '—',
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'RECEIVED',
                  value: _money(received),
                  color: const Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: (payable <= 0 || balance <= 0.009)
                      ? 'STATUS'
                      : 'BALANCE',
                  value: !_hasBillItems || payable <= 0
                      ? '—'
                      : (balance <= 0.009
                          ? '✓ Fully Paid'
                          : _money(balance)),
                  color: !_hasBillItems || payable <= 0
                      ? const Color(0xFF64748B)
                      : (balance <= 0.009
                          ? const Color(0xFF059669)
                          : const Color(0xFFE11D48)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'STATUS',
                  value: status == '—' ? '—' : status.toUpperCase(),
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: !_hasBillItems
                  ? const Color(0xFFF8FAFC)
                  : fullyPaid
                      ? const Color(0xFFECFDF5)
                      : isPartial
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: !_hasBillItems
                    ? const Color(0xFFE2E8F0)
                    : fullyPaid
                        ? const Color(0xFFA7F3D0)
                        : isPartial
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFFECACA),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Payment Status',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
                const Spacer(),
                Text(
                  status == '—' ? '—' : status.toUpperCase(),
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _inputStyle => portalText(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF0F172A),
      );

  InputDecoration _hint(String text) => InputDecoration(
        isDense: true,
        border: InputBorder.none,
        hintText: text,
        hintStyle: portalText(fontSize: 12, color: const Color(0xFF94A3B8)),
      );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onBack,
    required this.title,
    required this.subtitle,
  });

  final VoidCallback onBack;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        border: const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          PortalBackButton(onTap: onBack),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    height: 1.15,
                  ),
                ),
                Text(
                  subtitle,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const TopNotificationButton(),
        ],
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.step, required this.onTap});

  final int step;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080F172A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _StepPill(
                stepNo: '1',
                label: 'Customer Details',
                icon: Icons.person_outline_rounded,
                active: step == 0,
                onTap: () => onTap(0),
              ),
            ),
            Expanded(
              child: _StepPill(
                stepNo: '2',
                label: 'Service Payment',
                icon: Icons.payments_outlined,
                active: step == 1,
                onTap: () => onTap(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.stepNo,
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String stepNo;
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? OpColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: OpColors.primary.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.18)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: active
                  ? Icon(icon, size: 14, color: Colors.white)
                  : Text(
                      stepNo,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomStep1 extends StatelessWidget {
  const _BottomStep1({required this.onCancel, required this.onNext});

  final VoidCallback onCancel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.zero,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OpColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'Next: Service & Payment',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomStep2 extends StatelessWidget {
  const _BottomStep2({
    required this.onCancel,
    required this.onBack,
    required this.onConfirm,
    this.confirmLabel = 'Confirm & Book Slot',
    this.confirmLoading = false,
  });

  final VoidCallback onCancel;
  final VoidCallback onBack;
  final VoidCallback? onConfirm;
  final String confirmLabel;
  final bool confirmLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.zero,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(40),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 14),
                label: Text(
                  'Back',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  minimumSize: const Size.fromHeight(40),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(40),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: confirmLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_rounded, size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              confirmLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.accent});

  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent == null
              ? const Color(0xFFE2E8F0)
              : accent!.withValues(alpha: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: (accent ?? const Color(0xFF0F172A)).withValues(
              alpha: accent == null ? 0.04 : 0.08,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.large = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 36.0 : 28.0;
    return Row(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(large ? 12 : 8),
          ),
          child: Icon(icon, size: large ? 18 : 15, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: large ? 15 : 14,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color ?? const Color(0xFF64748B),
          letterSpacing: 0.35,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.child,
    this.minHeight = 44,
    this.filled,
    this.borderColor,
  });

  final Widget child;
  final double minHeight;
  final Color? filled;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: filled ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor ?? const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }
}

class _Select extends StatelessWidget {
  const _Select({
    required this.value,
    required this.onTap,
    this.muted = false,
    this.enabled = true,
    this.icon,
  });

  final String value;
  final VoidCallback onTap;
  final bool muted;
  final bool enabled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isCal = icon == Icons.calendar_today_outlined;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: _Field(
        filled: enabled ? null : const Color(0xFFF1F5F9),
        child: Row(
          children: [
            if (icon != null && !isCal) ...[
              Icon(icon, size: 16, color: const Color(0xFF64748B)),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: muted || !enabled
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF0F172A),
                ),
              ),
            ),
            Icon(
              isCal
                  ? Icons.calendar_today_outlined
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.disabled = false,
    this.accent = const Color(0xFF7C3AED),
  });

  final String title;
  final IconData icon;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? accent : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected ? accent : const Color(0xFFE2E8F0),
                ),
              ),
              child: Icon(
                selected ? Icons.check_rounded : icon,
                size: 14,
                color: selected ? Colors.white : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: selected ? accent : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF94A3B8),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpPickerSheet extends StatelessWidget {
  const _OpPickerSheet({
    required this.label,
    required this.options,
    required this.selected,
    this.compact = false,
  });

  final String label;
  final List<String> options;
  final String? selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return _NamePickerSheet(
      label: label,
      options: options,
      selected: selected,
      compact: compact,
    );
  }
}

class _NamePickerSheet extends StatefulWidget {
  const _NamePickerSheet({
    required this.label,
    required this.options,
    required this.selected,
    this.sections,
    this.includeSelf = false,
    this.compact = false,
  });

  final String label;
  final List<String> options;
  final String? selected;
  final List<({String header, List<String> items})>? sections;
  final bool includeSelf;
  final bool compact;

  @override
  State<_NamePickerSheet> createState() => _NamePickerSheetState();
}

class _NamePickerSheetState extends State<_NamePickerSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<({bool isHeader, String text})> _rows() {
    final q = _query.text.trim().toLowerCase();
    final rows = <({bool isHeader, String text})>[];

    if (widget.sections == null) {
      final filtered = q.isEmpty
          ? widget.options
          : widget.options
              .where((e) => e.toLowerCase().contains(q))
              .toList(growable: false);
      for (final o in filtered) {
        rows.add((isHeader: false, text: o));
      }
      return rows;
    }

    if (widget.includeSelf) {
      if (q.isEmpty || 'self'.contains(q)) {
        rows.add((isHeader: false, text: 'Self'));
      }
    }

    for (final section in widget.sections!) {
      final items = q.isEmpty
          ? section.items
          : section.items
              .where((e) => e.toLowerCase().contains(q))
              .toList(growable: false);
      if (items.isEmpty && q.isNotEmpty) continue;
      rows.add((isHeader: true, text: section.header));
      for (final o in items) {
        rows.add((isHeader: false, text: o));
      }
    }
    return rows;
  }

  Widget _optionTile(({bool isHeader, String text}) row) {
    if (row.isHeader) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Text(
          row.text,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF94A3B8),
            letterSpacing: 0.3,
          ),
        ),
      );
    }
    final selected = widget.selected == row.text;
    return InkWell(
      onTap: () => Navigator.pop(context, row.text),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: widget.compact ? 11 : 14,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                row.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: const Color(0xFF334155),
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: Color(0xFF2563EB),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final maxH = MediaQuery.sizeOf(context).height * (widget.compact ? 0.45 : 0.75);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.label,
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.compact)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            style: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: 'Search',
                              hintStyle: portalText(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (widget.compact)
                ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  children: rows.map(_optionTile).toList(growable: false),
                )
              else
                Flexible(
                  child: rows.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                          child: Text(
                            'No results found',
                            style: portalText(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                          itemCount: rows.length,
                          itemBuilder: (context, i) => _optionTile(rows[i]),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServicePickerSheet extends StatefulWidget {
  const _ServicePickerSheet({
    required this.services,
    required this.selectedName,
  });

  final List<OpServiceUi> services;
  final String selectedName;

  @override
  State<_ServicePickerSheet> createState() => _ServicePickerSheetState();
}

class _ServicePickerSheetState extends State<_ServicePickerSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.services
        : widget.services
            .where((e) => e.name.toLowerCase().contains(q))
            .toList(growable: false);
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select Service',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _query,
                          onChanged: (_) => setState(() {}),
                          style: portalText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0F172A),
                          ),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: 'Search service',
                            hintStyle: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        child: Text(
                          'No service found',
                          style: portalText(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFE2E8F0),
                        ),
                        itemBuilder: (context, i) {
                          final s = filtered[i];
                          final selected =
                              widget.selectedName == s.name.trim();
                          return InkWell(
                            onTap: () => Navigator.pop(context, s),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: portalText(
                                        fontSize: 14,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.priceLabel,
                                    style: portalText(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF0F766E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabAmountItem {
  _LabAmountItem({
    required this.name,
    required this.amount,
    this.discount = '',
    this.discType = '₹',
    this.payment = '',
    this.paymentType = '',
  });

  String name;
  String amount;
  String discount;
  String discType;
  String payment;
  String paymentType;

  double get amountValue => double.tryParse(amount.trim()) ?? 0;
  double get discountRaw => double.tryParse(discount.trim()) ?? 0;
  double get discountValue {
    if (discType.contains('%')) return amountValue * (discountRaw / 100);
    return discountRaw;
  }

  double get paymentValue => double.tryParse(payment.trim()) ?? 0;

  double get netPayable {
    final v = amountValue - discountValue;
    return v < 0 ? 0 : v;
  }

  double get dueValue {
    final v = netPayable - paymentValue;
    return v < 0 ? 0 : v;
  }

  bool get isPaid => amountValue > 0 && paymentValue + 0.009 >= netPayable;
}

class _LabItemCard extends StatefulWidget {
  const _LabItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.paymentModes,
    required this.onChanged,
    required this.onRemove,
    this.accent = const Color(0xFF7C3AED),
  });

  final int index;
  final _LabAmountItem item;
  final List<String> paymentModes;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final Color accent;

  @override
  State<_LabItemCard> createState() => _LabItemCardState();
}

class _LabItemCardState extends State<_LabItemCard> {
  late final TextEditingController _amount;
  late final TextEditingController _discount;
  late final TextEditingController _payment;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.item.amount);
    final disc = widget.item.discount.trim();
    _discount = TextEditingController(
      text: (disc.isEmpty || disc == '0') ? '' : disc,
    );
    final pay = widget.item.payment.trim();
    _payment = TextEditingController(
      text: (pay.isEmpty || pay == '0') ? '' : pay,
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _discount.dispose();
    _payment.dispose();
    super.dispose();
  }

  _LabAmountItem get item => widget.item;

  void _syncPaymentToPayable() {
    final p = item.netPayable;
    if (p <= 0) {
      if (_payment.text.isNotEmpty) _payment.clear();
      item.payment = '';
      return;
    }
    final text =
        p == p.roundToDouble() ? '${p.toInt()}' : p.toStringAsFixed(2);
    if (_payment.text == text) {
      item.payment = text;
      return;
    }
    _payment.text = text;
    item.payment = text;
  }

  void _emitChange({bool syncPayment = false}) {
    item.amount = _amount.text;
    item.discount = _discount.text;
    if (syncPayment) {
      _syncPaymentToPayable();
    } else {
      item.payment = _payment.text;
    }
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final paid = item.isPaid;
    final due = item.dueValue;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${widget.index}',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: widget.accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              GestureDetector(
                onTap: widget.onRemove,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE4E6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.remove_rounded,
                    size: 16,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _labField(
                  label: 'AMOUNT',
                  child: TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _emitChange(syncPayment: true),
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: widget.accent,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _labField(
                  label: 'DISC.',
                  child: TextField(
                    controller: _discount,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _emitChange(syncPayment: true),
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: '0',
                      hintStyle: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _labField(
                  label: 'DISC TYPE',
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: item.discType,
                      isExpanded: true,
                      isDense: true,
                      items: const [
                        DropdownMenuItem(value: '₹', child: Text('₹')),
                        DropdownMenuItem(value: '%', child: Text('%')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        item.discType = v;
                        _emitChange(syncPayment: true);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _labField(
                  label: 'PAYMENT',
                  child: TextField(
                    controller: _payment,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _emitChange(),
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: '0',
                      hintStyle: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _labField(
                  label: 'PAYMENT TYPE',
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final result =
                                await showModalBottomSheet<String>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              isScrollControlled: true,
                              builder: (_) => _OpPickerSheet(
                                label: 'Payment Type',
                                options: widget.paymentModes,
                                selected: widget.paymentModes
                                        .contains(item.paymentType)
                                    ? item.paymentType
                                    : null,
                              ),
                            );
                            if (result == null) return;
                            setState(() => item.paymentType = result);
                            widget.onChanged();
                          },
                          child: Text(
                            widget.paymentModes.contains(item.paymentType)
                                ? item.paymentType
                                : 'Select',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: widget.paymentModes
                                      .contains(item.paymentType)
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ),
                      if (widget.paymentModes.contains(item.paymentType))
                        GestureDetector(
                          onTap: () {
                            setState(() => item.paymentType = '');
                            widget.onChanged();
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: paid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFFE4E6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  paid ? 'Paid' : 'Due',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: paid
                        ? const Color(0xFF059669)
                        : const Color(0xFFE11D48),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Txn —',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: paid
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: paid
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFFECACA),
                  ),
                ),
                child: Text(
                  'BALANCE ₹${due.toStringAsFixed(0)}',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: paid
                        ? const Color(0xFF059669)
                        : const Color(0xFFE11D48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _labField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF94A3B8),
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _ExistingCustomerBanner extends StatelessWidget {
  const _ExistingCustomerBanner({
    required this.booking,
    required this.formatDate,
    required this.onAutoFill,
    required this.onClose,
  });

  final Map<String, dynamic> booking;
  final String Function(String) formatDate;
  final VoidCallback onAutoFill;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final title = (booking['patientTitle'] ?? '').toString().trim();
    final name = (booking['patientName'] ?? '').toString().trim();
    final phone = (booking['patientPhone'] ?? '').toString().trim();
    final age = '${booking['patientAge'] ?? ''}'.trim();
    final gender = (booking['patientGender'] ?? '').toString().trim();
    final pid = (booking['customPID'] ?? '').toString().trim();
    final doctor = (booking['doctorName'] ?? '').toString().trim();
    final dateRaw = (booking['appointmentDate'] ?? booking['date'] ?? '')
        .toString()
        .trim();
    final start = (booking['startTime'] ?? '').toString().trim();
    final end = (booking['endTime'] ?? '').toString().trim();
    final date = dateRaw.isEmpty ? '' : formatDate(dateRaw);
    final time = [
      if (start.isNotEmpty) start,
      if (end.isNotEmpty) end,
    ].join(' – ');

    final identity = [
      [title, name].where((e) => e.isNotEmpty).join(' '),
      if (phone.isNotEmpty) phone,
      if (age.isNotEmpty || gender.isNotEmpty)
        [if (age.isNotEmpty) '${age}y', if (gender.isNotEmpty) gender]
            .join(' / '),
    ].where((e) => e.isNotEmpty).join(' • ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: Color(0xFF2563EB),
          ),
          Text(
            'Existing Customer:',
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E3A8A),
            ),
          ),
          if (pid.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Customer ID: ',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    TextSpan(
                      text: pid,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (identity.isNotEmpty)
            Text(
              identity,
              style: portalText(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E40AF),
              ),
            ),
          if (doctor.isNotEmpty)
            _BannerChip(
              icon: Icons.medical_services_outlined,
              text: doctor,
              fg: const Color(0xFF6B21A8),
              bg: const Color(0xFFFAF5FF),
              border: const Color(0xFFE9D5FF),
            ),
          if (date.isNotEmpty)
            _BannerChip(
              icon: Icons.calendar_today_rounded,
              text: date,
              fg: const Color(0xFF3730A3),
              bg: const Color(0xFFEEF2FF),
              border: const Color(0xFFC7D2FE),
            ),
          if (time.isNotEmpty)
            _BannerChip(
              icon: Icons.access_time_rounded,
              text: time,
              fg: const Color(0xFF1E40AF),
              bg: const Color(0xFFDBEAFE),
              border: const Color(0xFFBFDBFE),
            ),
          GestureDetector(
            onTap: onAutoFill,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_rounded, size: 12, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    'Auto-Fill',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerChip extends StatelessWidget {
  const _BannerChip({
    required this.icon,
    required this.text,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final IconData icon;
  final String text;
  final Color fg;
  final Color bg;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  const _UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
