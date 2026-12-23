import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_stat_card.dart';
import 'package:timelay_health/features/attendance/presentation/models/attendance_record_ui_model.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/dashboard_card.dart';

class AttendanceStatsRow extends StatelessWidget {
  const AttendanceStatsRow({super.key, required this.stats});

  final AttendanceStatsUiModel stats;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      PortalStatCard(
        icon: Icons.check_rounded,
        label: 'Full Days',
        value: '${stats.fullDays}',
        caption: 'Shift hours full',
        color: const Color(0xFF00684C),
      ),
      PortalStatCard(
        icon: Icons.schedule_rounded,
        label: 'Half Days',
        value: '${stats.halfDays}',
        caption: 'Shift hours half',
        color: const Color(0xFFA66505),
      ),
      PortalStatCard(
        icon: Icons.access_time_rounded,
        label: 'Single Punch',
        value: '${stats.singlePunch}',
        caption: 'Missing punch out',
        color: const Color(0xFFBD4B08),
      ),
      PortalStatCard(
        icon: Icons.close_rounded,
        label: 'Absent',
        value: '${stats.absent}',
        caption: 'Not marked',
        color: const Color(0xFFBE123C),
      ),
      PortalStatCard(
        icon: Icons.event_available_rounded,
        label: 'Comp Off',
        value: '${stats.compOff}',
        caption: 'Earned',
        color: const Color(0xFF6541C4),
      ),
      PortalStatCard(
        icon: Icons.timer_outlined,
        label: 'OT Hours',
        value: stats.otHoursLabel,
        caption: _otCaption(stats.otHours),
        color: const Color(0xFF08776E),
      ),
    ];

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashboardCardHeader(
            icon: Icons.insights_rounded,
            color: PortalColors.brand,
            title: 'Attendance Overview',
            subtitle: 'Your all-time attendance summary',
          ),
          const SizedBox(height: 12),
          _TotalWorkingDayCard(days: stats.totalWorkingDays),
          for (var row = 0; row < tiles.length; row += 3) ...[
            const SizedBox(height: 8),
            Row(
              spacing: 8,
              children: [
                for (final tile in tiles.skip(row).take(3)) Expanded(child: tile),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _otCaption(double hours) {
    if (hours <= 0) return '0 min';
    final whole = hours.floor();
    final mins = ((hours - whole) * 60).round();
    if (whole <= 0) return '+$mins min';
    final hrs = hours == hours.roundToDouble()
        ? '$whole'
        : hours.toStringAsFixed(1);
    if (mins <= 0) return '+$hrs hrs';
    return '+$mins min + $hrs hrs';
  }
}

class _TotalWorkingDayCard extends StatelessWidget {
  const _TotalWorkingDayCard({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF3B82F6);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.calendar_month_rounded, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'TOTAL WORKING DAY',
                          maxLines: 1,
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color,
                            letterSpacing: 0.2,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$days',
                        maxLines: 1,
                        style: portalText(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Days in month',
                    maxLines: 1,
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: PortalColors.muted,
                      height: 1.15,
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
