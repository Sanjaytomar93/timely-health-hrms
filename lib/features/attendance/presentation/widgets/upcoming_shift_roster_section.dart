import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/attendance/presentation/models/shift_ui_model.dart';

class UpcomingShiftRosterSection extends StatelessWidget {
  const UpcomingShiftRosterSection({super.key, required this.roster});

  final ShiftRosterUiModel roster;

  @override
  Widget build(BuildContext context) {
    if (roster.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: PortalColors.brandTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  'assets/icons/check_in/ic_calendar.svg',
                  width: 14,
                  height: 14,
                  colorFilter: const ColorFilter.mode(
                    PortalColors.brand,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Week-Wise Shift Roster',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF000000),
                    height: 16 / 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Automatically switches each week (Current: Week ${roster.currentWeek})',
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: PortalColors.muted,
              height: 15 / 12.5,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < roster.weeks.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _WeekCard(data: roster.weeks[i]),
          ],
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.data});

  final ShiftWeekUiModel data;

  @override
  Widget build(BuildContext context) {
    final active = data.isActive;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFF6F4FC) : PortalColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? const Color(0xFFD4CDEF) : PortalColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: active ? 0.08 : 0.03),
            blurRadius: active ? 14 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: PortalColors.brandGradient,
                    )
                  : null,
              color: active ? null : PortalColors.brandTint,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              'W${data.week}',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : PortalColors.brand,
                height: 16 / 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Week ${data.week}',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.brandLight,
                    height: 13 / 11,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Shift ${data.week} — ${data.shiftName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                    height: 15 / 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: active ? PortalColors.brandLight : PortalColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data.timeRange,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: PortalColors.muted,
                          height: 13 / 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (active) ...[
            const SizedBox(width: 8),
            Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PortalColors.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Active',
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 12 / 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
