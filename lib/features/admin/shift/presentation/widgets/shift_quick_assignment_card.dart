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
    this.shifts = const [],
    this.workAssignments = const [],
    required this.selectedMonth,
    required this.onAssign,
    this.initialEmployee,
  });

  final AdminShiftEmployeeItem? initialEmployee;
  final List<AdminShiftEmployeeOption> employees;
  final List<AdminShiftDefinition> shifts;
  final List<String> workAssignments;
  final DateTime selectedMonth;
  final Future<ShiftAssignmentResult> Function(
    List<AdminShiftEmployeeOption> employees,
    Map<String, dynamic> schedule,
  )
  onAssign;

  @override
  State<ShiftQuickAssignmentCard> createState() =>
      _ShiftQuickAssignmentCardState();
}

class _ShiftQuickAssignmentCardState extends State<ShiftQuickAssignmentCard> {
  QuickAssignMode _mode = QuickAssignMode.dateRange;
  Set<String> _ids = {};
  final _regular = _Slot();
  final _weeks = List.generate(5, (_) => _Slot());
  final _weeklyMonths = {0};
  final _monthlyMonths = {0};
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final item = widget.initialEmployee;
    if (item == null) return;
    final employeeId = item.employeeId.trim().toLowerCase();
    final match = widget.employees.where(
      (e) => e.employeeId.trim().toLowerCase() == employeeId,
    );
    if (match.isNotEmpty) _ids = {match.first.employeeId};
    final code = item.shiftCode.replaceFirst('Shift ', '').trim();
    final shift = widget.shifts.where((s) => s.shiftType == code).firstOrNull;
    final work = widget.workAssignments.contains(item.workAssignment)
        ? item.workAssignment
        : '';
    for (final slot in [_regular, ..._weeks]) {
      slot.shift = shift;
      slot.work = work;
    }
    final start = item.rangeStartDay;
    final end = item.rangeEndDay;
    final lastDay = _toDate.day;
    if (start != null && start >= 1 && start <= lastDay) {
      _fromDate = DateTime(_fromDate.year, _fromDate.month, start);
    }
    if (end != null && end >= _fromDate.day && end <= lastDay) {
      _toDate = DateTime(_toDate.year, _toDate.month, end);
    }
  }

  static String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';
  static String _dateKey(DateTime d) =>
      '${_monthKey(d)}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _schedule(List<_Slot> slots) {
    final months = (_months.toList()..sort())
        .map((i) => _monthKey(_month(i)))
        .toList();
    final first = slots.first;
    return {
      'shiftType': first.shift!.shiftType,
      'assignmentMode': switch (_mode) {
        QuickAssignMode.dateRange => 'standard',
        QuickAssignMode.weekWise => 'weekly',
        QuickAssignMode.monthly => 'monthly',
      },
      'fromDate': _range ? _dateKey(_fromDate) : null,
      'toDate': _range ? _dateKey(_toDate) : null,
      'selectedMonths': _range ? <String>[] : months,
      'targetMonth': _range ? _monthKey(_fromDate) : months.first,
      'weekwiseShifts': [
        if (_weekly)
          for (final (i, s) in slots.indexed)
            {
              'week': i + 1,
              'shiftType': s.shift!.shiftType,
              'shiftName': s.shift!.shiftName,
              'timeRange': s.shift!.timeRange,
              if (s.work.isNotEmpty) 'workAssignment': s.work,
            },
      ],
      if (first.work.isNotEmpty && slots.every((s) => s.work == first.work))
        'workAssignment': first.work,
    };
  }

  DateTime _month(int offset) =>
      DateTime(widget.selectedMonth.year, widget.selectedMonth.month + offset);
  late DateTime _fromDate = _month(0);
  late DateTime _toDate = DateTime(
    widget.selectedMonth.year,
    widget.selectedMonth.month + 1,
    0,
  );
  bool get _weekly => _mode == QuickAssignMode.weekWise;
  bool get _range => _mode == QuickAssignMode.dateRange;
  Set<int> get _months => _weekly ? _weeklyMonths : _monthlyMonths;
  String _monthLabel(int offset) =>
      MaterialLocalizations.of(context).formatMonthYear(_month(offset));

  void _change(VoidCallback update) {
    setState(() {
      _error = null;
      update();
    });
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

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

  Future<void> _pickWorkAssignment(List<_Slot> targets, String selected) async {
    final picked = await showShiftSearchPickerSheet<String>(
      context: context,
      title: 'Work Assignment',
      subtitle: 'Select a work type (optional)',
      icon: Icons.place_outlined,
      selectedValue: selected,
      options: [
        const ShiftPickerOption(value: '', title: '-- Optional --'),
        for (final w in widget.workAssignments)
          ShiftPickerOption(value: w, title: w),
      ],
    );
    if (picked != null && mounted) {
      _change(() {
        for (final slot in targets) {
          slot.work = picked;
        }
      });
    }
  }

  Future<void> _pickShift(
    List<_Slot> targets,
    AdminShiftDefinition? selected,
  ) async {
    final picked = await showShiftSearchPickerSheet<AdminShiftDefinition>(
      context: context,
      title: 'Choose Shift',
      subtitle: 'Select configured shift timing',
      icon: Icons.schedule_rounded,
      selectedValue: selected,
      options: [
        for (final s in widget.shifts)
          ShiftPickerOption(
            value: s,
            title: s.displayLabel,
            subtitle: s.timeRange,
          ),
      ],
    );
    if (picked != null && mounted) {
      _change(() {
        for (final slot in targets) {
          slot.shift = picked;
        }
      });
    }
  }

  Future<void> _pickEmployees() async {
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _EmployeePicker(employees: widget.employees, selected: _ids),
    );
    if (mounted && result != null) _change(() => _ids = result);
  }

  Widget _employees() {
    final selected = widget.employees.where((e) => _ids.contains(e.employeeId));
    final first = selected.firstOrNull;
    final empty = widget.employees.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading('Employees (${_ids.length} selected)'),
        const SizedBox(height: 8),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: PortalColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: empty ? null : _pickEmployees,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            horizontalTitleGap: 10,
            leading: _EmployeeIcon(
              icon: first == null
                  ? Icons.person_search_rounded
                  : _ids.length == 1
                  ? Icons.person_rounded
                  : Icons.groups_rounded,
            ),
            title: Text(
              first == null
                  ? (empty ? 'No employees available' : 'Select Employee')
                  : _ids.length == 1
                  ? first.name
                  : '${_ids.length} employees selected',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: first == null
                    ? PortalColors.muted
                    : PortalColors.heading,
              ),
            ),
            subtitle: first == null
                ? null
                : Text(
                    _ids.length == 1
                        ? first.employeeId
                        : selected.map((e) => e.name).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(fontSize: 11, color: PortalColors.muted),
                  ),
            trailing: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: PortalColors.muted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _assignmentFields(_Slot? slot) {
    final targets = slot == null ? _weeks : [slot];
    final shift = widget.shifts.isEmpty ? null : slot?.shift;
    final work = widget.workAssignments.isEmpty ? '' : (slot?.work ?? '');
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: _FieldBox(
            text: slot == null
                ? 'Apply Shift to W1–W5'
                : shift?.displayLabel ??
                      (_weekly ? 'Select Shift' : 'Choose Shift'),
            muted: shift == null,
            trailing: Icons.expand_more,
            onTap: widget.shifts.isEmpty
                ? null
                : () => _pickShift(targets, shift),
          ),
        ),
        Expanded(
          child: _FieldBox(
            text: slot == null
                ? 'Apply Work to W1–W5'
                : work.isEmpty
                ? (_weekly ? 'Work Type (Opt)' : 'Optional')
                : work,
            muted: work.isEmpty,
            trailing: Icons.expand_more,
            onTap: widget.workAssignments.isEmpty
                ? null
                : () => _pickWorkAssignment(targets, work),
          ),
        ),
      ],
    );
  }

  Widget _labels(String left, String right) => Row(
    spacing: 8,
    children: [
      Expanded(child: _SectionHeading(left)),
      Expanded(child: _SectionHeading(right)),
    ],
  );

  Widget _weekCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    String? badge,
  }) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: PortalColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D26204A),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: const Color(0xFFEFEAFD),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: PortalColors.brandLight),
            ),
            Expanded(
              child: Text(
                title,
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.brand,
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: PortalColors.brand,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
        ...children,
      ],
    ),
  );

  Widget _weeklySchedule() => Column(
    spacing: 12,
    children: [
      _weekCard(
        title: 'Quick Fill',
        icon: Icons.bolt_rounded,
        badge: 'All Weeks',
        children: [_assignmentFields(null)],
      ),
      _weekCard(
        title: 'Weekly Schedule',
        icon: Icons.view_week_outlined,
        children: [
          for (final (index, slot) in _weeks.indexed)
            Row(
              spacing: 8,
              children: [
                Container(
                  width: 54,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAE7F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Week ${index + 1}',
                    textAlign: TextAlign.center,
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.brandLight,
                    ),
                  ),
                ),
                Expanded(child: _assignmentFields(slot)),
              ],
            ),
        ],
      ),
      _weekCard(
        title: 'Target Months (for Work & Roster)',
        icon: Icons.calendar_month_outlined,
        children: [_targets()],
      ),
    ],
  );

  Widget _dates() => Row(
    spacing: 8,
    children: [
      for (final from in [true, false])
        Expanded(
          child: _FieldBox(
            text: _fmtDate(from ? _fromDate : _toDate),
            trailing: Icons.calendar_today_outlined,
            onTap: () => _pickDate(from),
          ),
        ),
    ],
  );

  Widget _targets() => LayoutBuilder(
    builder: (context, constraints) {
      final columns = _weekly
          ? (constraints.maxWidth >= 520 ? 4 : 2)
          : (constraints.maxWidth < 340 ? 2 : 3);
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (var i = 0; i < (_weekly ? 8 : 12); i++)
            SizedBox(
              width: (constraints.maxWidth - (columns - 1) * 6) / columns,
              child: _TargetMonthChip(
                label: _monthLabel(i),
                selected: _months.contains(i),
                onTap: () => _change(() {
                  if (!_months.add(i)) _months.remove(i);
                }),
              ),
            ),
        ],
      );
    },
  );

  Future<void> _submit() async {
    if (_submitting) return;
    final slots = _weekly ? _weeks : [_regular];
    String? error;
    if (_ids.isEmpty) {
      error = 'Select at least one employee.';
    } else if (slots.any((s) => s.shift == null)) {
      error = _weekly
          ? 'Choose a shift for each week or use Quick Fill.'
          : 'Choose a shift.';
    } else if (!_range && _months.isEmpty) {
      error = 'Select at least one target month.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final employees = widget.employees
        .where((e) => _ids.contains(e.employeeId))
        .toList();
    setState(() => _submitting = true);
    final result = await widget.onAssign(employees, _schedule(slots));
    if (!mounted) return;
    if (result.error == null) {
      Navigator.of(context).pop(result.saved.length);
      return;
    }
    setState(() {
      _submitting = false;
      _ids = _ids.difference(result.saved);
      _error = result.saved.isEmpty
          ? result.error
          : 'Saved ${result.saved.length}. ${result.error}';
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_submitting,
    child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            _employees(),
            const SizedBox(height: 16),
            const _SectionHeading('Assignment Mode'),
            const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  for (final mode in QuickAssignMode.values)
                    _ModeTab(
                      icon: switch (mode) {
                        QuickAssignMode.dateRange => Icons.date_range_rounded,
                        QuickAssignMode.weekWise => Icons.view_week_outlined,
                        QuickAssignMode.monthly =>
                          Icons.calendar_month_outlined,
                      },
                      label: switch (mode) {
                        QuickAssignMode.dateRange => 'Date Range',
                        QuickAssignMode.weekWise => 'Week-Wise (W1–W5)',
                        QuickAssignMode.monthly => 'Monthly',
                      },
                      subtitle: switch (mode) {
                        QuickAssignMode.dateRange => 'From – To dates',
                        QuickAssignMode.weekWise => 'Shift per week',
                        QuickAssignMode.monthly => 'Target months',
                      },
                      selected: _mode == mode,
                      onTap: () => _change(() => _mode = mode),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_weekly)
              _weeklySchedule()
            else
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PortalColors.border),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    _labels('Select Shift *', 'Work Assignment (Optional)'),
                    _assignmentFields(_regular),
                    const SizedBox(height: 2),
                    if (_range) ...[
                      _labels('From Date *', 'To Date *'),
                      _dates(),
                    ] else ...[
                      const _SectionHeading('Apply Shift To Target Months'),
                      _targets(),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
      const Divider(height: 1),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            _error!,
            style: portalText(fontSize: 12, color: Colors.red.shade800),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              backgroundColor: PortalColors.brand,
              disabledBackgroundColor: PortalColors.brandTint,
              disabledForegroundColor: PortalColors.muted,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: widget.shifts.isEmpty || _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 19),
            label: Text(_submitting ? 'Assigning…' : 'Assign Shift'),
          ),
        ),
      ),
    ],
    ),
  );
}

class _EmployeeIcon extends StatelessWidget {
  const _EmployeeIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: PortalColors.brandTint,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: 20, color: PortalColors.brand),
  );
}

class _EmployeePicker extends StatefulWidget {
  const _EmployeePicker({required this.employees, required this.selected});
  final List<AdminShiftEmployeeOption> employees;
  final Set<String> selected;

  @override
  State<_EmployeePicker> createState() => _EmployeePickerState();
}

class _EmployeePickerState extends State<_EmployeePicker> {
  late final _ids = {...widget.selected};
  String _query = '';
  String _department = '';

  Future<void> _pickDepartment() async {
    final departments =
        widget.employees
            .map((e) => e.department.trim())
            .where((d) => d.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final result = await showShiftSearchPickerSheet<String>(
      context: context,
      title: 'Department',
      subtitle: 'Filter employees by department',
      icon: Icons.business_outlined,
      selectedValue: _department,
      options: [
        const ShiftPickerOption(value: '', title: 'All Departments'),
        for (final d in departments) ShiftPickerOption(value: d, title: d),
      ],
    );
    if (mounted && result != null) setState(() => _department = result);
  }

  Widget _employeeTile(AdminShiftEmployeeOption e) {
    final selected = _ids.contains(e.employeeId);
    return Material(
      color: selected ? PortalColors.brandTint : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? PortalColors.brand : PortalColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 11),
        horizontalTitleGap: 10,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: selected
              ? PortalColors.brand
              : PortalColors.brandTint,
          child: Text(
            AdminShiftEmployeeItem.computeInitials(e.name),
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : PortalColors.brand,
            ),
          ),
        ),
        title: Text(
          e.name,
          style: portalText(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [e.employeeId, e.department].where((s) => s.isNotEmpty).join('  ·  '),
          style: portalText(fontSize: 11, color: PortalColors.muted),
        ),
        trailing: Icon(
          selected
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 21,
          color: selected ? PortalColors.brand : PortalColors.muted,
        ),
        onTap: () => setState(() {
          if (!_ids.add(e.employeeId)) _ids.remove(e.employeeId);
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.employees
        .where(
          (e) =>
              (_department.isEmpty || e.department.trim() == _department) &&
              (e.name.toLowerCase().contains(_query) ||
                  e.employeeId.toLowerCase().contains(_query)),
        )
        .toList();
    final ids = visible.map((e) => e.employeeId).toSet();
    final all = ids.isNotEmpty && _ids.containsAll(ids);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: PortalColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const _EmployeeIcon(icon: Icons.groups_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Employee',
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${_ids.length} selected',
                            style: portalText(
                              fontSize: 11.5,
                              color: PortalColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    CloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          spacing: 8,
                          children: [
                            TextField(
                              onChanged: (value) => setState(
                                () => _query = value.trim().toLowerCase(),
                              ),
                              style: portalText(fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Search employee name or ID...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                ),
                                contentPadding: EdgeInsets.zero,
                                filled: true,
                                fillColor: const Color(0xFFF6F6FA),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            _FieldBox(
                              text: _department.isEmpty
                                  ? 'All Departments'
                                  : _department,
                              trailing: Icons.expand_more,
                              onTap: _pickDepartment,
                            ),
                            SegmentedButton<bool>(
                              expandedInsets: EdgeInsets.zero,
                              style: SegmentedButton.styleFrom(
                                selectedBackgroundColor: PortalColors.brand,
                                selectedForegroundColor: Colors.white,
                                side: const BorderSide(
                                  color: PortalColors.border,
                                ),
                                textStyle: portalText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              segments: [
                                const ButtonSegment(
                                  value: false,
                                  label: Text('Select'),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Select All (${ids.length})'),
                                  enabled: ids.isNotEmpty,
                                ),
                              ],
                              selected: {all},
                              onSelectionChanged: (values) => setState(() {
                                if (values.single) {
                                  _ids.addAll(ids);
                                } else {
                                  _ids.removeAll(ids);
                                }
                              }),
                            ),
                          ],
                        ),
                      ),
                      if (visible.isEmpty)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('No employees found')),
                          ),
                        )
                      else
                        SliverList.builder(
                          itemCount: visible.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _employeeTile(visible[i]),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: PortalColors.brand,
                      minimumSize: const Size(0, 46),
                    ),
                    onPressed: () => Navigator.pop(context, _ids),
                    child: Text('Done (${_ids.length})'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Slot {
  AdminShiftDefinition? shift;
  String work = '';
}

class _TargetMonthChip extends StatelessWidget {
  const _TargetMonthChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? PortalColors.brand : Colors.white,
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? PortalColors.brand : PortalColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : PortalColors.secondaryText,
          ),
        ),
      ),
    ),
  );
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String subtitle;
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
          constraints: const BoxConstraints(minHeight: 70),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? PortalColors.brand : Colors.white,
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x3026204A),
                      offset: Offset(0, 4),
                      blurRadius: 9,
                    ),
                  ]
                : const [],
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? PortalColors.brand : PortalColors.border,
              width: selected ? 1.25 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? Colors.white : PortalColors.brandLight,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : PortalColors.heading,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 10,
                  height: 1.15,
                  color: selected ? Colors.white70 : PortalColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: portalText(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: PortalColors.secondaryText,
      letterSpacing: 0.1,
    ),
  );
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
  final VoidCallback? onTap;
  final bool muted;
  final double trailingSize;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: PortalColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: muted || onTap == null
                      ? PortalColors.muted
                      : PortalColors.heading,
                ),
              ),
            ),
            const SizedBox(width: 4),
            if (onTap != null)
              Icon(trailing, size: trailingSize, color: PortalColors.muted),
          ],
        ),
      ),
    );
  }
}
