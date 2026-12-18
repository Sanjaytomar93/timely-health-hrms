import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

const List<String> _regMonthsShort = [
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

const List<String> _regMonthsFull = [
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

const List<String> _regWeekdaysFull = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Formats a [DateTime] for mobile display, e.g. `16 Dec 2026`.
String formatOpRegistrationDate(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mmm = _regMonthsShort[date.month - 1];
  return '$dd $mmm ${date.year}';
}

/// Formats a [TimeOfDay] in 12-hour mobile clock format, e.g. `10:07 AM`.
String formatOpRegistrationTime(TimeOfDay time) {
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final hh = hour12.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hh:$mm $period';
}

/// Mobile-first Registration Date & Time card shown above Customer Details
/// in Walk-in OP Add/Edit Customer.
class OpRegistrationDateTimeCard extends StatelessWidget {
  const OpRegistrationDateTimeCard({
    super.key,
    required this.date,
    required this.time,
    required this.onPickDate,
    required this.onPickTime,
    this.onResetNow,
    this.locked = false,
  });

  final DateTime date;
  final TimeOfDay time;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback? onResetNow;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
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
                  Icons.event_note_rounded,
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
                      'Registration Date & Time',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                    Text(
                      locked
                          ? 'Recorded registration timestamp'
                          : 'Tap date or time to update',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              if (!locked && onResetNow != null)
                Material(
                  color: OpColors.primaryTint,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: onResetNow,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: OpColors.primary.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.restart_alt_rounded,
                            size: 13,
                            color: OpColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Now',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: OpColors.primary,
                            ),
                          ),
                        ],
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
                flex: 11,
                child: _SelectorColumn(
                  label: 'Date',
                  value: formatOpRegistrationDate(date),
                  icon: Icons.calendar_month_rounded,
                  locked: locked,
                  onTap: onPickDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 10,
                child: _SelectorColumn(
                  label: 'Time',
                  value: formatOpRegistrationTime(time),
                  icon: Icons.access_time_rounded,
                  locked: locked,
                  onTap: onPickTime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectorColumn extends StatelessWidget {
  const _SelectorColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.locked,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5, left: 1),
          child: Text(
            label,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF64748B),
            ),
          ),
        ),
        Material(
          color: locked ? const Color(0xFFF1F5F9) : const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: locked ? null : onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: locked
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFE6E8F0),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE7E9F2)),
                    ),
                    child: Icon(
                      icon,
                      size: 15,
                      color: locked
                          ? const Color(0xFF94A3B8)
                          : OpColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: locked
                              ? const Color(0xFF64748B)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  if (!locked) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 17,
                      color: Color(0xFF94A3B8),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens a modern mobile bottom-sheet calendar picker for registration date.
Future<DateTime?> showOpRegistrationDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    builder: (_) => _OpRegistrationDatePickerSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _OpRegistrationDatePickerSheet extends StatefulWidget {
  const _OpRegistrationDatePickerSheet({
    required this.initialDate,
    this.firstDate,
    this.lastDate,
  });

  final DateTime initialDate;
  final DateTime? firstDate;
  final DateTime? lastDate;

  @override
  State<_OpRegistrationDatePickerSheet> createState() =>
      _OpRegistrationDatePickerSheetState();
}

class _OpRegistrationDatePickerSheetState
    extends State<_OpRegistrationDatePickerSheet> {
  static const _weekLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  late DateTime _firstDate;
  late DateTime _lastDate;
  late DateTime _selected;
  late DateTime _viewMonth;
  bool _pickingMonthYear = false;
  late int _pickerYear;

  @override
  void initState() {
    super.initState();
    final now = _dateOnly(DateTime.now());
    _firstDate = _dateOnly(widget.firstDate ?? DateTime(2020, 1, 1));
    _lastDate = _dateOnly(
      widget.lastDate ?? now.add(const Duration(days: 365)),
    );
    var init = _dateOnly(widget.initialDate);
    if (init.isBefore(_firstDate)) init = _firstDate;
    if (init.isAfter(_lastDate)) init = _lastDate;
    _selected = init;
    _viewMonth = DateTime(_selected.year, _selected.month);
    _pickerYear = _selected.year;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isAllowed(DateTime d) {
    final x = _dateOnly(d);
    return !x.isBefore(_firstDate) && !x.isAfter(_lastDate);
  }

  bool get _canGoPrevMonth {
    final prev = DateTime(_viewMonth.year, _viewMonth.month - 1);
    final firstMonth = DateTime(_firstDate.year, _firstDate.month);
    return !prev.isBefore(firstMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_viewMonth.year, _viewMonth.month + 1);
    final lastMonth = DateTime(_lastDate.year, _lastDate.month);
    return !next.isAfter(lastMonth);
  }

  String _relativeLabel(DateTime d) {
    final today = _dateOnly(DateTime.now());
    final diff = today.difference(_dateOnly(d)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff == -1) return 'Tomorrow';
    if (diff > 1 && diff <= 30) return '$diff days ago';
    if (diff < -1 && diff >= -30) return 'In ${-diff} days';
    return _regMonthsFull[d.month - 1];
  }

  String _fullDateLabel(DateTime d) {
    final wd = _regWeekdaysFull[d.weekday - 1];
    return '$wd, ${formatOpRegistrationDate(d)}';
  }

  void _jumpToDate(DateTime d) {
    final target = _dateOnly(d);
    if (!_isAllowed(target)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selected = target;
      _viewMonth = DateTime(target.year, target.month);
      _pickerYear = target.year;
      _pickingMonthYear = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = _dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));

    final daysInMonth =
        DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_viewMonth.year, _viewMonth.month, 1).weekday % 7;
    final cells = <DateTime?>[
      ...List<DateTime?>.filled(firstWeekday, null),
      ...List.generate(
        daysInMonth,
        (i) => DateTime(_viewMonth.year, _viewMonth.month, i + 1),
      ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final maxH = MediaQuery.sizeOf(context).height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: OpColors.heroGradient,
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Registration Date',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: OpColors.heading,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Select customer walk-in date',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: OpColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: const Color(0xFFF1F5F9),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: OpColors.primaryTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: OpColors.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SELECTED DATE',
                            style: portalText(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: OpColors.primary.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _fullDateLabel(_selected),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: OpColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: OpColors.primary.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Text(
                        _relativeLabel(_selected),
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: OpColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickChip(
                      label: 'Today',
                      selected: _selected == today,
                      enabled: _isAllowed(today),
                      onTap: () => _jumpToDate(today),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickChip(
                      label: 'Yesterday',
                      selected: _selected == yesterday,
                      enabled: _isAllowed(yesterday),
                      onTap: () => _jumpToDate(yesterday),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickChip(
                      label: '2 Days Ago',
                      selected: _selected == twoDaysAgo,
                      enabled: _isAllowed(twoDaysAgo),
                      onTap: () => _jumpToDate(twoDaysAgo),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    if (!_pickingMonthYear) ...[
                      Row(
                        children: [
                          _NavArrowButton(
                            icon: Icons.chevron_left_rounded,
                            enabled: _canGoPrevMonth,
                            onTap: () => setState(() {
                              _viewMonth = DateTime(
                                _viewMonth.year,
                                _viewMonth.month - 1,
                              );
                            }),
                          ),
                          Expanded(
                            child: Center(
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => setState(() {
                                    _pickerYear = _viewMonth.year;
                                    _pickingMonthYear = true;
                                  }),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${_regMonthsFull[_viewMonth.month - 1]} ${_viewMonth.year}',
                                          style: portalText(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: OpColors.heading,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.arrow_drop_down_rounded,
                                          size: 18,
                                          color: OpColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _NavArrowButton(
                            icon: Icons.chevron_right_rounded,
                            enabled: _canGoNextMonth,
                            onTap: () => setState(() {
                              _viewMonth = DateTime(
                                _viewMonth.year,
                                _viewMonth.month + 1,
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (var i = 0; i < _weekLabels.length; i++)
                            Expanded(
                              child: Center(
                                child: Text(
                                  _weekLabels[i],
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: i == 0
                                        ? const Color(0xFFE11D48)
                                            .withValues(alpha: 0.75)
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cells.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 4,
                          crossAxisSpacing: 4,
                        ),
                        itemBuilder: (_, idx) {
                          final day = cells[idx];
                          if (day == null) return const SizedBox.shrink();

                          final isSelected = _dateOnly(day) == _selected;
                          final isToday = _dateOnly(day) == today;
                          final allowed = _isAllowed(day);

                          return GestureDetector(
                            onTap: allowed
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selected = _dateOnly(day));
                                  }
                                : null,
                            behavior: HitTestBehavior.opaque,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: OpColors.heroGradient,
                                      )
                                    : null,
                                color: isSelected
                                    ? null
                                    : (isToday
                                        ? OpColors.primaryTint
                                        : Colors.transparent),
                                borderRadius: BorderRadius.circular(12),
                                border: isToday && !isSelected
                                    ? Border.all(
                                        color: OpColors.primary
                                            .withValues(alpha: 0.4),
                                        width: 1.3,
                                      )
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: OpColors.primary
                                              .withValues(alpha: 0.28),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${day.day}',
                                    style: portalText(
                                      fontSize: 13,
                                      fontWeight: isSelected || isToday
                                          ? FontWeight.w800
                                          : FontWeight.w700,
                                      color: !allowed
                                          ? const Color(0xFFCBD5E1)
                                          : (isSelected
                                              ? Colors.white
                                              : (isToday
                                                  ? OpColors.primary
                                                  : OpColors.heading)),
                                    ),
                                  ),
                                  if (isToday && !isSelected)
                                    Container(
                                      width: 4,
                                      height: 4,
                                      margin: const EdgeInsets.only(top: 1),
                                      decoration: const BoxDecoration(
                                        color: OpColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ] else ...[
                      Row(
                        children: [
                          _NavArrowButton(
                            icon: Icons.chevron_left_rounded,
                            enabled: _pickerYear > _firstDate.year,
                            onTap: () => setState(() => _pickerYear--),
                          ),
                          Expanded(
                            child: Center(
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => setState(
                                    () => _pickingMonthYear = false,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$_pickerYear',
                                          style: portalText(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: OpColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.arrow_drop_up_rounded,
                                          size: 18,
                                          color: OpColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _NavArrowButton(
                            icon: Icons.chevron_right_rounded,
                            enabled: _pickerYear < _lastDate.year,
                            onTap: () => setState(() => _pickerYear++),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 12,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.3,
                        ),
                        itemBuilder: (_, idx) {
                          final month = idx + 1;
                          final candidate = DateTime(_pickerYear, month);
                          final firstM =
                              DateTime(_firstDate.year, _firstDate.month);
                          final lastM =
                              DateTime(_lastDate.year, _lastDate.month);
                          final allowed = !candidate.isBefore(firstM) &&
                              !candidate.isAfter(lastM);
                          final isView = _viewMonth.year == _pickerYear &&
                              _viewMonth.month == month;
                          return Material(
                            color: isView ? OpColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: allowed
                                  ? () => setState(() {
                                        _viewMonth = candidate;
                                        _pickingMonthYear = false;
                                      })
                                  : null,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isView
                                        ? OpColors.primary
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _regMonthsShort[idx],
                                  style: portalText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: !allowed
                                        ? const Color(0xFFCBD5E1)
                                        : (isView
                                            ? Colors.white
                                            : OpColors.heading),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(_selected),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        'Confirm Date',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OpColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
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
}

/// Opens a modern mobile wheel + quick-adjust bottom-sheet time picker.
Future<TimeOfDay?> showOpRegistrationTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    builder: (_) => _OpRegistrationTimePickerSheet(initialTime: initialTime),
  );
}

class _OpRegistrationTimePickerSheet extends StatefulWidget {
  const _OpRegistrationTimePickerSheet({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_OpRegistrationTimePickerSheet> createState() =>
      _OpRegistrationTimePickerSheetState();
}

class _OpRegistrationTimePickerSheetState
    extends State<_OpRegistrationTimePickerSheet> {
  static const double _itemExtent = 46;

  late int _hour12; // 1..12
  late int _minute; // 0..59
  late bool _isPm;
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minCtrl;
  bool _suppressWheel = false;
  int _animToken = 0;

  @override
  void initState() {
    super.initState();
    _syncFromTimeOfDay(widget.initialTime);
    _hourCtrl = FixedExtentScrollController(initialItem: _hour12 - 1);
    _minCtrl = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minCtrl.dispose();
    super.dispose();
  }

  void _syncFromTimeOfDay(TimeOfDay t) {
    _isPm = t.period == DayPeriod.pm;
    _hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    _minute = t.minute;
  }

  TimeOfDay get _currentTime {
    final h24 = _isPm
        ? (_hour12 == 12 ? 12 : _hour12 + 12)
        : (_hour12 == 12 ? 0 : _hour12);
    return TimeOfDay(hour: h24, minute: _minute);
  }

  int _nearestLoopIndex(
    FixedExtentScrollController ctrl,
    int target,
    int mod,
  ) {
    if (!ctrl.hasClients) return target;
    final current = ctrl.selectedItem;
    final currentMod = ((current % mod) + mod) % mod;
    var diff = target - currentMod;
    if (diff > mod / 2) diff -= mod;
    if (diff < -mod / 2) diff += mod;
    return current + diff;
  }

  Future<void> _animateToTime(TimeOfDay target) async {
    HapticFeedback.selectionClick();
    final token = ++_animToken;
    _suppressWheel = true;
    setState(() => _syncFromTimeOfDay(target));

    final hourIdx = _nearestLoopIndex(_hourCtrl, _hour12 - 1, 12);
    final minIdx = _nearestLoopIndex(_minCtrl, _minute, 60);

    await Future.wait([
      if (_hourCtrl.hasClients)
        _hourCtrl.animateToItem(
          hourIdx,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        ),
      if (_minCtrl.hasClients)
        _minCtrl.animateToItem(
          minIdx,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        ),
    ]);
    if (mounted && token == _animToken) {
      _suppressWheel = false;
    }
  }

  void _shiftMinutes(int delta) {
    final cur = _currentTime;
    final total = ((cur.hour * 60 + cur.minute + delta) % (24 * 60) + 24 * 60) %
        (24 * 60);
    _animateToTime(TimeOfDay(hour: total ~/ 60, minute: total % 60));
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    final formatted = formatOpRegistrationTime(_currentTime);

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: OpColors.heroGradient,
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Registration Time',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: OpColors.heading,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Scroll wheel or use quick adjust',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: OpColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: const Color(0xFFF1F5F9),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: OpColors.primaryTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: OpColors.primary.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SELECTED TIME',
                            style: portalText(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: OpColors.primary.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatted,
                            style: portalText(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: OpColors.primary,
                              height: 1.1,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => _animateToTime(TimeOfDay.now()),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: OpColors.primary.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.my_location_rounded,
                                size: 14,
                                color: OpColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Set Now',
                                style: portalText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: OpColors.primary,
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
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 6,
                          child: Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Text(
                                    'HOUR',
                                    style: portalText(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    'MIN',
                                    style: portalText(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 3,
                          child: Center(
                            child: Text(
                              'PERIOD',
                              style: portalText(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 184,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  height: _itemExtent,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: OpColors.primary
                                          .withValues(alpha: 0.26),
                                      width: 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: OpColors.primary
                                            .withValues(alpha: 0.08),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ListWheelScrollView.useDelegate(
                                        controller: _hourCtrl,
                                        itemExtent: _itemExtent,
                                        diameterRatio: 1.45,
                                        magnification: 1.12,
                                        useMagnifier: true,
                                        overAndUnderCenterOpacity: 0.34,
                                        physics:
                                            const FixedExtentScrollPhysics(),
                                        onSelectedItemChanged: (idx) {
                                          if (_suppressWheel) return;
                                          final normalized =
                                              ((idx % 12) + 12) % 12;
                                          final nextHour = normalized + 1;
                                          if (nextHour == _hour12) return;
                                          HapticFeedback.selectionClick();
                                          setState(() => _hour12 = nextHour);
                                        },
                                        childDelegate:
                                            ListWheelChildLoopingListDelegate(
                                          children: List.generate(12, (i) {
                                            final val = i + 1;
                                            final active = val == _hour12;
                                            return Center(
                                              child: Text(
                                                val.toString().padLeft(2, '0'),
                                                style: portalText(
                                                  fontSize: 22,
                                                  fontWeight: active
                                                      ? FontWeight.w900
                                                      : FontWeight.w600,
                                                  color: active
                                                      ? OpColors.primary
                                                      : const Color(0xFF64748B),
                                                ).copyWith(
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 14,
                                      child: Center(
                                        child: Text(
                                          ':',
                                          style: portalText(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            color: OpColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: ListWheelScrollView.useDelegate(
                                        controller: _minCtrl,
                                        itemExtent: _itemExtent,
                                        diameterRatio: 1.45,
                                        magnification: 1.12,
                                        useMagnifier: true,
                                        overAndUnderCenterOpacity: 0.34,
                                        physics:
                                            const FixedExtentScrollPhysics(),
                                        onSelectedItemChanged: (idx) {
                                          if (_suppressWheel) return;
                                          final normalized =
                                              ((idx % 60) + 60) % 60;
                                          if (normalized == _minute) return;
                                          HapticFeedback.selectionClick();
                                          setState(() => _minute = normalized);
                                        },
                                        childDelegate:
                                            ListWheelChildLoopingListDelegate(
                                          children: List.generate(60, (i) {
                                            final active = i == _minute;
                                            return Center(
                                              child: Text(
                                                i.toString().padLeft(2, '0'),
                                                style: portalText(
                                                  fontSize: 22,
                                                  fontWeight: active
                                                      ? FontWeight.w900
                                                      : FontWeight.w600,
                                                  color: active
                                                      ? OpColors.primary
                                                      : const Color(0xFF64748B),
                                                ).copyWith(
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 3,
                            child: Center(
                              child: Container(
                                height: 108,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: _PeriodOption(
                                        label: 'AM',
                                        selected: !_isPm,
                                        onTap: () {
                                          if (!_isPm) return;
                                          HapticFeedback.selectionClick();
                                          setState(() => _isPm = false);
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Expanded(
                                      child: _PeriodOption(
                                        label: 'PM',
                                        selected: _isPm,
                                        onTap: () {
                                          if (_isPm) return;
                                          HapticFeedback.selectionClick();
                                          setState(() => _isPm = true);
                                        },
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
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickChip(
                      label: '-30m',
                      selected: false,
                      enabled: true,
                      onTap: () => _shiftMinutes(-30),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickChip(
                      label: '-15m',
                      selected: false,
                      enabled: true,
                      onTap: () => _shiftMinutes(-15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickChip(
                      label: '+15m',
                      selected: false,
                      enabled: true,
                      onTap: () => _shiftMinutes(15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickChip(
                      label: '+30m',
                      selected: false,
                      enabled: true,
                      onTap: () => _shiftMinutes(30),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(_currentTime),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        'Confirm Time',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OpColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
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
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: OpColors.heroGradient,
                )
              : null,
          color: selected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: OpColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: portalText(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: selected ? OpColors.primary : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? OpColors.primary
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavArrowButton extends StatelessWidget {
  const _NavArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? Colors.white : const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Icon(
            icon,
            size: 20,
            color: enabled ? OpColors.heading : const Color(0xFFCBD5E1),
          ),
        ),
      ),
    );
  }
}
