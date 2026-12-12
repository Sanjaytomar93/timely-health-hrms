import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_action_sheets.dart';

enum QuickAssignMode { dateRange, weekWise, monthly }

class ShiftQuickAssignmentCard extends StatefulWidget {
  const ShiftQuickAssignmentCard({
    super.key,
    required this.employees,
    required this.shifts,
    required this.workAssignments,
    required this.selectedMonth,
    required this.highlighted,
    required this.onAssign,
  });

  final List<AdminShiftEmployeeOption> employees;
  final List<AdminShiftDefinition> shifts;
  final List<String> workAssignments;
  final DateTime selectedMonth;
  final bool highlighted;
  final void Function({
    required String employeeId,
    required AdminShiftDefinition shift,
    required String periodLabel,
    required String workAssignment,
    required String weekOffDay,
  }) onAssign;

  @override
  State<ShiftQuickAssignmentCard> createState() =>
      _ShiftQuickAssignmentCardState();
}

class _ShiftQuickAssignmentCardState extends State<ShiftQuickAssignmentCard> {
  QuickAssignMode _mode = QuickAssignMode.dateRange;
  AdminShiftEmployeeOption? _selectedEmployee;
  String _selectedWork = '';
  AdminShiftDefinition? _selectedShift;
  String _selectedWeekOff = '';
  int _selectedWeek = 1;
  late DateTime _fromDate;
  late DateTime _toDate;

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _fullMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    _syncMonthDates(widget.selectedMonth);
  }

  @override
  void didUpdateWidget(covariant ShiftQuickAssignmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMonth.year != widget.selectedMonth.year ||
        oldWidget.selectedMonth.month != widget.selectedMonth.month) {
      _syncMonthDates(widget.selectedMonth);
    }
  }

  void _syncMonthDates(DateTime m) {
    _fromDate = DateTime(m.year, m.month, 1);
    _toDate = DateTime(m.year, m.month + 1, 0);
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _periodSummaryLabel() {
    switch (_mode) {
      case QuickAssignMode.dateRange:
        return '${_shortMonths[_fromDate.month - 1]} ${_fromDate.year}';
      case QuickAssignMode.weekWise:
        return 'W$_selectedWeek ${_shortMonths[widget.selectedMonth.month - 1]} ${widget.selectedMonth.year}';
      case QuickAssignMode.monthly:
        return '${_shortMonths[widget.selectedMonth.month - 1]} ${widget.selectedMonth.year}';
    }
  }

  Future<void> _pickDate(bool isFrom) async {
    final initial = isFrom ? _fromDate : _toDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
        if (_toDate.isBefore(_fromDate)) _toDate = _fromDate;
      } else {
        _toDate = picked;
        if (_fromDate.isAfter(_toDate)) _fromDate = _toDate;
      }
    });
  }

  Future<void> _pickEmployee() async {
    final picked = await showShiftSearchPickerSheet<AdminShiftEmployeeOption>(
      context: context,
      title: 'Select Employee',
      subtitle: 'Choose staff member to assign shift',
      icon: Icons.person_search_rounded,
      selectedValue: _selectedEmployee,
      options: [
        for (final e in widget.employees)
          ShiftPickerOption(
            value: e,
            title: e.name,
            subtitle: '${e.department} • ${e.designation}',
            badge: e.employeeId,
          ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedEmployee = picked);
    }
  }

  Future<void> _pickWorkAssignment() async {
    final picked = await showShiftSearchPickerSheet<String>(
      context: context,
      title: 'Work Assignment',
      subtitle: 'Optional location or station',
      icon: Icons.place_outlined,
      selectedValue: _selectedWork,
      options: [
        const ShiftPickerOption(value: '', title: '-- Optional --'),
        for (final w in widget.workAssignments)
          ShiftPickerOption(value: w, title: w),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedWork = picked);
    }
  }

  Future<void> _pickShift() async {
    final picked = await showShiftSearchPickerSheet<AdminShiftDefinition>(
      context: context,
      title: 'Choose Shift',
      subtitle: 'Select configured shift timing',
      icon: Icons.schedule_rounded,
      selectedValue: _selectedShift,
      options: [
        for (final s in widget.shifts)
          ShiftPickerOption(
            value: s,
            title: s.shiftName,
            subtitle: s.timeRange,
            badge: s.shiftType,
          ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedShift = picked);
    }
  }

  Future<void> _pickWeekOff() async {
    const days = [
      '',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    final picked = await showShiftSearchPickerSheet<String>(
      context: context,
      title: 'Week-Off Day',
      subtitle: 'Optional weekly off day',
      icon: Icons.event_available_rounded,
      showSearch: false,
      selectedValue: _selectedWeekOff,
      options: [
        for (final d in days)
          ShiftPickerOption(
            value: d,
            title: d.isEmpty ? 'Not set' : d,
          ),
      ],
    );
    if (picked != null && mounted) {
      setState(() => _selectedWeekOff = picked);
    }
  }

  void _submit() {
    if (_selectedEmployee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an employee first'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_selectedShift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please choose a shift'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    widget.onAssign(
      employeeId: _selectedEmployee!.employeeId,
      shift: _selectedShift!,
      periodLabel: _periodSummaryLabel(),
      workAssignment: _selectedWork,
      weekOffDay: _selectedWeekOff,
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.selectedMonth;
    final daysInMonth = DateTime(m.year, m.month + 1, 0).day;
    final weekStartDay = ((_selectedWeek - 1) * 7) + 1;
    final weekEndDay = (_selectedWeek * 7).clamp(1, daysInMonth);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.highlighted
              ? PortalColors.brand
              : PortalColors.border,
          width: widget.highlighted ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.highlighted
                ? PortalColors.brand.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.02),
            blurRadius: widget.highlighted ? 12 : 6,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 16,
                  color: Color(0xFF4F46E5),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Assignment',
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    Text(
                      'Range, weekly (W1-W5), or monthly',
                      style: portalText(
                        fontSize: 10.5,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F2F6),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                _ModeTab(
                  label: 'Date Range',
                  selected: _mode == QuickAssignMode.dateRange,
                  onTap: () => setState(() => _mode = QuickAssignMode.dateRange),
                ),
                _ModeTab(
                  label: 'Week-Wise',
                  selected: _mode == QuickAssignMode.weekWise,
                  onTap: () => setState(() => _mode = QuickAssignMode.weekWise),
                ),
                _ModeTab(
                  label: 'Monthly',
                  selected: _mode == QuickAssignMode.monthly,
                  onTap: () => setState(() => _mode = QuickAssignMode.monthly),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          const _RequiredLabel('Select Employee', required: true),
          const SizedBox(height: 5),
          GestureDetector(
            onTap: _pickEmployee,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F5F8),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: PortalColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedEmployee == null
                          ? 'Choose Employee'
                          : '${_selectedEmployee!.name} (${_selectedEmployee!.employeeId})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 12,
                        fontWeight: _selectedEmployee == null
                            ? FontWeight.w500
                            : FontWeight.w600,
                        color: _selectedEmployee == null
                            ? PortalColors.secondaryText
                            : PortalColors.heading,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.unfold_more_rounded,
                    size: 16,
                    color: PortalColors.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _RequiredLabel('Work Assignment'),
                    const SizedBox(height: 5),
                    _FieldBox(
                      text: _selectedWork.isEmpty
                          ? '-- Optional --'
                          : _selectedWork,
                      muted: _selectedWork.isEmpty,
                      trailing: Icons.keyboard_arrow_down_rounded,
                      onTap: _pickWorkAssignment,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _RequiredLabel('Shift', required: true),
                    const SizedBox(height: 5),
                    _FieldBox(
                      text: _selectedShift == null
                          ? 'Choose Shift'
                          : _selectedShift!.shiftName,
                      muted: _selectedShift == null,
                      trailing: Icons.keyboard_arrow_down_rounded,
                      onTap: _pickShift,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (_mode == QuickAssignMode.dateRange)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _RequiredLabel('From Date', required: true),
                      const SizedBox(height: 5),
                      _FieldBox(
                        text: _fmtDate(_fromDate),
                        trailing: Icons.calendar_today_outlined,
                        trailingSize: 13.5,
                        onTap: () => _pickDate(true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _RequiredLabel('To Date', required: true),
                      const SizedBox(height: 5),
                      _FieldBox(
                        text: _fmtDate(_toDate),
                        trailing: Icons.calendar_today_outlined,
                        trailingSize: 13.5,
                        onTap: () => _pickDate(false),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else if (_mode == QuickAssignMode.weekWise)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RequiredLabel(
                  'Select Week (${_shortMonths[m.month - 1]} ${m.year})',
                  required: true,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    for (var w = 1; w <= 5; w++) ...[
                      if (w > 1) const SizedBox(width: 5),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedWeek = w),
                          child: Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: _selectedWeek == w
                                  ? PortalColors.brand
                                  : const Color(0xFFF4F5F8),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _selectedWeek == w
                                    ? PortalColors.brand
                                    : PortalColors.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'W$w',
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _selectedWeek == w
                                    ? Colors.white
                                    : PortalColors.heading,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'Week $_selectedWeek: ${weekStartDay.toString().padLeft(2, '0')} – ${weekEndDay.toString().padLeft(2, '0')} ${_shortMonths[m.month - 1]} ${m.year}',
                  style: portalText(
                    fontSize: 10,
                    color: PortalColors.muted,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _RequiredLabel('Target Month', required: true),
                      const SizedBox(height: 5),
                      _FieldBox(
                        text: '${_fullMonths[m.month - 1]} ${m.year}',
                        trailing: Icons.calendar_month_outlined,
                        trailingSize: 13.5,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _RequiredLabel('Week-Off Day'),
                      const SizedBox(height: 5),
                      _FieldBox(
                        text: _selectedWeekOff.isEmpty
                            ? 'Not set'
                            : _selectedWeekOff,
                        muted: _selectedWeekOff.isEmpty,
                        trailing: Icons.keyboard_arrow_down_rounded,
                        onTap: _pickWeekOff,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: PortalColors.brand,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded, size: 14),
              label: Text(
                'Assign Shift',
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 28,
          decoration: BoxDecoration(
            color: selected ? PortalColors.brand : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : PortalColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel(this.label, {this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: label,
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: PortalColors.secondaryText,
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class _FieldBox extends StatelessWidget {
  const _FieldBox({
    required this.text,
    required this.trailing,
    required this.onTap,
    this.muted = false,
    this.trailingSize = 16,
  });

  final String text;
  final IconData trailing;
  final VoidCallback onTap;
  final bool muted;
  final double trailingSize;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F8),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: muted ? PortalColors.muted : PortalColors.heading,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              trailing,
              size: trailingSize,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
