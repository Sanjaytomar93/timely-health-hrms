import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_overview_card.dart';

enum ShiftManagementTab { schedule, calendar, distribution }

class ShiftViewTabsAndPeriodBar extends StatelessWidget {
  const ShiftViewTabsAndPeriodBar({
    super.key,
    required this.activeTab,
    required this.onTabChanged,
    required this.periodLabel,
    required this.isMonthly,
    required this.onModeChanged,
    required this.onPrevPeriod,
    required this.onNextPeriod,
  });

  final ShiftManagementTab activeTab;
  final ValueChanged<ShiftManagementTab> onTabChanged;
  final String periodLabel;
  final bool isMonthly;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onPrevPeriod;
  final VoidCallback onNextPeriod;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ViewPillTab(
                label: 'Shift Schedule',
                selected: activeTab == ShiftManagementTab.schedule,
                onTap: () => onTabChanged(ShiftManagementTab.schedule),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _ViewPillTab(
                label: 'Shift Calendar',
                selected: activeTab == ShiftManagementTab.calendar,
                onTap: () => onTabChanged(ShiftManagementTab.calendar),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _ViewPillTab(
                label: 'Shift Distribution',
                selected: activeTab == ShiftManagementTab.distribution,
                onTap: () => onTabChanged(ShiftManagementTab.distribution),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: PortalColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: PortalColors.heading,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        periodLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PortalColors.heading,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    _ArrowBtn(
                      icon: Icons.chevron_left_rounded,
                      onTap: onPrevPeriod,
                    ),
                    _ArrowBtn(
                      icon: Icons.chevron_right_rounded,
                      onTap: onNextPeriod,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: const Color(0xFFECEDF2),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PeriodChip(
                      label: 'Weekly',
                      selected: !isMonthly,
                      onTap: () => onModeChanged(false),
                    ),
                    _PeriodChip(
                      label: 'Monthly',
                      selected: isMonthly,
                      onTap: () => onModeChanged(true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ViewPillTab extends StatelessWidget {
  const _ViewPillTab({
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
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? PortalColors.brand : const Color(0xFFECEDF2),
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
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

class _ArrowBtn extends StatelessWidget {
  const _ArrowBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(icon, size: 16, color: PortalColors.secondaryText),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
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
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? PortalColors.brand : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(
          label,
          style: portalText(
            fontSize: 10,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : PortalColors.secondaryText,
          ),
        ),
      ),
    );
  }
}

class ShiftCalendarSection extends StatelessWidget {
  const ShiftCalendarSection({
    super.key,
    required this.month,
    required this.records,
    this.isMonthly = true,
    this.selectedWeek = 1,
    this.hasMore = false,
    this.onEmployeeTap,
  });

  final DateTime month;
  final List<AdminShiftEmployeeItem> records;
  final bool isMonthly;
  final int selectedWeek;
  final bool hasMore;
  final ValueChanged<AdminShiftEmployeeItem>? onEmployeeTap;

  static const _calWeekHeaders = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  static const _wdAbbr = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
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

  static bool _hasValidWeekOff(AdminShiftEmployeeItem item) {
    if (item.weekOffMonthDays.isNotEmpty) return true;
    final lower = item.weekOffDay.trim().toLowerCase();
    if (lower.isEmpty) return false;
    return _dayNames.any((d) => lower.contains(d.substring(0, 3).toLowerCase()));
  }

  static String _cleanWorkAssignment(AdminShiftEmployeeItem item) {
    final trimmed = item.workAssignment.trim();
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    if (lower == 'not assigned' ||
        lower == 'unassigned' ||
        lower == 'none' ||
        lower == '-' ||
        lower == 'n/a') {
      return '';
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final List<int> weekDays;
    if (isMonthly) {
      weekDays = const [];
    } else {
      final start = ((selectedWeek - 1) * 7) + 1;
      final end = (selectedWeek * 7).clamp(1, daysInMonth);
      weekDays = start > daysInMonth
          ? const []
          : [for (var d = start; d <= end; d++) d];
    }

    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PortalColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isMonthly
                          ? '${_fullMonths[month.month - 1]} ${month.year}'
                          : '${_fullMonths[month.month - 1]} ${month.year} • Week $selectedWeek',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.heading,
                      ),
                    ),
                  ),
                  Text(
                    isMonthly ? '$daysInMonth days' : '${weekDays.length} days',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: PortalColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _CalendarLegendItem(
                    badge: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEA580C),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    label: 'W/O (Week Off)',
                    labelColor: const Color(0xFFEA580C),
                  ),
                  _CalendarLegendItem(
                    badge: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'H',
                              style: portalText(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                            TextSpan(
                              text: '-',
                              style: portalText(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: PortalColors.muted,
                              ),
                            ),
                            TextSpan(
                              text: 'P',
                              style: portalText(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    label: 'Shift / Work Code',
                    labelColor: PortalColors.heading,
                  ),
                  _CalendarLegendItem(
                    badge: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                    ),
                    label: 'Shift Only',
                    labelColor: const Color(0xFF15803D),
                  ),
                  _CalendarLegendItem(
                    badge: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                    ),
                    label: 'Work Code Only',
                    labelColor: const Color(0xFF2563EB),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (records.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PortalColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              'No staff matching filters',
              style: portalText(fontSize: 12, color: PortalColors.muted),
            ),
          )
        else ...[
          for (var i = 0; i < records.length; i++) ...[
            _EmployeeCalendarCard(
              item: records[i],
              month: month,
              daysInMonth: daysInMonth,
              isMonthly: isMonthly,
              weekDays: weekDays,
              today: now,
              hasValidWeekOff: _hasValidWeekOff(records[i]),
              workAssignment: _cleanWorkAssignment(records[i]),
              isOffOnDate: (d) => records[i].isWeekOffOnDate(d),
              weekHeaders: _calWeekHeaders,
              wdAbbr: _wdAbbr,
              onTap: onEmployeeTap == null
                  ? null
                  : () => onEmployeeTap!(records[i]),
            ),
            if (i < records.length - 1) const SizedBox(height: 10),
          ],
        ],
        if (hasMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PortalColors.brand,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarLegendItem extends StatelessWidget {
  const _CalendarLegendItem({
    required this.badge,
    required this.label,
    required this.labelColor,
  });

  final Widget badge;
  final String label;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 4),
        Text(
          label,
          style: portalText(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}

class _EmployeeCalendarCard extends StatelessWidget {
  const _EmployeeCalendarCard({
    required this.item,
    required this.month,
    required this.daysInMonth,
    required this.isMonthly,
    required this.weekDays,
    required this.today,
    required this.hasValidWeekOff,
    required this.workAssignment,
    required this.isOffOnDate,
    required this.weekHeaders,
    required this.wdAbbr,
    this.onTap,
  });

  final AdminShiftEmployeeItem item;
  final DateTime month;
  final int daysInMonth;
  final bool isMonthly;
  final List<int> weekDays;
  final DateTime today;
  final bool hasValidWeekOff;
  final String workAssignment;
  final bool Function(DateTime date) isOffOnDate;
  final List<String> weekHeaders;
  final List<String> wdAbbr;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final workCode = workAssignment.isNotEmpty
        ? workAssignment[0].toUpperCase()
        : '';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PortalColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: item.avatarBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.initials,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: item.avatarFg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: portalText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.heading,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 118),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: item.isAssigned
                                      ? item.shiftBadgeBg
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(999),
                                  border: item.isAssigned
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFFFDE68A),
                                        ),
                                ),
                                child: Text(
                                  item.isAssigned
                                      ? item.shiftName
                                      : 'Unassigned',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.isAssigned
                                        ? item.shiftBadgeText
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: PortalColors.muted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F0F6),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                item.employeeId,
                                style: portalText(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.secondaryText,
                                ),
                              ),
                            ),
                            if (hasValidWeekOff)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  item.weekOffDay.trim().isNotEmpty
                                      ? 'Off: ${item.weekOffDay.trim()}'
                                      : 'Off: ${item.weekOffMonthDays.length} Days',
                                  style: portalText(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFEA580C),
                                  ),
                                ),
                              ),
                            if (workAssignment.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '$workAssignment ($workCode)',
                                  style: portalText(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF2563EB),
                                  ),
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
              if (isMonthly)
                _buildMonthlyGrid(workCode)
              else
                _buildWeeklyStrip(workCode),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyGrid(String workCode) {
    final leading = DateTime(month.year, month.month, 1).weekday % 7;
    final rows = ((leading + daysInMonth) / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: Center(
                  child: Text(
                    weekHeaders[c],
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: c == 0
                          ? const Color(0xFFEF4444)
                          : PortalColors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsets.only(bottom: r < rows - 1 ? 4 : 0),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _buildMonthlyCell(
                        day: (r * 7 + c) - leading + 1,
                        workCode: workCode,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMonthlyCell({required int day, required String workCode}) {
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 38);
    }
    final date = DateTime(month.year, month.month, day);
    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    return _MobileCalendarDayTile(
      dayNumber: day,
      isSunday: date.weekday == DateTime.sunday,
      isToday: isToday,
      isOff: isOffOnDate(date),
      shiftCode: item.shiftCodeForDay(day),
      workCode: item.workCodesByDay.isNotEmpty
          ? item.workCodeForDay(day)
          : workCode,
    );
  }

  Widget _buildWeeklyStrip(String workCode) {
    if (weekDays.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No days in this week',
          textAlign: TextAlign.center,
          style: portalText(fontSize: 11, color: PortalColors.muted),
        ),
      );
    }

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: i < weekDays.length
                  ? Builder(
                      builder: (_) {
                        final day = weekDays[i];
                        final date = DateTime(month.year, month.month, day);
                        final isToday = date.year == today.year &&
                            date.month == today.month &&
                            date.day == today.day;
                        return _MobileCalendarDayTile(
                          dayNumber: day,
                          weekdayLabel: wdAbbr[(date.weekday - 1) % 7],
                          isSunday: date.weekday == DateTime.sunday,
                          isToday: isToday,
                          isOff: isOffOnDate(date),
                          shiftCode: item.shiftCodeForDay(day),
                          workCode: item.workCodesByDay.isNotEmpty
                              ? item.workCodeForDay(day)
                              : workCode,
                        );
                      },
                    )
                  : const SizedBox(height: 52),
            ),
          ),
      ],
    );
  }
}

class _MobileCalendarDayTile extends StatelessWidget {
  const _MobileCalendarDayTile({
    required this.dayNumber,
    this.weekdayLabel,
    required this.isSunday,
    required this.isToday,
    required this.isOff,
    required this.shiftCode,
    required this.workCode,
  });

  final int dayNumber;
  final String? weekdayLabel;
  final bool isSunday;
  final bool isToday;
  final bool isOff;
  final String shiftCode;
  final String workCode;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color borderColor;
    final Color dayColor;
    final Widget codeWidget;

    if (isOff) {
      bgColor = isSunday ? const Color(0xFFFEF2F2) : const Color(0xFFFFF7ED);
      borderColor =
          isSunday ? const Color(0xFFFECACA) : const Color(0xFFFED7AA);
      dayColor =
          isSunday ? const Color(0xFFEF4444) : const Color(0xFFC2410C);
      codeWidget = FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
          decoration: BoxDecoration(
            color: const Color(0xFFEA580C),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'W/O',
            maxLines: 1,
            style: portalText(
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              height: 1.05,
              color: Colors.white,
            ),
          ),
        ),
      );
    } else if (shiftCode.isNotEmpty && workCode.isNotEmpty) {
      bgColor = const Color(0xFFDCFCE7);
      borderColor = const Color(0xFFBBF7D0);
      dayColor = const Color(0xFF166534);
      codeWidget = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: shiftCode,
                style: portalText(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: const Color(0xFF15803D),
                ),
              ),
              TextSpan(
                text: '-',
                style: portalText(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                  color: PortalColors.muted,
                ),
              ),
              TextSpan(
                text: workCode,
                style: portalText(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: const Color(0xFF2563EB),
                ),
              ),
            ],
          ),
          maxLines: 1,
        ),
      );
    } else if (shiftCode.isNotEmpty) {
      bgColor = const Color(0xFFDCFCE7);
      borderColor = const Color(0xFFBBF7D0);
      dayColor = const Color(0xFF166534);
      codeWidget = Text(
        shiftCode,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: portalText(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          height: 1.05,
          color: const Color(0xFF15803D),
        ),
      );
    } else if (workCode.isNotEmpty) {
      bgColor = const Color(0xFFEFF6FF);
      borderColor = const Color(0xFFBFDBFE);
      dayColor = const Color(0xFF1D4ED8);
      codeWidget = Text(
        workCode,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: portalText(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          height: 1.05,
          color: const Color(0xFF2563EB),
        ),
      );
    } else {
      bgColor = isSunday ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC);
      borderColor = isSunday
          ? const Color(0xFFFECACA)
          : const Color(0xFFE2E8F0);
      dayColor = isSunday
          ? const Color(0xFFEF4444)
          : const Color(0xFF64748B);
      codeWidget = Text(
        '-',
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          height: 1.0,
          color: const Color(0xFF94A3B8),
        ),
      );
    }

    return Container(
      height: weekdayLabel != null ? 52 : 38,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isToday ? PortalColors.brand : borderColor,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (weekdayLabel != null)
            Text(
              weekdayLabel!,
              maxLines: 1,
              style: portalText(
                fontSize: 7.5,
                fontWeight: FontWeight.w700,
                height: 1.05,
                color: isSunday
                    ? const Color(0xFFEF4444)
                    : (isOff ? const Color(0xFFEA580C) : PortalColors.muted),
              ),
            ),
          Text(
            '$dayNumber',
            maxLines: 1,
            style: portalText(
              fontSize: weekdayLabel != null ? 10.5 : 9,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: dayColor,
            ),
          ),
          const SizedBox(height: 1.5),
          codeWidget,
        ],
      ),
    );
  }
}

class ShiftDistributionSection extends StatelessWidget {
  const ShiftDistributionSection({
    super.key,
    required this.records,
  });

  final List<AdminShiftEmployeeItem> records;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<AdminShiftEmployeeItem>>{};
    for (final r in records) {
      final key = r.isAssigned ? r.shiftName : 'Unassigned';
      grouped.putIfAbsent(key, () => []).add(r);
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final total = records.isEmpty ? 1 : records.length;
    final palette = ShiftOverviewCard.buildSlices(records);

    if (entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PortalColors.border),
        ),
        alignment: Alignment.center,
        child: Text(
          'No shift distribution records found',
          style: portalText(fontSize: 13, color: PortalColors.muted),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (_) {
              final entry = entries[i];
              final pct = ((entry.value.length / total) * 100).round();
              final first = entry.value.first;
              final barColor = i < palette.length
                  ? palette[i].color
                  : PortalColors.brand;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PortalColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: barColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.key,
                            style: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: PortalColors.heading,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.value.length} Staff ($pct%)',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: PortalColors.heading,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      first.timeRange,
                      style: portalText(
                        fontSize: 11.5,
                        color: PortalColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (entry.value.length / total).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final emp in entry.value.take(6))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F5F8),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              emp.name,
                              style: portalText(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: PortalColors.secondaryText,
                              ),
                            ),
                          ),
                        if (entry.value.length > 6)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: PortalColors.brandTint,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '+${entry.value.length - 6} more',
                              style: portalText(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: PortalColors.brand,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
