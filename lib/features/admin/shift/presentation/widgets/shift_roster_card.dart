import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

class ShiftRosterCard extends StatelessWidget {
  const ShiftRosterCard({
    super.key,
    required this.item,
    required this.onEditTap,
    required this.onMoreTap,
  });

  final AdminShiftEmployeeItem item;
  final VoidCallback onEditTap;
  final VoidCallback onMoreTap;

  (Color bg, Color fg, IconData icon) _workStyle(String work) {
    final lower = work.trim().toLowerCase();
    if (lower.isEmpty) {
      return (
        const Color(0xFFF1F5F9),
        const Color(0xFF64748B),
        Icons.domain_disabled_outlined,
      );
    }
    if (lower.contains('pharmacy')) {
      return (
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
        Icons.local_pharmacy_outlined,
      );
    }
    if (lower.contains('reception') || lower.contains('opd')) {
      return (
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
        Icons.storefront_outlined,
      );
    }
    if (lower.contains('lab')) {
      return (
        const Color(0xFFE0F2FE),
        const Color(0xFF0369A1),
        Icons.science_outlined,
      );
    }
    return (
      const Color(0xFFE0E7FF),
      const Color(0xFF3730A3),
      Icons.place_outlined,
    );
  }

  IconData _shiftIcon(String name, bool isBrake) {
    final lower = name.toLowerCase();
    if (isBrake || lower.contains('brake') || lower.contains('split')) {
      return Icons.timelapse_rounded;
    }
    if (lower.contains('afternoon')) {
      return Icons.wb_twilight_rounded;
    }
    if (lower.contains('evening') || lower.contains('night')) {
      return Icons.nights_stay_outlined;
    }
    return Icons.wb_sunny_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final work = item.workAssignment.trim();
    final workStyle = _workStyle(work);
    final hasWeekOff = item.weekOffDay.trim().isNotEmpty;
    final hasValidTime = item.isAssigned &&
        item.timeRange.trim().isNotEmpty &&
        item.timeRange.trim() != '-' &&
        item.timeRange.trim().toLowerCase() != 'not assigned';

    final Color statusBg;
    final Color statusFg;
    final Color statusDot;
    final String statusLabel;
    if (!item.isLive) {
      statusBg = const Color(0xFFFEE2E2);
      statusFg = const Color(0xFF991B1B);
      statusDot = const Color(0xFFDC2626);
      statusLabel = 'Inactive';
    } else if (!item.isAssigned) {
      statusBg = const Color(0xFFFEF3C7);
      statusFg = const Color(0xFFB45309);
      statusDot = const Color(0xFFF59E0B);
      statusLabel = 'Unassigned';
    } else {
      statusBg = const Color(0xFFD1FAE5);
      statusFg = const Color(0xFF065F46);
      statusDot = const Color(0xFF059669);
      statusLabel = 'Active';
    }

    final String footerText;
    if (!item.isAssigned) {
      footerText = 'Unassigned';
    } else if (item.assignedPeriodLabel.isNotEmpty) {
      footerText = 'Assigned for ${item.assignedPeriodLabel}';
    } else {
      footerText = 'Shift Assigned';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 5,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.avatarBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  item.initials,
                  style: portalText(
                    fontSize: 12,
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
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (item.employeeId.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.employeeId,
                              style: portalText(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: PortalColors.secondaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Expanded(
                          child: Text(
                            '• ${item.department} • ${item.designation}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 10.5,
                              color: PortalColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: statusDot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: statusFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _AttributePill(
                  bg: workStyle.$1,
                  fg: workStyle.$2,
                  icon: work.isEmpty ? null : workStyle.$3,
                  label: work.isEmpty ? 'Not Assigned' : work,
                  extraBadge: item.extraAssignmentsCount > 0
                      ? '+${item.extraAssignmentsCount}'
                      : null,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _AttributePill(
                  bg: item.isAssigned
                      ? item.shiftBadgeBg
                      : const Color(0xFFFEF3C7),
                  fg: item.isAssigned
                      ? item.shiftBadgeText
                      : const Color(0xFFB45309),
                  icon: item.isAssigned
                      ? _shiftIcon(item.shiftName, item.isBrakeShift)
                      : Icons.schedule_outlined,
                  label: item.isAssigned ? item.shiftName : 'Unassigned',
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _AttributePill(
                  bg: hasWeekOff
                      ? const Color(0xFFEDE9FE)
                      : const Color(0xFFF1F5F9),
                  fg: hasWeekOff
                      ? const Color(0xFF6D28D9)
                      : const Color(0xFF64748B),
                  label:
                      hasWeekOff ? 'Off: ${item.weekOffDay}' : 'Off: Not set',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F8),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFECEEF4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 13.5,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Text(
                  'Shift Timing',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasValidTime ? item.timeRange : 'Not assigned',
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: hasValidTime
                          ? PortalColors.heading
                          : PortalColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: item.isAssigned
                      ? const Color(0xFF059669)
                      : const Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  footerText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 10,
                    fontWeight:
                        item.isAssigned ? FontWeight.w500 : FontWeight.w700,
                    color: item.isAssigned
                        ? PortalColors.muted
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(7),
                child: InkWell(
                  onTap: onEditTap,
                  borderRadius: BorderRadius.circular(7),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4.5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 12,
                          color: PortalColors.heading,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Edit',
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: PortalColors.heading,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Material(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(7),
                child: InkWell(
                  onTap: onMoreTap,
                  borderRadius: BorderRadius.circular(7),
                  child: const SizedBox(
                    width: 25,
                    height: 25,
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 14,
                      color: PortalColors.secondaryText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttributePill extends StatelessWidget {
  const _AttributePill({
    required this.bg,
    required this.fg,
    required this.label,
    this.icon,
    this.extraBadge,
  });

  final Color bg;
  final Color fg;
  final String label;
  final IconData? icon;
  final String? extraBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 23,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          if (extraBadge != null) ...[
            const SizedBox(width: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 0.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                extraBadge!,
                style: portalText(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
