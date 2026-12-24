import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

class ShiftPickerOption<T> {
  const ShiftPickerOption({
    required this.value,
    required this.title,
    this.subtitle = '',
    this.badge = '',
  });

  final T value;
  final String title;
  final String subtitle;
  final String badge;
}

Future<T?> showShiftSearchPickerSheet<T>({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  required List<ShiftPickerOption<T>> options,
  T? selectedValue,
  bool showSearch = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      var query = '';
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          final filtered = query.trim().isEmpty
              ? options
              : options.where((o) {
                  final q = query.trim().toLowerCase();
                  return o.title.toLowerCase().contains(q) ||
                      o.subtitle.toLowerCase().contains(q) ||
                      o.badge.toLowerCase().contains(q);
                }).toList();

          final maxH = MediaQuery.sizeOf(ctx).height * 0.72;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxH),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PortalColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: PortalColors.brandTint,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              size: 19,
                              color: PortalColors.brand,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: portalText(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: PortalColors.heading,
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  style: portalText(
                                    fontSize: 11.5,
                                    color: PortalColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            color: PortalColors.muted,
                          ),
                        ],
                      ),
                    ),
                    if (showSearch)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: PortalColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: PortalColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: PortalColors.muted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  onChanged: (v) => setSheet(() => query = v),
                                  style: portalText(
                                    fontSize: 13,
                                    color: PortalColors.heading,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                    hintText: 'Search...',
                                    hintStyle: portalText(
                                      fontSize: 13,
                                      color: PortalColors.muted,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const Divider(height: 1, color: PortalColors.border),
                    Flexible(
                      child: filtered.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No matches found',
                                style: portalText(
                                  fontSize: 13,
                                  color: PortalColors.muted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                10,
                                16,
                                18,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final opt = filtered[i];
                                final isSelected = opt.value == selectedValue;
                                return Material(
                                  color: isSelected
                                      ? PortalColors.brandTint
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    onTap: () =>
                                        Navigator.of(ctx).pop(opt.value),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 11,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? PortalColors.brand
                                              : const Color(0xFFE2E8F0),
                                          width: isSelected ? 1.3 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  opt.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: portalText(
                                                    fontSize: 13.5,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w700
                                                        : FontWeight.w600,
                                                    color: isSelected
                                                        ? PortalColors.brand
                                                        : PortalColors.heading,
                                                  ),
                                                ),
                                                if (opt
                                                    .subtitle
                                                    .isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    opt.subtitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: portalText(
                                                      fontSize: 11,
                                                      color: PortalColors.muted,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (opt.badge.isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: PortalColors.border,
                                                ),
                                              ),
                                              child: Text(
                                                opt.badge,
                                                style: portalText(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: PortalColors
                                                      .secondaryText,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(width: 6),
                                          Icon(
                                            isSelected
                                                ? Icons.check_circle_rounded
                                                : Icons.chevron_right_rounded,
                                            size: 18,
                                            color: isSelected
                                                ? PortalColors.brand
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ],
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
        },
      );
    },
  );
}

enum ShiftCreateAction { regular, brake }

Future<ShiftCreateAction?> showShiftCreateActionSheet(BuildContext context) {
  return showModalBottomSheet<ShiftCreateAction>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: PortalColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Create Shift',
                    style: portalText(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                  color: PortalColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            _CreateShiftActionTile(
              icon: Icons.add_rounded,
              iconColor: PortalColors.brand,
              title: 'Create Regular Shift',
              subtitle: 'Single continuous work timing',
              onTap: () =>
                  Navigator.pop(sheetContext, ShiftCreateAction.regular),
            ),
            const SizedBox(height: 8),
            _CreateShiftActionTile(
              icon: Icons.call_split_rounded,
              iconColor: const Color(0xFF10B981),
              title: 'Create Brake Shift',
              subtitle: 'Morning and evening work slots',
              onTap: () => Navigator.pop(sheetContext, ShiftCreateAction.brake),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<AdminShiftDefinition?> showCreateShiftSheet(
  BuildContext context, {
  bool isBrake = false,
  required Future<String?> Function(Map<String, dynamic> payload) onCreate,
}) {
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController(text: isBrake ? 'B' : 'A');
  final category = isBrake ? 'Brake' : 'Regular';
  final isSplit = isBrake;
  var department = 'All Departments';
  var designation = 'All Designations';
  var submitting = false;
  String? error;
  var start1 = const TimeOfDay(hour: 9, minute: 0);
  var end1 = const TimeOfDay(hour: 18, minute: 0);
  var start2 = const TimeOfDay(hour: 17, minute: 0);
  var end2 = const TimeOfDay(hour: 21, minute: 30);

  String fmt(TimeOfDay t) {
    final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final hh = hour12.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hh:$mm $period';
  }

  String fmt24(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  return showModalBottomSheet<AdminShiftDefinition>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> pickTime(
            TimeOfDay initial,
            ValueChanged<TimeOfDay> onPicked,
          ) async {
            final res = await showTimePicker(
              context: ctx,
              initialTime: initial,
            );
            if (res != null) setSheet(() => onPicked(res));
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                10,
                18,
                18 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: PortalColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: PortalColors.brandTint,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isBrake
                                ? Icons.call_split_rounded
                                : Icons.add_alarm_rounded,
                            size: 20,
                            color: PortalColors.brand,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isBrake
                                    ? 'Create Brake Shift'
                                    : 'Create Regular Shift',
                                style: portalText(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: PortalColors.heading,
                                ),
                              ),
                              Text(
                                isBrake
                                    ? 'Set morning and evening work slots'
                                    : 'Set a continuous work schedule',
                                style: portalText(
                                  fontSize: 11.5,
                                  color: PortalColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: PortalColors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SheetLabel('Type (A-Z) *'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: codeCtrl,
                                textCapitalization:
                                    TextCapitalization.characters,
                                style: portalText(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: PortalColors.heading,
                                ),
                                decoration: _sheetInputDecoration('e.g. A'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SheetLabel('Shift Name *'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: nameCtrl,
                                style: portalText(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: PortalColors.heading,
                                ),
                                decoration: _sheetInputDecoration(
                                  isBrake ? 'e.g. Brake A' : 'e.g. Morning',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!isBrake) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _CreateSelectBox(
                              label: 'Department',
                              value: department,
                              options: const [
                                'All Departments',
                                'Consultant',
                                'Developer',
                                'Digital Marketing',
                                'Laboratory Medicine',
                                'Management',
                                'Marketing',
                                'Medical',
                                'Nursing',
                                'Sales',
                              ],
                              onChanged: (value) =>
                                  setSheet(() => department = value),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _CreateSelectBox(
                              label: 'Designation',
                              value: designation,
                              options: const [
                                'All Designations',
                                'Ai Intern',
                                'CFO',
                                'Digital Marketing Executive',
                                'Doctor',
                                'Flutter Developer',
                                'General Manager',
                                'Graphic Designer',
                                'HR Intern',
                                'MERN Stack Developer',
                                'Manager',
                                'Manger',
                                'Pharmacist',
                                'Phlebotomist',
                                'Sales Executive',
                                'Senior Marketing Executive',
                                'Staff Nurse',
                                'Supervisor',
                                'Web Developer',
                                'clinical dietitian',
                              ],
                              onChanged: (value) =>
                                  setSheet(() => designation = value),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    _SheetLabel(isBrake ? 'Morning Slot' : 'Shift Timing'),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _TimePickerBox(
                            label: 'Start',
                            value: fmt(start1),
                            onTap: () => pickTime(start1, (t) => start1 = t),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TimePickerBox(
                            label: 'End',
                            value: fmt(end1),
                            onTap: () => pickTime(end1, (t) => end1 = t),
                          ),
                        ),
                      ],
                    ),
                    if (isBrake) ...[
                      const SizedBox(height: 12),
                      _SheetLabel('Evening Slot'),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _TimePickerBox(
                              label: 'Start',
                              value: fmt(start2),
                              onTap: () => pickTime(start2, (t) => start2 = t),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TimePickerBox(
                              label: 'End',
                              value: fmt(end2),
                              onTap: () => pickTime(end2, (t) => end2 = t),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          error!,
                          style: portalText(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isBrake
                              ? const Color(0xFF10B981)
                              : PortalColors.brand,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: submitting
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final code = codeCtrl.text.trim().isEmpty
                                    ? 'S'
                                    : codeCtrl.text.trim();
                                if (name.isEmpty) {
                                  setSheet(
                                    () => error = 'Please enter a shift name',
                                  );
                                  return;
                                }
                                final stamp =
                                    DateTime.now().millisecondsSinceEpoch;
                                Map<String, dynamic> slot(
                                  int index,
                                  TimeOfDay start,
                                  TimeOfDay end,
                                  String description,
                                ) => {
                                  'slotId': '${stamp}_$index',
                                  'startTime': fmt24(start),
                                  'endTime': fmt24(end),
                                  'timeRange': '${fmt(start)} - ${fmt(end)}',
                                  'description': description,
                                };
                                final range = isSplit
                                    ? '${fmt(start1)} - ${fmt(end1)} • ${fmt(start2)} - ${fmt(end2)}'
                                    : '${fmt(start1)} - ${fmt(end1)}';
                                setSheet(() {
                                  submitting = true;
                                  error = null;
                                });
                                final failure = await onCreate({
                                  'shiftType': code,
                                  'shiftName': name,
                                  'shiftCategory': category,
                                  'department': isSplit ||
                                          department == 'All Departments'
                                      ? ''
                                      : department,
                                  'designation': isSplit ||
                                          designation == 'All Designations'
                                      ? ''
                                      : designation,
                                  'timeSlots': [
                                    slot(
                                      1,
                                      start1,
                                      end1,
                                      isSplit ? 'Morning Slot' : '',
                                    ),
                                    if (isSplit)
                                      slot(2, start2, end2, 'Evening Slot'),
                                  ],
                                  'isBrakeShift': isSplit,
                                });
                                if (!ctx.mounted) return;
                                if (failure != null) {
                                  setSheet(() {
                                    submitting = false;
                                    error = failure;
                                  });
                                  return;
                                }
                                Navigator.of(ctx).pop(
                                  AdminShiftDefinition(
                                    id: 'custom-$stamp',
                                    shiftType: code,
                                    shiftName: name,
                                    timeRange: range,
                                    category: category,
                                    isBrakeShift: isSplit,
                                  ),
                                );
                              },
                        child: Text(
                          submitting
                              ? 'Creating…'
                              : isBrake
                              ? 'Create Brake Shift'
                              : 'Create Shift',
                          style: portalText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showMasterShiftsSheet(
  BuildContext context, {
  required List<AdminShiftDefinition> shifts,
  Future<String?> Function(String id)? onDelete,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .84,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: PortalColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 8, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: PortalColors.brandTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.settings_outlined,
                      size: 20,
                      color: PortalColors.brand,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manage Master Shifts',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                        Text(
                          '${shifts.length} configured shift templates',
                          style: portalText(
                            fontSize: 11,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                    color: PortalColors.muted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: shifts.isEmpty
                  ? Center(
                      child: Text(
                        'No master shifts available',
                        style: portalText(
                          fontSize: 13,
                          color: PortalColors.muted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                      itemCount: shifts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (_, index) => _MasterShiftTile(
                        shift: shifts[index],
                        onDelete: onDelete,
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<Map<String, dynamic>?> showEditAssignmentSheet({
  required BuildContext context,
  required AdminShiftEmployeeItem item,
  required List<AdminShiftDefinition> shifts,
  required List<String> workAssignments,
}) {
  var selectedShiftName = item.isAssigned
      ? item.shiftName
      : (shifts.isNotEmpty ? shifts.first.shiftName : 'General Day Shift');
  var selectedShiftCode = item.shiftCode;
  var selectedTimeRange = item.timeRange == '-'
      ? '09:00 AM - 06:00 PM'
      : item.timeRange;
  var isBrakeShift = item.isBrakeShift;
  var selectedWork = item.workAssignment;
  var selectedWeekOff = item.weekOffDay;
  var isLive = item.isLive;

  const weekDays = [
    '',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                10,
                18,
                18 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: PortalColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: item.avatarBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            item.initials,
                            style: portalText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: item.avatarFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: portalText(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: PortalColors.heading,
                                ),
                              ),
                              Text(
                                '${item.employeeId} • ${item.department}',
                                style: portalText(
                                  fontSize: 11.5,
                                  color: PortalColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: PortalColors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SheetLabel('Shift *'),
                    const SizedBox(height: 6),
                    _SelectorTile(
                      value: selectedShiftName,
                      subtitle: selectedTimeRange,
                      onTap: () async {
                        final picked =
                            await showShiftSearchPickerSheet<
                              AdminShiftDefinition
                            >(
                              context: ctx,
                              title: 'Choose Shift',
                              subtitle: 'Select shift schedule',
                              icon: Icons.schedule_rounded,
                              options: [
                                for (final s in shifts)
                                  ShiftPickerOption(
                                    value: s,
                                    title: s.shiftName,
                                    subtitle: s.timeRange,
                                    badge: s.shiftType,
                                  ),
                              ],
                            );
                        if (picked != null) {
                          setSheet(() {
                            selectedShiftName = picked.shiftName;
                            selectedShiftCode = picked.shiftType.isNotEmpty
                                ? 'Shift ${picked.shiftType}'
                                : 'Shift';
                            selectedTimeRange = picked.timeRange;
                            isBrakeShift = picked.isBrakeShift;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _SheetLabel('Work Assignment'),
                    const SizedBox(height: 6),
                    _SelectorTile(
                      value: selectedWork.isEmpty
                          ? 'Not Assigned'
                          : selectedWork,
                      onTap: () async {
                        final picked = await showShiftSearchPickerSheet<String>(
                          context: ctx,
                          title: 'Work Assignment',
                          subtitle: 'Assign station or location',
                          icon: Icons.place_outlined,
                          selectedValue: selectedWork,
                          options: [
                            const ShiftPickerOption(
                              value: '',
                              title: 'Not Assigned',
                            ),
                            for (final w in workAssignments)
                              ShiftPickerOption(value: w, title: w),
                          ],
                        );
                        if (picked != null) {
                          setSheet(() => selectedWork = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    _SheetLabel('Week-Off Day'),
                    const SizedBox(height: 6),
                    _SelectorTile(
                      value: selectedWeekOff.isEmpty
                          ? 'Off: Not set'
                          : 'Off: $selectedWeekOff',
                      onTap: () async {
                        final picked = await showShiftSearchPickerSheet<String>(
                          context: ctx,
                          title: 'Week-Off Day',
                          subtitle: 'Configure weekly off day',
                          icon: Icons.event_available_rounded,
                          showSearch: false,
                          selectedValue: selectedWeekOff,
                          options: [
                            for (final d in weekDays)
                              ShiftPickerOption(
                                value: d,
                                title: d.isEmpty ? 'Not set' : d,
                              ),
                          ],
                        );
                        if (picked != null) {
                          setSheet(() => selectedWeekOff = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PortalColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Active Status',
                              style: portalText(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: PortalColors.heading,
                              ),
                            ),
                          ),
                          Switch.adaptive(
                            value: isLive,
                            activeTrackColor: const Color(0xFF059669),
                            onChanged: (v) => setSheet(() => isLive = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PortalColors.brand,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop({
                            'shiftName': selectedShiftName,
                            'shiftCode': selectedShiftCode,
                            'timeRange': selectedTimeRange,
                            'isBrakeShift': isBrakeShift,
                            'workAssignment': selectedWork,
                            'weekOffDay': selectedWeekOff,
                            'isLive': isLive,
                          });
                        },
                        child: Text(
                          'Save Changes',
                          style: portalText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

void showEmployeeScheduleDetailSheet({
  required BuildContext context,
  required AdminShiftEmployeeItem item,
  required VoidCallback onEdit,
  required VoidCallback onUnassign,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: PortalColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.avatarBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.initials,
                    style: portalText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: item.avatarFg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: portalText(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      Text(
                        '${item.employeeId} • ${item.department} • ${item.designation}',
                        style: portalText(
                          fontSize: 11.5,
                          color: PortalColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PortalColors.border),
              ),
              child: Column(
                children: [
                  _DetailRow('Shift', item.shiftName),
                  const SizedBox(height: 8),
                  _DetailRow('Timing', item.timeRange),
                  const SizedBox(height: 8),
                  _DetailRow(
                    'Work Assignment',
                    item.workAssignment.isEmpty
                        ? 'Not Assigned'
                        : item.workAssignment,
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    'Week-Off',
                    item.weekOffDay.isEmpty ? 'Not set' : item.weekOffDay,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PortalColors.red,
                      side: const BorderSide(color: Color(0xFFFECACA)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onUnassign();
                    },
                    icon: const Icon(Icons.person_remove_outlined, size: 18),
                    label: Text(
                      'Unassign',
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.red,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PortalColors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(
                      'Edit Shift',
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: portalText(fontSize: 12, color: PortalColors.muted)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: PortalColors.heading,
            ),
          ),
        ),
      ],
    );
  }
}

class _CreateShiftActionTile extends StatelessWidget {
  const _CreateShiftActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          border: Border.all(color: PortalColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: portalText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: portalText(
                      fontSize: 10.5,
                      color: PortalColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: PortalColors.muted),
          ],
        ),
      ),
    ),
  );
}

class _CreateSelectBox extends StatelessWidget {
  const _CreateSelectBox({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SheetLabel(label),
      const SizedBox(height: 6),
      Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PortalColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () async {
            final picked = await showShiftSearchPickerSheet<String>(
              context: context,
              title: label,
              subtitle: 'Select ${label.toLowerCase()}',
              icon: label == 'Department'
                  ? Icons.apartment_rounded
                  : Icons.badge_outlined,
              selectedValue: value,
              options: [
                for (final option in options)
                  ShiftPickerOption(value: option, title: option),
              ],
            );
            if (picked != null) onChanged(picked);
          },
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.heading,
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
      ),
    ],
  );
}

class _MasterShiftTile extends StatelessWidget {
  const _MasterShiftTile({required this.shift, this.onDelete});

  final AdminShiftDefinition shift;
  final Future<String?> Function(String id)? onDelete;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PortalColors.border),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PortalColors.brandTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                shift.shiftType,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.brand,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shift.shiftName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    shift.timeRange,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 10.5,
                      color: PortalColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: shift.isBrakeShift
                    ? const Color(0xFFDCFCE7)
                    : PortalColors.brandTint,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                shift.isBrakeShift ? 'Brake' : shift.category,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: shift.isBrakeShift
                      ? const Color(0xFF047857)
                      : PortalColors.brand,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider(height: 1),
        ),
        Row(
          children: [
            const Expanded(
              child: _MasterShiftAction(
                icon: Icons.visibility_outlined,
                label: 'View',
                color: PortalColors.brand,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: _MasterShiftAction(
                icon: Icons.edit_outlined,
                label: 'Edit',
                color: Color(0xFF059669),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MasterShiftAction(
                icon: Icons.delete_outline_rounded,
                label: 'Delete',
                color: const Color(0xFFE11D48),
                onTap: onDelete == null || shift.id.isEmpty
                    ? null
                    : () async {
                        final error = await onDelete!(shift.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(error ?? 'Shift deleted'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        if (error == null) Navigator.pop(context);
                      },
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _MasterShiftAction extends StatelessWidget {
  const _MasterShiftAction({
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color.withValues(alpha: 0.09),
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        height: 34,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: portalText(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: portalText(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: PortalColors.secondaryText,
      ),
    );
  }
}

InputDecoration _sheetInputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: portalText(fontSize: 13, color: PortalColors.muted),
    filled: true,
    fillColor: const Color(0xFFF4F5F8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: PortalColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: PortalColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: PortalColors.brand, width: 1.4),
    ),
  );
}

class _TimePickerBox extends StatelessWidget {
  const _TimePickerBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: portalText(fontSize: 10, color: PortalColors.muted),
                  ),
                  Text(
                    value,
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: PortalColors.heading,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.access_time_rounded,
              size: 16,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    required this.value,
    this.subtitle = '',
    required this.onTap,
  });

  final String value;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PortalColors.heading,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 11,
                        color: PortalColors.muted,
                      ),
                    ),
                ],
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
