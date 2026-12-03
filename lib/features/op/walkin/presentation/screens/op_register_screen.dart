import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/appointments/data/datasources/op_slots_remote_datasource.dart';
import 'package:timelay_health/features/op/appointments/presentation/models/op_slots_ui.dart';
import 'package:timelay_health/features/op/customer/data/datasources/op_customer_remote_datasource.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_ui.dart';
import 'package:timelay_health/features/op/doctors/data/datasources/op_doctors_remote_datasource.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';
import 'package:timelay_health/features/op/services/data/datasources/op_services_remote_datasource.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';

class OpRegisterScreen extends StatefulWidget {
  const OpRegisterScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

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

  String _title = 'Mr.';
  String _gender = 'Male';
  String? _customer;
  String? _refDoctor;
  String? _doctor;
  String? _doctorId;
  String? _slot;
  String _paymentMode = 'Select Mode';
  String _discountType = '₹ (Rupees)';
  String _serviceType = 'Clinic Service';
  DateTime? _dob;
  DateTime _appointmentDate = DateTime.now();
  final List<({String name, String price})> _services = [];
  final List<_LabAmountItem> _labItems = [];
  final List<_LabAmountItem> _pharmacyItems = [];
  final OpServicesRemoteDataSource _servicesRemote =
      OpServicesRemoteDataSource();
  final OpCustomerRemoteDataSource _customerRemote =
      OpCustomerRemoteDataSource();
  final OpDoctorsRemoteDataSource _doctorsRemote = OpDoctorsRemoteDataSource();
  final OpSlotsRemoteDataSource _slotsRemote = OpSlotsRemoteDataSource();
  List<OpServiceUi> _catalogServices = const [];
  bool _loadingServices = false;
  String? _servicesError;
  List<String> _referralCustomers = const [];
  List<String> _referralDoctors = const [];
  List<OpDoctorUi> _opDoctorList = const [];
  List<String> _availableSlots = const [];
  bool _loadingReferrals = false;
  bool _loadingOpDoctors = false;
  bool _loadingSlots = false;
  int? _doctorFee;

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      FocusScope.of(context).unfocus();
    });
  }

  String _fmtApiDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime? _parseSlotStart(String raw) {
    final cleaned = raw.trim().toUpperCase();
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$',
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
    final sameDay = start.year == now.year &&
        start.month == now.month &&
        start.day == now.day;
    if (!sameDay) return !start.isBefore(DateTime(now.year, now.month, now.day));
    return !start.isBefore(now);
  }

  Future<void> _loadDoctorSlots() async {
    final doctorId = _doctorId;
    if (doctorId == null || doctorId.isEmpty) {
      setState(() {
        _availableSlots = const [];
        _slot = null;
      });
      return;
    }
    setState(() {
      _loadingSlots = true;
      _slot = null;
      _availableSlots = const [];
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
      final slots = response.slots
          .where((s) => s.status == OpSlotStatus.available)
          .where(_isUpcomingSlot)
          .map((s) {
            final start = s.startTime.trim();
            final end = s.endTime.trim();
            if (start.isEmpty) return '';
            final fee = s.fee > 0 ? s.fee : (_doctorFee ?? 0);
            return '$start – $end (₹$fee)';
          })
          .where((t) => t.isNotEmpty)
          .toSet()
          .toList(growable: false);
      setState(() {
        _availableSlots = slots;
        _loadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _availableSlots = const [];
        _loadingSlots = false;
      });
    }
  }

  @override
  void dispose() {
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
    if (_usesItemPayments) {
      return _activeBillItems.fold<double>(0, (sum, e) => sum + e.amountValue);
    }
    if (_serviceType == 'Doctor Consultation') {
      if (_servicesTotal > 0) return _servicesTotal;
      return (_doctorFee ?? 0).toDouble();
    }
    return _servicesTotal;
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

  double get _received {
    if (_usesItemPayments) return _labPaymentTotal;
    return double.tryParse(_amountReceived.text.trim()) ?? 0;
  }

  double get _due {
    if (_usesItemPayments) return _labDueTotal < 0 ? 0 : _labDueTotal;
    final v = _payable - _received;
    return v < 0 ? 0 : v;
  }

  bool get _fullyPaid => _payable > 0 && _due <= 0.009;

  void _syncEnterAmountToPayable() {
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
    final picked = await showDatePicker(
      context: context,
      initialDate: dob ? (_dob ?? DateTime(1995, 1, 1)) : _appointmentDate,
      firstDate: dob ? DateTime(1920) : now,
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
        _slot = null;
        _availableSlots = const [];
      }
    });
    if (!dob) _loadDoctorSlots();
  }

  Future<void> _pickOption({
    required String label,
    required List<String> options,
    required String? current,
    required ValueChanged<String> onSelect,
  }) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _OpPickerSheet(
        label: label,
        options: options,
        selected: current,
      ),
    );
    if (result != null) onSelect(result);
  }

  void _confirm() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OpColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          'Booking confirmed for ${_name.text.trim().isEmpty ? 'patient' : _name.text.trim()}',
          style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _money(double v) => '₹${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 0)}';

  void _goStep(int i) {
    if (i < 0 || i > 1) return;
    setState(() => _step = i);
    if (i == 1) {
      _loadCatalogServices();
      _loadReferralContacts();
      if (_serviceType == 'Doctor Consultation') {
        _loadOpDoctors();
      }
    }
  }

  Future<void> _loadOpDoctors({bool force = false}) async {
    if (_loadingOpDoctors) return;
    if (!force && _opDoctorList.isNotEmpty) return;
    setState(() => _loadingOpDoctors = true);
    try {
      final response = await _doctorsRemote.getAllDoctors(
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
      _availableSlots = const [];
      _discount.clear();
      _amountReceived.clear();
      _services
        ..clear()
        ..add((
          name: 'Doctor Consultation',
          price: '${selected.fee}',
        ));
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

    List<String> customers = _referralCustomers;
    List<String> doctors = _referralDoctors;

    try {
      final customerRes = await _customerRemote.getReferralContacts(
        type: 'customer',
        page: 1,
        limit: 1000,
        status: 'active',
      );
      customers = customerRes.contacts
          .map((c) => OpManagedCustomerUi.fromJson(c.json).name.trim())
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList(growable: false);
    } catch (_) {}

    try {
      final doctorRes = await _customerRemote.getReferralContacts(
        type: 'doctor',
        page: 1,
        limit: 1000,
        status: 'active',
      );
      doctors = doctorRes.contacts
          .map((c) {
            final d = OpManagedDoctorUi.fromJson(c.json);
            final name = d.name.trim();
            if (name.isEmpty) return '';
            final spec = d.specialization.trim();
            if (spec.isEmpty || spec.toUpperCase() == 'N/A') return name;
            return '$name ($spec)';
          })
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList(growable: false);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _referralCustomers = customers;
      _referralDoctors = doctors;
      _loadingReferrals = false;
    });
  }

  String _doctorDisplayName(String name, String specialization) {
    final n = name.trim();
    if (n.isEmpty) return '';
    final s = specialization.trim();
    if (s.isEmpty || s.toUpperCase() == 'N/A') return n;
    return '$n ($s)';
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
    final list = _referralCustomers;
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
    final referral = _referralDoctors;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF6F8FC),
      child: Column(
        children: [
          _Header(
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
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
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
              onConfirm: _confirm,
            ),
        ],
      ),
    );
  }

  List<Widget> _step1() {
    return [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: OpColors.primaryTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: OpColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer Details',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E1B4B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Basic identification & contact data',
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _formLabel('Phone Number', required: true),
            _softBox(
              child: Row(
                children: [
                  _chipPrefix('+91'),
                  const SizedBox(width: 10),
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
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (_phoneValid)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: Color(0xFF16A34A),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _formLabel('Patient Name', required: true),
            _softBox(
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _pickOption(
                      label: 'Title',
                      options: _titles,
                      current: _title,
                      onSelect: (v) => setState(() => _title = v),
                    ),
                    child: _chipPrefix(_title, dropdown: true),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: _formText,
                      decoration: _plainHint('Enter patient full name'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('DOB'),
                      _softBox(
                        onTap: () => _pickDate(dob: true),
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
                              size: 16,
                              color: Color(0xFF94A3B8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('Age', required: true),
                      _softBox(
                        child: TextField(
                          controller: _age,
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
            const SizedBox(height: 14),
            _formLabel('Gender', required: true),
            _genderPills(),
            const SizedBox(height: 14),
            _formLabel('Address'),
            _softBox(
              minHeight: 76,
              alignTop: true,
              child: TextField(
                controller: _address,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                style: _formText,
                decoration: _plainHint('House no, street, area...'),
              ),
            ),
            const SizedBox(height: 14),
            _formLabel('Landmark'),
            _softBox(
              child: TextField(
                controller: _landmark,
                textCapitalization: TextCapitalization.sentences,
                style: _formText,
                decoration: _plainHint('Near hospital, temple, school...'),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('Pincode'),
                      _softBox(
                        child: TextField(
                          controller: _pincode,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          style: _formText,
                          decoration: _plainHint('6-digit pincode'),
                          onChanged: (v) {
                            setState(() {
                              _city.text = v.length == 6 ? 'Auto City' : '';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _formLabel('City'),
                      _softBox(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _city.text.isEmpty ? 'Auto-filled' : _city.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _formText.copyWith(
                                  color: _city.text.isEmpty
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF0F172A),
                                  fontWeight: _city.text.isEmpty
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFE7E9F2),
                                ),
                              ),
                              child: Text(
                                'Auto',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  TextStyle get _formText => portalText(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF0F172A),
      );

  InputDecoration _plainHint(String text) => InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        hintText: text,
        hintStyle: portalText(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF94A3B8),
        ),
      );

  Widget _formLabel(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: RichText(
        text: TextSpan(
          text: text,
          style: portalText(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF334155),
          ),
          children: required
              ? [
                  TextSpan(
                    text: ' *',
                    style: portalText(
                      fontSize: 13,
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

  Widget _chipPrefix(String text, {bool dropdown = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE7E9F2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: OpColors.primary,
            ),
          ),
          if (dropdown) ...[
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: OpColors.primary,
            ),
          ],
        ],
      ),
    );
  }

  Widget _softBox({
    required Widget child,
    double minHeight = 52,
    bool alignTop = false,
    VoidCallback? onTap,
  }) {
    final box = Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: alignTop ? 12 : 0,
      ),
      alignment: alignTop ? Alignment.topLeft : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E8F0)),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }

  Widget _genderPills() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final gender in _genders)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = gender),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:
                        _gender == gender ? OpColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    gender,
                    style: portalText(
                      fontSize: 13,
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
      ],
    ];
  }

  Widget _servicesPickerCard() {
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
              for (var i = 0; i < _serviceTypes.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _ServiceChip(
                    title: switch (_serviceTypes[i].$1) {
                      'Clinic Service' => 'Clinic',
                      'Doctor Consultation' => 'Doctor',
                      _ => _serviceTypes[i].$1,
                    },
                    icon: _serviceTypes[i].$3,
                    selected: _serviceType == _serviceTypes[i].$1,
                    accent: _serviceTypes[i].$1 == 'Pharmacy'
                        ? const Color(0xFF059669)
                        : _serviceTypes[i].$1 == 'Clinic Service'
                            ? OpColors.primary
                            : const Color(0xFF7C3AED),
                    onTap: () {
                        setState(() {
                        _serviceType = _serviceTypes[i].$1;
                        _services.clear();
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
                          _availableSlots = const [];
                        }
                      });
                      if (_serviceTypes[i].$1 == 'Clinic Service') {
                        _loadCatalogServices();
                      }
                      if (_serviceTypes[i].$1 == 'Doctor Consultation') {
                        _loadOpDoctors();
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
                  onTap: _pickCatalogService,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _Field(
                  filled: const Color(0xFFF8FAFC),
                  child: Text(
                    _price.text.trim().isEmpty ? 'Price' : _price.text.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inputStyle.copyWith(
                      color: _price.text.trim().isEmpty
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _addClinicService,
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
                    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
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
                        const SizedBox(width: 4),
                          GestureDetector(
                          onTap: () =>
                              setState(() => _services.removeAt(i)),
                          child: const Icon(
                            Icons.remove_circle,
                            size: 18,
                            color: Color(0xFFE11D48),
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
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.payments_outlined,
            iconColor: Color(0xFF7C3AED),
            title: 'Payment Details',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Label(text: 'Discount'),
                    _Field(
                      child: TextField(
                        controller: _discount,
                        autofocus: false,
                        keyboardType: const TextInputType.numberWithOptions(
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
                    const _Label(text: 'Discount Type'),
                    _Select(
                      value: _discountType,
                      onTap: () => _pickOption(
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Label(text: 'Enter Amount'),
                    _Field(
                      child: TextField(
                        controller: _amountReceived,
                        autofocus: false,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: _inputStyle,
                        decoration: _hint('0'),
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
                    const _Label(text: 'Payment Mode'),
                    _Select(
                      value: _paymentMode,
                      muted: _paymentMode == 'Select Mode',
                      onTap: () => _pickOption(
                        label: 'Payment Mode',
                        options: _modes,
                        current:
                            _paymentMode == 'Select Mode' ? null : _paymentMode,
                        onSelect: (v) => setState(() {
                          _paymentMode = v;
                          if (v != 'Online') _transactionId.clear();
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_paymentMode == 'Online') ...[
            const SizedBox(height: 12),
            const _Label(text: 'Transaction ID'),
            _Field(
              child: TextField(
                controller: _transactionId,
                style: _inputStyle,
                decoration: _hint('Enter Transaction ID'),
              ),
            ),
          ],
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: Listenable.merge([_amountReceived, _discount]),
            builder: (context, _) {
              final statusPaid = _fullyPaid && _hasBillItems;
              final discLabel = _discountType.startsWith('%')
                  ? '% Discount'
                  : '₹ Discount';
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
                              color: statusPaid
                                  ? OpColors.greenTint
                                  : OpColors.redTint,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: statusPaid
                                    ? OpColors.green.withValues(alpha: 0.35)
                                    : OpColors.red.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              statusPaid ? '✓ PAID' : 'DUE',
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: statusPaid
                                    ? OpColors.green
                                    : OpColors.red,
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
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => setState(
                                        () => _services.removeAt(i),
                                      ),
                                      child: const Icon(
                                        Icons.remove_circle_outline,
                                        size: 18,
                                        color: OpColors.red,
                                      ),
                                    ),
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
                          ],
                          const SizedBox(height: 14),
                          _billRow('SUBTOTAL', _money(_subtotal)),
                          const SizedBox(height: 8),
                          _billRow(
                            discLabel,
                            '- ${_money(_discountValue)}',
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
                              color: OpColors.green,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    OpColors.green.withValues(alpha: 0.35),
                              ),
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
                                  _money(_payable),
                                  style: portalText(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _billStatTile(
                                  label: 'PAID',
                                  value: _money(_received),
                                  bg: OpColors.greenTint,
                                  border: OpColors.green
                                      .withValues(alpha: 0.35),
                                  color: OpColors.green,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _billStatTile(
                                  label: 'DUE',
                                  value: _money(_due),
                                  bg: _due > 0.009
                                      ? OpColors.redTint
                                      : OpColors.primaryTint,
                                  border: _due > 0.009
                                      ? OpColors.red
                                          .withValues(alpha: 0.35)
                                      : OpColors.border,
                                  color: _due > 0.009
                                      ? OpColors.red
                                      : OpColors.muted,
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
                          (_doctorId == null
                              ? 'Select doctor & date first'
                              : (_loadingSlots
                                  ? 'Loading slots...'
                                  : (_availableSlots.isEmpty
                                      ? 'No slots available'
                                      : 'Select slot'))),
                      muted: _slot == null,
                      enabled: _doctorId != null &&
                          !_loadingSlots &&
                          _availableSlots.isNotEmpty,
                      onTap: _doctorId == null ||
                              _loadingSlots ||
                              _availableSlots.isEmpty
                          ? () {}
                          : () => _pickOption(
                                label: 'Select Slot',
                                options: _availableSlots,
                                current: _slot,
                                onSelect: (v) => setState(() => _slot = v),
                              ),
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

  Widget _referredCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: _SectionTitle(
                  icon: Icons.share_outlined,
                  iconColor: Color(0xFF2563EB),
                  title: 'Referred By',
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
          const SizedBox(height: 2),
          Text(
            'Customer or doctor who referred this patient',
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CUSTOMER',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _referralSelect(
                      value: _customer,
                      placeholder: '-- Select Customer --',
                      onPick: () => _pickReferral(
                        label: 'Customer',
                        current: _customer,
                        onSelect: (v) => setState(() => _customer = v),
                      ),
                      onClear: () => setState(() => _customer = null),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DOCTOR',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _referralSelect(
                      value: _refDoctor,
                      placeholder: '-- Select Doctor --',
                      onPick: () => _pickReferral(
                        label: 'Doctor',
                        current: _refDoctor,
                        onSelect: (v) => setState(() => _refDoctor = v),
                      ),
                      onClear: () => setState(() => _refDoctor = null),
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

  Widget _referralSelect({
    required String? value,
    required String placeholder,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    final hasValue = value != null && value.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: _Select(
            value: hasValue ? value : placeholder,
            muted: !hasValue,
            onTap: onPick,
          ),
        ),
        if (hasValue) ...[
          const SizedBox(width: 6),
          IconButton(
            onPressed: onClear,
            tooltip: 'Remove',
            visualDensity: VisualDensity.compact,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF1F5F9),
              foregroundColor: const Color(0xFF64748B),
              minimumSize: const Size(44, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ],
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
    final paid = _hasBillItems && _due <= 0.009 && _payable > 0;
    final balance = _due;
    // Image: LAB TOTAL = amount - discount (same as payable).
    final labTotal = _usesItemPayments ? _payable : _subtotal;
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
                  value: _money(_payable),
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'RECEIVED',
                  value: _money(_received),
                  color: const Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'BALANCE',
                  value: _money(balance),
                  color: balance > 0.009
                      ? const Color(0xFFE11D48)
                      : const Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStat(
                  label: 'STATUS',
                  value: !_hasBillItems
                      ? '—'
                      : (paid ? '✓ Fully Paid' : 'Due'),
                  color: paid
                      ? const Color(0xFF059669)
                      : const Color(0xFFE11D48),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: paid ? const Color(0xFFECFDF5) : const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: paid
                    ? const Color(0xFFA7F3D0)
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
                    color: paid
                        ? const Color(0xFF047857)
                        : const Color(0xFF9F1239),
                  ),
                ),
                const Spacer(),
                Text(
                  paid ? 'PAID' : 'DUE',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: paid
                        ? const Color(0xFF059669)
                        : const Color(0xFFE11D48),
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
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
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
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: Color(0xFF334155),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Register OPD Patient & Book Slot',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    height: 1.15,
                  ),
                ),
                Text(
                  'Fill in patient and consultation details',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 17,
                  color: Color(0xFF64748B),
                ),
                Positioned(
                  top: 7,
                  right: 8,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF43F5E),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      child: Row(
        children: [
          Expanded(
            child: _StepPill(
              step: 'STEP 1',
              label: 'Customer Details',
              icon: Icons.person_outline_rounded,
              active: step == 0,
              onTap: () => onTap(0),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Color(0xFFCBD5E1),
            ),
          ),
          Expanded(
            child: _StepPill(
              step: 'STEP 2',
              label: 'Service & Pay',
              icon: Icons.description_outlined,
              active: step == 1,
              onTap: () => onTap(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.step,
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String step;
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
        decoration: BoxDecoration(
          color: active ? OpColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? OpColors.primary : const Color(0xFFE2E8F0),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A0F172A),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: active
                    ? Colors.white.withValues(alpha: 0.14)
                    : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 15,
                color: active ? Colors.white : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step,
                    style: portalText(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: active
                          ? const Color(0xFFC4B5FD)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : const Color(0xFF64748B),
                    ),
                  ),
                ],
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
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OpColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 18),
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
  });

  final VoidCallback onCancel;
  final VoidCallback onBack;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: Text(
                  'Back',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: onConfirm,
                icon: const Icon(Icons.calendar_month_rounded, size: 16),
                label: Text(
                  'Confirm & Book Slot',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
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
  });

  final IconData icon;
  final Color iconColor;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 14,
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
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF64748B),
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
    this.accent = const Color(0xFF7C3AED),
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
  });

  final String label;
  final List<String> options;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return _NamePickerSheet(
      label: label,
      options: options,
      selected: selected,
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
  });

  final String label;
  final List<String> options;
  final String? selected;
  final List<({String header, List<String> items})>? sections;
  final bool includeSelf;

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

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final maxH = MediaQuery.sizeOf(context).height * 0.75;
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
                        itemBuilder: (context, i) {
                          final row = rows[i];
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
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
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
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
