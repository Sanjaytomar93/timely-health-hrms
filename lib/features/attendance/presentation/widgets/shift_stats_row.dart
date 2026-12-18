import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/attendance/presentation/models/shift_ui_model.dart';

class ShiftStatsRow extends StatelessWidget {
  const ShiftStatsRow({super.key, required this.stats});

  final ShiftStatsUiModel stats;

  @override
  Widget build(BuildContext context) {
    final cards = <_ShiftStatData>[
      _ShiftStatData(
        title: 'Total Shifts',
        value: '${stats.totalShifts}',
        subtitle: 'listed',
        icon: Icons.calendar_today_outlined,
        iconColor: const Color(0xFF5B6CFF),
        iconBg: const Color(0xFFEEF1FF),
      ),
      _ShiftStatData(
        title: 'Ongoing',
        value: '${stats.ongoing}',
        subtitle: 'right now',
        icon: Icons.schedule_rounded,
        iconColor: const Color(0xFF1FA971),
        iconBg: const Color(0xFFE7F8F0),
      ),
      _ShiftStatData(
        title: 'Upcoming',
        value: '${stats.upcoming}',
        subtitle: 'next',
        icon: Icons.calendar_month_outlined,
        iconColor: const Color(0xFFD4A017),
        iconBg: const Color(0xFFFFF6DE),
      ),
      _ShiftStatData(
        title: 'Scheduled',
        value: '${stats.scheduled}',
        subtitle: 'changes',
        icon: Icons.check_circle_outline_rounded,
        iconColor: const Color(0xFFD4A017),
        iconBg: const Color(0xFFFFF6DE),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          for (var i = 0; i < cards.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _ShiftStatCard(data: cards[i])),
                  const SizedBox(width: 8),
                  Expanded(
                    child: i + 1 < cards.length
                        ? _ShiftStatCard(data: cards[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShiftStatData {
  const _ShiftStatData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
}

class _ShiftStatCard extends StatelessWidget {
  const _ShiftStatCard({required this.data});

  final _ShiftStatData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  data.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.muted,
                    letterSpacing: 0.3,
                    height: 12 / 9.5,
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: data.iconBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Icon(data.icon, size: 13, color: data.iconColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            data.value,
            style: portalText(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
              height: 26 / 22,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            data.subtitle,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: PortalColors.muted,
              height: 13 / 11,
            ),
          ),
        ],
      ),
    );
  }
}
