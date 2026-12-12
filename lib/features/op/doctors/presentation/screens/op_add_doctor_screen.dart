import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/doctors/data/datasources/op_doctors_remote_datasource.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

class OpAddDoctorScreen extends StatefulWidget {
  const OpAddDoctorScreen({
    super.key,
    required this.specializations,
    this.existing,
    this.onMenuTap,
  });

  final List<String> specializations;
  final OpDoctorUi? existing;
  final VoidCallback? onMenuTap;

  @override
  State<OpAddDoctorScreen> createState() => _OpAddDoctorScreenState();
}

class _OpAddDoctorScreenState extends State<OpAddDoctorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _qualification;
  late final TextEditingController _experience;
  late final TextEditingController _fee;
  final TextEditingController _validity = TextEditingController();
  late final TextEditingController _address;

  final OpDoctorsRemoteDataSource _remote = OpDoctorsRemoteDataSource();
  String? _specialization;
  String? _startTime;
  String? _endTime;
  final List<String> _days = [];
  bool _active = true;
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  static const _dayFull = {
    'Mon': 'Monday',
    'Tue': 'Tuesday',
    'Wed': 'Wednesday',
    'Thu': 'Thursday',
    'Fri': 'Friday',
    'Sat': 'Saturday',
    'Sun': 'Sunday',
  };

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );
    final e = widget.existing;
    _name = TextEditingController(text: (e?.name ?? '').toUpperCase());
    _email = TextEditingController(text: e?.email ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _password = TextEditingController();
    _qualification = TextEditingController(text: e?.qualification ?? '');
    _experience =
        TextEditingController(text: e == null ? '' : '${e.experienceYrs}');
    _fee = TextEditingController(text: e == null ? '' : '${e.fee}');
    _validity.text = e?.validity ?? '';
    _address = TextEditingController(text: e?.address ?? '');
    _specialization = e?.specialization;
    _startTime = e?.startTime;
    _endTime = e?.endTime;
    if (e != null) _days.addAll(e.scheduleDays);
    _active = e?.active ?? true;
  }

  @override
  void dispose() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _qualification.dispose();
    _fee.dispose();
    _experience.dispose();
    _validity.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickSpecialization() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SpecializationSheet(
        options: widget.specializations.isEmpty
            ? OpDoctorsUi.defaultSpecializations
            : widget.specializations,
        selected: _specialization,
      ),
    );
    if (result != null) setState(() => _specialization = result);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _TimeSlotSheet(
        title: isStart ? 'Start Time' : 'End Time',
        selected: isStart ? _startTime : _endTime,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _error = null);
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final password = _password.text.trim();
    final email = _email.text.trim();

    if (name.isEmpty) {
      setState(() => _error = 'Doctor name is required');
      return;
    }
    if (email.isEmpty) {
      setState(() => _error = 'Email is required');
      return;
    }
    if (phone.isEmpty) {
      setState(() => _error = 'Phone number is required');
      return;
    }
    if (_specialization == null || _specialization!.isEmpty) {
      setState(() => _error = 'Specialization is required');
      return;
    }
    if (!_isEdit && password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters long');
      return;
    }
    if (_isEdit && password.isNotEmpty && password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters long');
      return;
    }

    final upperName = name.toUpperCase();
    final displayName =
        upperName.startsWith('DR') ? upperName : 'DR $upperName';
    final start = _startTime ?? '09:00 AM';
    final end = _endTime ?? '08:30 PM';
    final qualification = _qualification.text.trim().isEmpty
        ? 'MBBS'
        : _qualification.text.trim();
    final experience = int.tryParse(_experience.text.trim()) ?? 0;
    final fee = int.tryParse(_fee.text.trim()) ?? 0;
    final validity = _validity.text.trim();
    final address = _address.text.trim();

    final availableDays =
        _days.map((d) => _dayFull[d] ?? d).toList(growable: false);
    final availableTime = '$start - $end';
    final payload = <String, dynamic>{
      'name': displayName,
      'email': email,
      'phone': phone,
      'specialization': _specialization!,
      'qualification': qualification,
      'experience': experience,
      'address': address,
      'consultationFee': fee,
      'validity': validity,
      'availableDays': availableDays,
      'availableTime': availableTime,
      'status': _active ? 'active' : 'inactive',
      if (!_isEdit) 'password': password,
    };

    setState(() => _submitting = true);
    try {
      final data = _isEdit
          ? await _remote.updateDoctor(widget.existing!.id, payload)
          : await _remote.addDoctor(payload);
      if (!mounted) return;
      final doctor = OpDoctorUi.fromJson({
        ...data,
        if (data['_id'] == null && data['id'] == null)
          '_id': widget.existing?.id,
        if (data['password'] == null)
          'password': password.isEmpty
              ? (widget.existing?.password ?? '')
              : password,
        if (data['availableDays'] == null) 'availableDays': availableDays,
        if (data['availableTime'] == null) 'availableTime': availableTime,
        if (data['address'] == null) 'address': address,
        if (data['validity'] == null) 'validity': validity,
        if (data['joinedAt'] == null && widget.existing?.joinedAt != null)
          'joinedAt': widget.existing!.joinedAt,
      });
      Navigator.of(context).pop(
        doctor.copyWith(
          validity: validity.isEmpty ? doctor.validity : validity,
          joinedAt: (widget.existing?.joinedAt.isNotEmpty ?? false)
              ? widget.existing!.joinedAt
              : doctor.joinedAt,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  TextStyle get _fieldStyle => portalText(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: OpColors.heading,
      );

  InputDecoration _deco(String hint) => InputDecoration(
        isDense: true,
        border: InputBorder.none,
        hintText: hint,
        hintStyle: portalText(fontSize: 12.5, color: const Color(0xFF94A3B8)),
      );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: ColoredBox(
      color: const Color(0xFFF4F6FB),
      child: Column(
        children: [
          _AddDoctorTopBar(
            title: _isEdit ? 'Edit Doctor' : 'Add Doctor',
            subtitle: _isEdit
                ? 'Update doctor profile'
                : 'Create doctor profile',
            onBack: widget.onMenuTap ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              children: [
                _TopBanner(isEdit: _isEdit),
                const SizedBox(height: 10),
                _Section(
                  title: 'Basic Information',
                  icon: Icons.badge_outlined,
                  accent: OpColors.blue,
                  children: [
                    _Label('Doctor Name', isRequired: true),
                    _IconField(
                      icon: Icons.person_outline_rounded,
                      child: TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: const [_UpperCaseTextFormatter()],
                        style: _fieldStyle,
                        decoration: _deco('DR. JOHN DOE'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _Label('Email Address'),
                    _IconField(
                      icon: Icons.mail_outline_rounded,
                      child: TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        style: _fieldStyle,
                        decoration: _deco('doctor@example.com'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _Label('Phone Number', isRequired: true),
                    _IconField(
                      icon: Icons.phone_outlined,
                      child: Row(
                        children: [
                          Text(
                            '+91',
                            style: _fieldStyle.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: OpColors.border,
                          ),
                          Expanded(
                            child: TextField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              style: _fieldStyle,
                              decoration: _deco('9876543210'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _Label('Specialization', isRequired: true),
                    _IconField(
                      icon: Icons.workspace_premium_outlined,
                      child: _SelectRow(
                        value: _specialization ?? 'Select Specialization',
                        muted: _specialization == null,
                        onTap: _pickSpecialization,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Section(
                  title: 'Professional Details',
                  icon: Icons.school_outlined,
                  accent: OpColors.purple,
                  children: [
                    _Label('Qualification'),
                    _IconField(
                      icon: Icons.school_outlined,
                      child: TextField(
                        controller: _qualification,
                        style: _fieldStyle,
                        decoration: _deco('MBBS, MD (Cardiology)'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label('Experience (Years)'),
                              _IconField(
                                icon: Icons.work_outline_rounded,
                                child: TextField(
                                  controller: _experience,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(2),
                                  ],
                                  style: _fieldStyle,
                                  decoration: _deco('5'),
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
                              _Label('Consult Fee (₹)'),
                              _IconField(
                                icon: Icons.currency_rupee_rounded,
                                child: TextField(
                                  controller: _fee,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  style: _fieldStyle,
                                  decoration: _deco('500'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _Label('Validity'),
                    _IconField(
                      icon: Icons.event_available_rounded,
                      child: TextField(
                        controller: _validity,
                        style: _fieldStyle,
                        decoration: _deco('e.g. 3 days'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Section(
                  title: 'Account Security',
                  icon: Icons.lock_outline_rounded,
                  accent: OpColors.orange,
                  children: [
                    _Label('Password', isRequired: !_isEdit),
                    _IconField(
                      icon: Icons.lock_outline_rounded,
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _password,
                              obscureText: _obscure,
                              style: _fieldStyle,
                              decoration: _deco(
                                _isEdit
                                    ? 'Leave blank to keep current'
                                    : 'Set a strong password (min 6 chars)',
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                              color: OpColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Section(
                  title: 'Availability & Status',
                  icon: Icons.calendar_month_rounded,
                  accent: OpColors.green,
                  children: [
                    _Label('Account Status'),
                    Row(
                      children: [
                        Expanded(
                          child: _StatusChip(
                            label: 'Active',
                            icon: Icons.check_circle_rounded,
                            selected: _active,
                            color: OpColors.green,
                            onTap: () => setState(() => _active = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatusChip(
                            label: 'Inactive',
                            icon: Icons.cancel_rounded,
                            selected: !_active,
                            color: OpColors.orange,
                            onTap: () => setState(() => _active = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Label('Available Days'),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        for (final d in OpDoctorsUi.weekDays) ...[
                          if (d != OpDoctorsUi.weekDays.first)
                            const SizedBox(width: 4),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() {
                                if (_days.contains(d)) {
                                  _days.remove(d);
                                } else {
                                  _days.add(d);
                                }
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _days.contains(d)
                                      ? OpColors.primary
                                      : OpColors.primary.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: OpColors.primary.withValues(
                                      alpha: _days.contains(d) ? 0.9 : 0.14,
                                    ),
                                  ),
                                  boxShadow: _days.contains(d)
                                      ? [
                                          BoxShadow(
                                            color: OpColors.primary
                                                .withValues(alpha: 0.22),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  d,
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: _days.contains(d)
                                        ? Colors.white
                                        : OpColors.primary.withValues(alpha: 0.55),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Label('Available Time Schedule'),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'START TIME',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: OpColors.muted,
                                ),
                              ),
                              const SizedBox(height: 5),
                              _IconField(
                                icon: Icons.access_time_rounded,
                                child: _SelectRow(
                                  value: _startTime ?? 'Start Time',
                                  muted: _startTime == null,
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  onTap: () => _pickTime(isStart: true),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                          child: Text(
                            'TO',
                            style: portalText(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: OpColors.muted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'END TIME',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: OpColors.muted,
                                ),
                              ),
                              const SizedBox(height: 5),
                              _IconField(
                                icon: Icons.access_time_rounded,
                                child: _SelectRow(
                                  value: _endTime ?? 'End Time',
                                  muted: _endTime == null,
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  onTap: () => _pickTime(isStart: false),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Label('Clinic / Hospital Address'),
                    _IconField(
                      icon: Icons.location_on_outlined,
                      minHeight: 64,
                      alignTop: true,
                      child: TextField(
                        controller: _address,
                        maxLines: 3,
                        style: _fieldStyle,
                        decoration: _deco(
                          'Enter clinic address or hospital room details...',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: OpColors.redTint,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: OpColors.red.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: OpColors.red,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: OpColors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              color: Colors.white,
              child: Material(
                color: OpColors.primary,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: _submitting ? null : _submit,
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 42,
                    child: Center(
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isEdit ? Icons.save_rounded : Icons.add_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isEdit ? 'Update Doctor' : 'Add Doctor',
                                  style: portalText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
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

class _AddDoctorTopBar extends StatelessWidget {
  const _AddDoctorTopBar({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 6, 16, 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: SvgPicture.asset(
                'assets/icons/payslips/ic_back.svg',
                width: 16,
                height: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: portalText(
                    fontSize: 15,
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

class _TopBanner extends StatelessWidget {
  const _TopBanner({required this.isEdit});

  final bool isEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: OpColors.heroGradient,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              isEdit ? Icons.edit_rounded : Icons.medical_services_rounded,
              size: 18,
              color: OpColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Update Doctor Profile' : 'Add New Doctor',
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEdit
                      ? 'Keep the roster details up to date'
                      : 'Fill doctor profile information',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.2,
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

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 13, color: accent),
              ),
              const SizedBox(width: 7),
              Text(
                title.toUpperCase(),
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: OpColors.heading,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.isRequired = false});
  final String text;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          text: text,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: OpColors.secondary,
          ),
          children: isRequired
              ? [
                  TextSpan(
                    text: ' *',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: OpColors.red,
                    ),
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

class _IconField extends StatelessWidget {
  const _IconField({
    required this.icon,
    required this.child,
    this.minHeight = 40,
    this.alignTop = false,
  });

  final IconData icon;
  final Widget child;
  final double minHeight;
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.fromLTRB(8, alignTop ? 8 : 4, 8, alignTop ? 8 : 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: Row(
        crossAxisAlignment:
            alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: alignTop ? 2 : 0),
            child: Icon(icon, size: 16, color: const Color(0xFF94A3B8)),
          ),
          const SizedBox(width: 6),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _SelectRow extends StatelessWidget {
  const _SelectRow({
    required this.value,
    required this.onTap,
    this.muted = false,
    this.icon = Icons.keyboard_arrow_down_rounded,
  });

  final String value;
  final VoidCallback onTap;
  final bool muted;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: muted ? const Color(0xFF94A3B8) : OpColors.heading,
                  ),
                ),
              ),
              Icon(icon, size: 16, color: const Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.12) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? color : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? color : OpColors.muted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? color : OpColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecializationSheet extends StatefulWidget {
  const _SpecializationSheet({
    required this.options,
    required this.selected,
  });

  final List<String> options;
  final String? selected;

  @override
  State<_SpecializationSheet> createState() => _SpecializationSheetState();
}

class _SpecializationSheetState extends State<_SpecializationSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final list = widget.options
        .where((e) => q.isEmpty || e.toLowerCase().contains(q))
        .toList(growable: false);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.7;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: Column(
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
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select Specialization',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: OpColors.heading,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 22),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Material(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _search,
                            onChanged: (v) => setState(() => _query = v.trim()),
                            style: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: OpColors.heading,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: 'Search...',
                              hintStyle: portalText(
                                fontSize: 13.5,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          IconButton(
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF94A3B8),
                            ),
                          )
                        else
                          const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text(
                          'No specialization found',
                          style: portalText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: OpColors.muted,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final opt = list[i];
                          final selected = opt == widget.selected;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: selected
                                  ? OpColors.primary.withValues(alpha: 0.1)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                onTap: () => Navigator.pop(context, opt),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? OpColors.primary
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          opt,
                                          style: portalText(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? OpColors.primary
                                                : OpColors.heading,
                                          ),
                                        ),
                                      ),
                                      if (selected)
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: OpColors.primary,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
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

class _TimeSlotSheet extends StatelessWidget {
  const _TimeSlotSheet({
    required this.title,
    required this.selected,
  });

  final String title;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final slots = OpDoctorsUi.timeSlots;
    final height = MediaQuery.sizeOf(context).height * 0.55;

    return SizedBox(
      height: height,
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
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
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.access_time_rounded, size: 20, color: OpColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: portalText(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: OpColors.heading,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 22),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + bottom),
                itemCount: slots.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.4,
                ),
                itemBuilder: (context, i) {
                  final slot = slots[i];
                  final isSelected = slot == selected;
                  return Material(
                    color: isSelected ? OpColors.primary : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => Navigator.pop(context, slot),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? OpColors.primary
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          slot,
                          style: portalText(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.white : OpColors.heading,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

