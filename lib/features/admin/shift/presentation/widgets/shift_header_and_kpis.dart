import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

class ShiftActionHeaderButtons extends StatelessWidget {
  const ShiftActionHeaderButtons({
    super.key,
    required this.onAssignTap,
    required this.onCreateTap,
  });

  final VoidCallback onAssignTap;
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: const Color(0xFFECEDF2),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onAssignTap,
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.edit_note_rounded,
                      size: 16,
                      color: PortalColors.brand,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Assign',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.brand,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Material(
            color: PortalColors.brand,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: onCreateTap,
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Create',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ShiftSearchField extends StatelessWidget {
  const ShiftSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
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
              controller: controller,
              onChanged: onChanged,
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: PortalColors.heading,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search employees...',
                hintStyle: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: PortalColors.muted,
                ),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              behavior: HitTestBehavior.opaque,
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: PortalColors.muted,
              ),
            ),
        ],
      ),
    );
  }
}

class ShiftFilterPillsRow extends StatelessWidget {
  const ShiftFilterPillsRow({
    super.key,
    required this.deptLabel,
    required this.roleLabel,
    required this.shiftLabel,
    required this.onDeptTap,
    required this.onRoleTap,
    required this.onShiftTap,
    required this.onDeptClear,
    required this.onRoleClear,
    required this.onShiftClear,
  });

  final String deptLabel;
  final String roleLabel;
  final String shiftLabel;
  final VoidCallback onDeptTap;
  final VoidCallback onRoleTap;
  final VoidCallback onShiftTap;
  final VoidCallback onDeptClear;
  final VoidCallback onRoleClear;
  final VoidCallback onShiftClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterPill(
            prefix: 'Dept',
            value: deptLabel == 'All Departments' ? 'All' : deptLabel,
            active: deptLabel != 'All Departments',
            onTap: onDeptTap,
            onClear: onDeptClear,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _FilterPill(
            prefix: 'Role',
            value: roleLabel == 'All Designations' ? 'All' : roleLabel,
            active: roleLabel != 'All Designations',
            onTap: onRoleTap,
            onClear: onRoleClear,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _FilterPill(
            prefix: 'Shift',
            value: shiftLabel == 'All Shifts' ? 'All' : shiftLabel,
            active: shiftLabel != 'All Shifts',
            onTap: onShiftTap,
            onClear: onShiftClear,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.prefix,
    required this.value,
    required this.active,
    required this.onTap,
    required this.onClear,
  });

  final String prefix;
  final String value;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? PortalColors.brandTint : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active
                ? PortalColors.brand.withValues(alpha: 0.35)
                : PortalColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                '$prefix: $value',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? PortalColors.brand : PortalColors.heading,
                ),
              ),
            ),
            const SizedBox(width: 3),
            if (active)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: const Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: PortalColors.brand,
                ),
              )
            else
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15,
                color: PortalColors.muted,
              ),
          ],
        ),
      ),
    );
  }
}

class ShiftKpiGrid extends StatelessWidget {
  const ShiftKpiGrid({
    super.key,
    required this.stats,
    this.onTotalTap,
    this.onAssignedTap,
  });

  final AdminShiftStats stats;
  final VoidCallback? onTotalTap;
  final VoidCallback? onAssignedTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ShiftKpiCard(
              title: 'TOTAL EMPLOYEES',
              value: '${stats.totalEmployees}',
              subtitle: 'Employees',
              icon: Icons.groups_outlined,
              iconColor: const Color(0xFF059669),
              iconBg: const Color(0xFFECFDF5),
              onTap: onTotalTap,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _ShiftKpiCard(
              title: 'ACTIVE SHIFTS',
              value: '${stats.activeShifts}',
              subtitle: 'Shifts Live',
              icon: Icons.calendar_view_day_rounded,
              iconColor: const Color(0xFF4F46E5),
              iconBg: const Color(0xFFEEF2FF),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _ShiftKpiCard(
              title: 'ASSIGNED SHIFTS',
              value: '${stats.assignedShifts}',
              subtitle: 'Shift Slots',
              icon: Icons.access_time_rounded,
              iconColor: const Color(0xFF7C3AED),
              iconBg: const Color(0xFFFAF5FF),
              onTap: onAssignedTap,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _ShiftKpiCard(
              title: 'ON SHIFT TODAY',
              value: '${stats.onShiftToday}',
              valueSuffix: '/${stats.totalEmployees}',
              subtitle: 'Active Today',
              subtitleColor: const Color(0xFF059669),
              icon: Icons.verified_user_outlined,
              iconColor: const Color(0xFFD97706),
              iconBg: const Color(0xFFFEF3C7),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftKpiCard extends StatelessWidget {
  const _ShiftKpiCard({
    required this.title,
    required this.value,
    this.valueSuffix,
    required this.subtitle,
    this.subtitleColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.onTap,
  });

  final String title;
  final String value;
  final String? valueSuffix;
  final String subtitle;
  final Color? subtitleColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: PortalColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  softWrap: false,
                  style: portalText(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF64748B),
                    letterSpacing: 0.05,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            value,
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                              letterSpacing: -0.3,
                              height: 1.05,
                            ),
                          ),
                          if (valueSuffix != null)
                            Text(
                              valueSuffix!,
                              style: portalText(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: PortalColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 10.5, color: iconColor),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  subtitle,
                  maxLines: 1,
                  softWrap: false,
                  style: portalText(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor ?? PortalColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
