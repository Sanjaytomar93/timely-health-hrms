import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timelay_health/core/location/location_helper.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/visits/domain/failures/visit_failure.dart';
import 'package:timelay_health/features/visits/presentation/bloc/visits_cubit.dart';
import 'package:timelay_health/features/visits/presentation/models/visit_ui_model.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool?> showAddVisitSheet(BuildContext context, {VisitUiModel? visit}) {
  final cubit = context.read<VisitsCubit>();
  return showDialog<bool>(
    context: context,
    barrierColor: const Color(0x70000000),
    builder: (context) => BlocProvider.value(
      value: cubit,
      child: AddVisitSheet(visit: visit),
    ),
  );
}

class AddVisitSheet extends StatefulWidget {
  const AddVisitSheet({super.key, this.visit});

  final VisitUiModel? visit;

  @override
  State<AddVisitSheet> createState() => _AddVisitSheetState();
}

class _AddVisitSheetState extends State<AddVisitSheet> {
  late final TextEditingController _center;
  late final TextEditingController _client;
  late final TextEditingController _contact;
  late final TextEditingController _address;
  late final TextEditingController _mapsLink;
  late final TextEditingController _remarks;
  late String _status;
  late String _visited;
  DateTime? _followedDate;
  bool _submitting = false;
  bool _locating = true;
  Position? _position;
  String? _locationError;

  static const _statuses = ['Pending', 'Lead', 'Rejected'];
  static const _visitedOptions = [
    '1 - First Visit',
    '2 - Second Visit',
    '3 - Third Visit',
    '4 - Fourth Visit',
    '5+ - Multiple Visits',
  ];

  bool get _isEdit => widget.visit != null;

  @override
  void initState() {
    super.initState();
    final visit = widget.visit;
    _center = TextEditingController(
      text: visit == null || visit.center == '—' ? '' : visit.center,
    );
    _client = TextEditingController(
      text: visit == null || visit.contact == '—' ? '' : visit.contact,
    );
    _contact = TextEditingController(
      text: visit == null || visit.phone == '—' ? '' : visit.phone,
    );
    _address = TextEditingController(
      text: visit == null || visit.address == '—' ? '' : visit.address,
    );
    _mapsLink = TextEditingController(text: visit?.addressLink ?? '');
    _remarks = TextEditingController(text: visit?.remarksValue ?? '');
    _status = visit?.status ?? 'Pending';
    if (!_statuses.contains(_status)) {
      _status = 'Pending';
    }
    _visited = _normalizeVisited(visit?.visited);
    _followedDate = visit?.followedDate;
    WidgetsBinding.instance.addPostFrameCallback((_) => _captureLocation());
  }

  String _normalizeVisited(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return _visitedOptions.first;
    switch (raw) {
      case '5':
      case '5+':
      case '5 - Follow-up Visit':
      case 'Multiple Visits':
        return '5+ - Multiple Visits';
      default:
        return raw;
    }
  }

  Future<void> _pickVisited() async {
    if (_submitting) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _VisitedOptionsSheet(
          value: _visited,
          options: _visitedOptions.contains(_visited)
              ? _visitedOptions
              : [_visited, ..._visitedOptions],
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _visited = selected);
  }

  Future<void> _pickFollowedDate() async {
    if (_submitting) return;
    final now = DateTime.now();
    final initial = _followedDate ?? now;
    final firstDate = DateTime(now.year - 2);
    final lastDate = DateTime(now.year + 3);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate)
          ? firstDate
          : (initial.isAfter(lastDate) ? lastDate : initial),
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(
              context,
            ).colorScheme.copyWith(primary: PortalColors.brand),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _followedDate = picked);
  }

  Future<void> _captureLocation() async {
    if (!mounted) return;
    if (!_locating) {
      setState(() {
        _locating = true;
        _locationError = null;
      });
    } else if (_locationError != null) {
      setState(() => _locationError = null);
    }
    try {
      final position = await LocationHelper.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _position = position;
        _locating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = e is LocationFailure
            ? e.message
            : 'Could not get current location. Tap Refresh to try again.';
      });
    }
  }

  Future<void> _openMap() async {
    final position = _position;
    if (position == null) return;
    try {
      final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}',
      );
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open map.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open map.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _center.dispose();
    _client.dispose();
    _contact.dispose();
    _address.dispose();
    _mapsLink.dispose();
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final cubit = context.read<VisitsCubit>();
      if (_isEdit) {
        await cubit.updateVisit(
          id: widget.visit!.id,
          centerName: _center.text,
          clientName: _client.text,
          contact: _contact.text,
          address: _address.text,
          addressLink: _mapsLink.text,
          status: _status,
          remarks: _remarks.text,
          visited: _visited,
          followedDate: _followedDate,
          latitude: _position?.latitude,
          longitude: _position?.longitude,
          accuracy: _position?.accuracy,
        );
      } else {
        await cubit.addVisit(
          centerName: _center.text,
          clientName: _client.text,
          contact: _contact.text,
          address: _address.text,
          addressLink: _mapsLink.text,
          status: _status,
          remarks: _remarks.text,
          visited: _visited,
          followedDate: _followedDate,
          latitude: _position?.latitude,
          longitude: _position?.longitude,
          accuracy: _position?.accuracy,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Visit updated successfully'
                : 'Visit recorded successfully',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is VisitFailure
                ? e.message
                : (_isEdit
                      ? 'Failed to update visit.'
                      : 'Failed to add visit.'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = (size.width - 32).clamp(300.0, 420.0);
    final maxHeight = size.height * 0.90;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      child: Container(
        width: dialogWidth,
        constraints: BoxConstraints(maxHeight: maxHeight),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: PortalColors.brand.withValues(alpha: 0.18),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: PortalColors.brandGradient,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _isEdit
                          ? Icons.edit_location_alt_rounded
                          : Icons.add_location_alt_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isEdit ? 'Edit Visit' : 'Add New Visit',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isEdit
                              ? 'Update center, contact, and visit details'
                              : 'Log a field visit with live location',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CurrentLocationBar(
                      locating: _locating,
                      position: _position,
                      error: _locationError,
                      enabled: !_submitting,
                      onRefresh: _captureLocation,
                      onViewMap: _openMap,
                    ),
                    const SizedBox(height: 16),
                    const _Label('Center Name *'),
                    const SizedBox(height: 6),
                    _Field(
                      controller: _center,
                      hint: 'e.g. City Diagnostic Center',
                      icon: Icons.local_hospital_outlined,
                      enabled: !_submitting,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Client Name *'),
                              const SizedBox(height: 6),
                              _Field(
                                controller: _client,
                                hint: 'Client / Doctor',
                                icon: Icons.person_outline_rounded,
                                enabled: !_submitting,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Contact *'),
                              const SizedBox(height: 6),
                              _Field(
                                controller: _contact,
                                hint: 'Phone number',
                                icon: Icons.phone_outlined,
                                enabled: !_submitting,
                                keyboardType: TextInputType.phone,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _Label('Address *'),
                    const SizedBox(height: 6),
                    _Field(
                      controller: _address,
                      hint: 'Full address',
                      grow: true,
                      icon: Icons.place_outlined,
                      enabled: !_submitting,
                    ),
                    const SizedBox(height: 12),
                    const _Label('Google Maps Link'),
                    const SizedBox(height: 6),
                    _Field(
                      controller: _mapsLink,
                      hint: 'https://maps.google.com/...',
                      icon: Icons.link_rounded,
                      enabled: !_submitting,
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Visited *'),
                              const SizedBox(height: 6),
                              _VisitedDropdown(
                                value: _visited,
                                enabled: !_submitting,
                                onTap: _pickVisited,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Followed Date'),
                              const SizedBox(height: 6),
                              _DateField(
                                value: _followedDate,
                                enabled: !_submitting,
                                onTap: _pickFollowedDate,
                                onClear: _followedDate == null || _submitting
                                    ? null
                                    : () => setState(() => _followedDate = null),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Status'),
                              const SizedBox(height: 6),
                              _StatusDropdown(
                                value: _status,
                                options: _statuses,
                                enabled: !_submitting,
                                onChanged: (v) => setState(() => _status = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _Label('Remarks'),
                              const SizedBox(height: 6),
                              _Field(
                                controller: _remarks,
                                hint: 'Optional notes',
                                icon: Icons.notes_rounded,
                                enabled: !_submitting,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: GestureDetector(
                onTap: _submitting ? null : _submit,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: PortalColors.brandGradient,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: PortalColors.brand.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isEdit ? Icons.check_rounded : Icons.add_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isEdit ? 'Update Visit' : 'Add Visit',
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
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

class _CurrentLocationBar extends StatelessWidget {
  const _CurrentLocationBar({
    required this.locating,
    required this.position,
    required this.error,
    required this.enabled,
    required this.onRefresh,
    required this.onViewMap,
  });

  final bool locating;
  final Position? position;
  final String? error;
  final bool enabled;
  final VoidCallback onRefresh;
  final VoidCallback onViewMap;

  @override
  Widget build(BuildContext context) {
    final captured = position != null;
    final failed = error != null && !captured;
    final bg = failed ? PortalColors.redTint : PortalColors.greenTint;
    final accent = failed ? PortalColors.red : PortalColors.green;
    final title = locating && !captured
        ? 'Capturing current location...'
        : captured
        ? 'Current location captured'
        : 'Location not captured';
    final subtitle = captured
        ? '${position!.latitude.toStringAsFixed(5)}, ${position!.longitude.toStringAsFixed(5)}'
        : (error ?? 'Allow location access, then tap Refresh.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(
            captured ? Icons.location_on : Icons.location_on_outlined,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: failed ? PortalColors.red : PortalColors.heading,
                    height: 15 / 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: PortalColors.muted,
                    height: 14 / 11,
                  ),
                ),
              ],
            ),
          ),
          if (captured) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: enabled ? onViewMap : null,
              child: Text(
                'View Map',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.brand,
                  height: 14 / 11,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ],
          const SizedBox(width: 8),
          GestureDetector(
            onTap: enabled && !locating ? onRefresh : null,
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PortalColors.border),
              ),
              child: locating
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: PortalColors.brand,
                      ),
                    )
                  : Text(
                      'Refresh',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.brand,
                        height: 14 / 11,
                      ),
                    ),
            ),
          ),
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
    return Text(
      text,
      style: portalText(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: PortalColors.heading,
        letterSpacing: 0.1,
        height: 14 / 11.5,
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.grow = false,
    this.enabled = true,
    this.keyboardType,
    this.icon,
  });

  final TextEditingController controller;
  final String hint;
  final bool grow;
  final bool enabled;
  final TextInputType? keyboardType;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (grow) {
      return _GrowField(
        controller: controller,
        hint: hint,
        icon: icon,
        enabled: enabled,
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        minLines: 1,
        maxLines: 1,
        textAlignVertical: TextAlignVertical.center,
        style: portalText(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: PortalColors.heading,
          height: 1.25,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: portalText(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: PortalColors.muted,
            height: 1.25,
          ),
          filled: true,
          fillColor: PortalColors.background,
          prefixIcon: icon == null
              ? null
              : Icon(icon, size: 16, color: PortalColors.brandLight),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 38,
            minHeight: 20,
          ),
          isDense: true,
          contentPadding: EdgeInsets.fromLTRB(
            icon == null ? 14 : 0,
            12,
            12,
            12,
          ),
          border: _border(),
          enabledBorder: _border(),
          focusedBorder: _border(PortalColors.purple),
          disabledBorder: _border(),
        ),
      ),
    );
  }

  OutlineInputBorder _border([Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color ?? PortalColors.border),
    );
  }
}

class _GrowField extends StatefulWidget {
  const _GrowField({
    required this.controller,
    required this.hint,
    this.icon,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool enabled;

  @override
  State<_GrowField> createState() => _GrowFieldState();
}

class _GrowFieldState extends State<_GrowField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: PortalColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focused ? PortalColors.purple : PortalColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.icon != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 8, 12),
              child: Icon(
                widget.icon,
                size: 16,
                color: PortalColors.brandLight,
              ),
            ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 1,
              maxLines: 6,
              textAlignVertical: TextAlignVertical.top,
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: PortalColors.heading,
                height: 1.25,
              ),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: PortalColors.muted,
                  height: 1.25,
                ),
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.fromLTRB(
                  widget.icon == null ? 14 : 0,
                  12,
                  12,
                  12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitedDropdown extends StatelessWidget {
  const _VisitedDropdown({
    required this.value,
    required this.onTap,
    this.enabled = true,
  });

  final String value;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: double.infinity,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: PortalColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.replay_rounded,
              size: 16,
              color: PortalColors.brandLight,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.heading,
                  height: 1.2,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _VisitedOptionsSheet extends StatelessWidget {
  const _VisitedOptionsSheet({required this.value, required this.options});

  final String value;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 20),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: PortalColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Visited',
                    style: portalText(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: PortalColors.brandTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: PortalColors.brand,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final option in options) ...[
              _VisitedOptionTile(
                label: option,
                selected: option == value,
                onTap: () => Navigator.of(context).pop(option),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _VisitedOptionTile extends StatelessWidget {
  const _VisitedOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? PortalColors.brandTint : PortalColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? PortalColors.brand.withValues(alpha: 0.18)
                  : PortalColors.border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? PortalColors.brand : PortalColors.heading,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: PortalColors.brand,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      enabled: enabled,
      onSelected: onChanged,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (_) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            child: Text(
              o,
              style: portalText(fontSize: 12, color: PortalColors.heading),
            ),
          ),
      ],
      child: Container(
        width: double.infinity,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: PortalColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.flag_outlined,
              size: 16,
              color: PortalColors.brandLight,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.heading,
                  height: 1.2,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.value,
    required this.onTap,
    this.onClear,
    this.enabled = true,
  });

  final DateTime? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final bool enabled;

  String get _label {
    if (value == null) return 'dd/mm/yyyy';
    final d = value!.day.toString().padLeft(2, '0');
    final m = value!.month.toString().padLeft(2, '0');
    return '$d/$m/${value!.year}';
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: double.infinity,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: PortalColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: hasValue ? PortalColors.heading : PortalColors.muted,
                  height: 1.2,
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: PortalColors.muted,
                  ),
                ),
              ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
