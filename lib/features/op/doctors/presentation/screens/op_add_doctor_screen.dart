import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/doctors/data/datasources/op_doctors_remote_datasource.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/shared/widgets/op_top_bar.dart';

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
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _email = TextEditingController(text: e?.email ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _password = TextEditingController();
    _qualification = TextEditingController(text: e?.qualification ?? '');
    _experience =
        TextEditingController(text: e == null ? '' : '${e.experienceYrs}');
    _fee = TextEditingController(text: e == null ? '' : '${e.fee}');
    _address = TextEditingController(text: e?.address ?? '');
    _specialization = e?.specialization;
    _startTime = e?.startTime;
    _endTime = e?.endTime;
    if (e != null) _days.addAll(e.scheduleDays);
    _active = e?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _qualification.dispose();
    _experience.dispose();
    _fee.dispose();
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

    final displayName = name.toUpperCase().startsWith('DR')
        ? name.toUpperCase()
        : 'DR ${name.toUpperCase()}';
    final start = _startTime ?? '09:00 AM';
    final end = _endTime ?? '08:30 PM';
    final qualification = _qualification.text.trim().isEmpty
        ? 'MBBS'
        : _qualification.text.trim();
    final experience = int.tryParse(_experience.text.trim()) ?? 0;
    final fee = int.tryParse(_fee.text.trim()) ?? 0;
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
        if (data['joinedAt'] == null && widget.existing?.joinedAt != null)
          'joinedAt': widget.existing!.joinedAt,
      });
      Navigator.of(context).pop(
        doctor.copyWith(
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
    return ColoredBox(
      color: OpColors.background,
      child: Column(
        children: [
          OpTopBar(
            title: _isEdit ? 'Edit Doctor' : 'Add Doctor',
            showBack: true,
            onMenuTap:
                widget.onMenuTap ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              children: [
                _TopBanner(isEdit: _isEdit),
                const SizedBox(height: 10),
                _Section(
                  title: 'Basic Details',
                  children: [
                    _Label('Doctor Name *'),
                    _Box(
                      child: TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        style: _fieldStyle,
                        decoration: _deco('Dr. John Doe'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Label('Email'),
                    _Box(
                      child: TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        style: _fieldStyle,
                        decoration: _deco('doctor@email.com'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Label('Phone Number *'),
                    _Box(
                      child: Row(
                        children: [
                          Text('+91', style: _fieldStyle.copyWith(fontWeight: FontWeight.w800)),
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
                    const SizedBox(height: 10),
                    _Label('Specialization *'),
                    _Box(
                      child: _SelectRow(
                        value: _specialization ?? 'Select Specialization',
                        muted: _specialization == null,
                        onTap: _pickSpecialization,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Label(_isEdit ? 'Password' : 'Password *'),
                    _Box(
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
                                    : 'Min 6 characters',
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 17,
                              color: OpColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _Section(
                  title: 'Professional Info',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label('Qualification'),
                              _Box(
                                child: TextField(
                                  controller: _qualification,
                                  style: _fieldStyle,
                                  decoration: _deco('MBBS, MD...'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 96,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label('Exp (Yrs)'),
                              _Box(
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
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label('Fee (₹)'),
                              _Box(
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
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _Label('Status'),
                              Row(
                                children: [
                                  Expanded(
                                    child: _StatusChip(
                                      label: 'Active',
                                      selected: _active,
                                      color: OpColors.green,
                                      onTap: () => setState(() => _active = true),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _StatusChip(
                                      label: 'Inactive',
                                      selected: !_active,
                                      color: OpColors.orange,
                                      onTap: () => setState(() => _active = false),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Label('Clinic / Hospital Address'),
                    _Box(
                      minHeight: 68,
                      child: TextField(
                        controller: _address,
                        maxLines: 3,
                        style: _fieldStyle,
                        decoration: _deco('Clinic address or Hospital room #'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _Section(
                  title: 'Availability',
                  children: [
                    _Label('Available Days'),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: OpDoctorsUi.weekDays.map((d) {
                        final selected = _days.contains(d);
                        return GestureDetector(
                          onTap: () => setState(() {
                            if (selected) {
                              _days.remove(d);
                            } else {
                              _days.add(d);
                            }
                          }),
                          child: Container(
                            width: 40,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? OpColors.primary : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected ? OpColors.primary : OpColors.border,
                              ),
                            ),
                            child: Text(
                              d,
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: selected ? Colors.white : OpColors.secondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    _Label('Available Time'),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'START',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: OpColors.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Box(
                                child: _SelectRow(
                                  value: _startTime ?? 'Start Time',
                                  muted: _startTime == null,
                                  icon: Icons.access_time_rounded,
                                  onTap: () => _pickTime(isStart: true),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'END',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: OpColors.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Box(
                                child: _SelectRow(
                                  value: _endTime ?? 'End Time',
                                  muted: _endTime == null,
                                  icon: Icons.access_time_rounded,
                                  onTap: () => _pickTime(isStart: false),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: OpColors.redTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: OpColors.red.withValues(alpha: 0.2)),
                    ),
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
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(36),
                        padding: EdgeInsets.zero,
                        side: const BorderSide(color: OpColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: portalText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: OpColors.secondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OpColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            OpColors.primary.withValues(alpha: 0.7),
                        elevation: 0,
                        minimumSize: const Size.fromHeight(36),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdit ? 'Update Doctor' : 'Add Doctor',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            OpColors.primary,
            OpColors.primary.withValues(alpha: 0.82),
            const Color(0xFF0EA5E9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: OpColors.primary.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            alignment: Alignment.center,
            child: Icon(
              isEdit ? Icons.edit_outlined : Icons.person_add_alt_1_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'Update Doctor Profile' : 'New Doctor Profile',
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
                      ? 'Edit details and keep the roster in sync'
                      : 'Add doctor details to manage OPD bookings',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.88),
                    height: 1.25,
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
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: OpColors.heading,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: portalText(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: OpColors.secondary,
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child, this.minHeight = 42});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      alignment: Alignment.centerLeft,
      child: child,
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: muted ? const Color(0xFF94A3B8) : OpColors.heading,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: const Color(0xFF94A3B8)),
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
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.12) : Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: selected ? color : OpColors.border),
          ),
          child: Text(
            label,
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? color : OpColors.secondary,
            ),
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

