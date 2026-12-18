import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/attendance/presentation/models/attendance_record_ui_model.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/dashboard_card.dart';

class AttendanceStatsRow extends StatelessWidget {
  const AttendanceStatsRow({super.key, required this.stats});

  final AttendanceStatsUiModel stats;

  @override
  Widget build(BuildContext context) {
    final tiles = <_StatTileData>[
      _StatTileData(
        icon: Icons.calendar_month_rounded,
        label: 'Total Working Day',
        value: '${stats.totalWorkingDays}',
        caption: 'Days in month',
        color: const Color(0xFF3B82F6),
      ),
      _StatTileData(
        icon: Icons.check_rounded,
        label: 'Full Days',
        value: '${stats.fullDays}',
        caption: 'Shift hours full',
        color: const Color(0xFF22C55E),
      ),
      _StatTileData(
        icon: Icons.schedule_rounded,
        label: 'Half Days',
        value: '${stats.halfDays}',
        caption: 'Shift hours half',
        color: const Color(0xFFEAB308),
      ),
      _StatTileData(
        icon: Icons.access_time_rounded,
        label: 'Single Punch',
        value: '${stats.singlePunch}',
        caption: 'Missing punch out',
        color: const Color(0xFFF97316),
      ),
      _StatTileData(
        icon: Icons.close_rounded,
        label: 'Absent',
        value: '${stats.absent}',
        caption: 'Not marked',
        color: const Color(0xFFEF4444),
      ),
      _StatTileData(
        icon: Icons.event_available_rounded,
        label: 'Comp Off',
        value: '${stats.compOff}',
        caption: 'Earned',
        color: const Color(0xFF6366F1),
      ),
      _StatTileData(
        icon: Icons.timer_outlined,
        label: 'OT Hours',
        value: stats.otHoursLabel,
        caption: _otCaption(stats.otHours),
        color: const Color(0xFF14B8A6),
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
          _StatTile(data: tiles.first, wide: true),
          const SizedBox(height: 8),
          for (var row = 1; row < tiles.length; row += 3) ...[
            if (row > 1) const SizedBox(height: 8),
            Row(
              children: [
                for (var i = row; i < row + 3; i++) ...[
                  if (i > row) const SizedBox(width: 8),
                  Expanded(
                    child: i < tiles.length
                        ? _StatTile(data: tiles[i])
                        : const SizedBox.shrink(),
                  ),
                ],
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

class _StatTileData {
  const _StatTileData({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color color;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.data, this.wide = false});

  final _StatTileData data;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final iconSize = wide ? 34.0 : 26.0;
    final labelSize = wide ? 12.0 : 10.0;
    final valueSize = wide ? 22.0 : 16.0;
    final captionSize = wide ? 11.0 : 10.0;

    return Container(
      height: wide ? 64 : 60,
      padding: EdgeInsets.fromLTRB(wide ? 12 : 7, 8, wide ? 12 : 7, 8),
      decoration: BoxDecoration(
        color: wide ? data.color.withValues(alpha: 0.08) : PortalColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: wide
              ? data.color.withValues(alpha: 0.22)
              : PortalColors.border,
        ),
      ),
      child: Row(
        children: [
          if (wide) ...[
            Container(
              width: 3,
              height: 36,
              decoration: BoxDecoration(
                color: data.color,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              color: data.color,
              borderRadius: BorderRadius.circular(wide ? 10 : 8),
            ),
            child: Icon(
              data.icon,
              size: wide ? 18 : 14,
              color: Colors.white,
            ),
          ),
          SizedBox(width: wide ? 10 : 6),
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
                          data.label.toUpperCase(),
                          maxLines: 1,
                          style: portalText(
                            fontSize: labelSize,
                            fontWeight: FontWeight.w700,
                            color: wide ? data.color : PortalColors.muted,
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
                        data.value,
                        maxLines: 1,
                        style: portalText(
                          fontSize: valueSize,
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
                    data.caption,
                    maxLines: 1,
                    style: portalText(
                      fontSize: captionSize,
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
