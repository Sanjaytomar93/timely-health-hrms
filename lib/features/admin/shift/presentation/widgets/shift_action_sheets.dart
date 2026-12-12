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
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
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
                                    onTap: () => Navigator.of(ctx).pop(opt.value),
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
                                                if (opt.subtitle.isNotEmpty) ...[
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
                                                  color:
                                                      PortalColors.secondaryText,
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

Future<AdminShiftDefinition?> showCreateShiftSheet(BuildContext context) {
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController(text: 'G');
  var category = 'Regular';
  var isSplit = false;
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
                          child: const Icon(
                            Icons.add_alarm_rounded,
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
                                'Create New Shift',
                                style: portalText(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: PortalColors.heading,
                                ),
                              ),
                              Text(
                                'Configure shift timing & category',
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
                    _SheetLabel('Shift Name *'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: PortalColors.heading,
                      ),
                      decoration: _sheetInputDecoration('e.g. General Day Shift'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SheetLabel('Shift Code *'),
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
                                decoration: _sheetInputDecoration('e.g. A, B, G'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SheetLabel('Category'),
                              const SizedBox(height: 6),
                              Container(
                                height: 44,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F5F8),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: PortalColors.border),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: category,
                                    isExpanded: true,
                                    style: portalText(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: PortalColors.heading,
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: 'Regular',
                                        child: Text('Regular'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Rotational',
                                        child: Text('Rotational'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Part Time',
                                        child: Text('Part Time'),
                                      ),
                                      DropdownMenuItem(
                                        value: 'Split',
                                        child: Text('Split / Brake'),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      if (v == null) return;
                                      setSheet(() {
                                        category = v;
                                        if (v == 'Split') isSplit = true;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PortalColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Split / Brake Shift',
                                  style: portalText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: PortalColors.heading,
                                  ),
                                ),
                                Text(
                                  'Enable two work sessions per day',
                                  style: portalText(
                                    fontSize: 11,
                                    color: PortalColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: isSplit,
                            activeTrackColor: PortalColors.brand,
                            onChanged: (v) => setSheet(() => isSplit = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SheetLabel(isSplit ? 'Session 1 Timing' : 'Shift Timing'),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _TimePickerBox(
                            label: 'Start',
                            value: fmt(start1),
                            onTap: () =>
                                pickTime(start1, (t) => start1 = t),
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
                    if (isSplit) ...[
                      const SizedBox(height: 12),
                      _SheetLabel('Session 2 Timing'),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _TimePickerBox(
                              label: 'Start',
                              value: fmt(start2),
                              onTap: () =>
                                  pickTime(start2, (t) => start2 = t),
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
                          final name = nameCtrl.text.trim();
                          final code = codeCtrl.text.trim().isEmpty
                              ? 'S'
                              : codeCtrl.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a shift name'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }
                          final range = isSplit
                              ? '${fmt(start1)} - ${fmt(end1)} • ${fmt(start2)} - ${fmt(end2)}'
                              : '${fmt(start1)} - ${fmt(end1)}';
                          Navigator.of(ctx).pop(
                            AdminShiftDefinition(
                              id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
                              shiftType: code,
                              shiftName: name,
                              timeRange: range,
                              category: isSplit ? 'Split' : category,
                              isBrakeShift: isSplit,
                            ),
                          );
                        },
                        child: Text(
                          'Create Shift',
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
  var selectedTimeRange = item.timeRange == '-' ? '09:00 AM - 06:00 PM' : item.timeRange;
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
                            await showShiftSearchPickerSheet<AdminShiftDefinition>(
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
        Text(
          label,
          style: portalText(fontSize: 12, color: PortalColors.muted),
        ),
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
