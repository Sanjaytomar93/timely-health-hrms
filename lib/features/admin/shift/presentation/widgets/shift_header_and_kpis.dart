import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_stat_card.dart';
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
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      _action('Assign', Icons.person_add_alt_1_rounded, onAssignTap),
      _action('Create', Icons.add_rounded, onCreateTap, primary: true),
    ],
  );

  Widget _action(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool primary = false,
  }) {
    final foreground = primary ? Colors.white : PortalColors.brand;
    return Expanded(
      child: Material(
        color: const Color(0xFFF2F0FC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: primary
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFD6D0EE)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: primary
                ? const LinearGradient(
                    colors: [PortalColors.brand, PortalColors.brandLight],
                  )
                : null,
          ),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Container(
                    width: 27,
                    height: 27,
                    decoration: BoxDecoration(
                      color: primary
                          ? Colors.white.withValues(alpha: .16)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      icon,
                      size: primary ? 20 : 17,
                      color: foreground,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      label,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: PortalColors.brandTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.search_rounded,
              size: 18,
              color: PortalColors.brand,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: PortalColors.heading,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search employee name or ID...',
                hintStyle: portalText(
                  fontSize: 12.5,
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
              child: Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.only(right: 4),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F0F6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: PortalColors.heading,
                ),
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
            prefix: '',
            value: shiftLabel,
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
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: active ? PortalColors.brandTint : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.black, width: 1.2),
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
                prefix.isEmpty ? value : '$prefix: $value',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? PortalColors.brand : PortalColors.heading,
                ),
              ),
            ),
            if (active) ...[
              const SizedBox(width: 3),
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: const Icon(
                  Icons.close_rounded,
                  size: 12,
                  color: PortalColors.brand,
                ),
              ),
            ],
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
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      Row(
        spacing: 5,
        children: [
          _stat(
            label: 'Total',
            value: '${stats.totalEmployees}',
            caption: 'Employees',
            icon: Icons.groups_outlined,
            color: PortalColors.brand,
            onTap: onTotalTap,
          ),
          _stat(
            label: 'Active',
            value: '${stats.activeShifts}',
            caption: 'Shifts Live',
            icon: Icons.event_available_outlined,
            color: const Color(0xFF006B50),
          ),
          _stat(
            label: 'Assigned',
            value: '${stats.assignedShifts}',
            caption: 'Shift Slots',
            icon: Icons.schedule_rounded,
            color: const Color(0xFF7435DF),
            onTap: onAssignedTap,
          ),
          _stat(
            label: 'Unassigned',
            value: '${stats.onShiftToday}',
            caption: 'On Shift',
            icon: Icons.badge_outlined,
            color: const Color(0xFFBD5208),
          ),
        ],
      ),
    ],
  );

  Widget _stat({
    required String label,
    required String value,
    required String caption,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    final card = PortalStatCard(
      label: label,
      value: value,
      caption: caption,
      icon: icon,
      color: color,
    );
    return Expanded(
      child: onTap == null
          ? card
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTap,
                child: card,
              ),
            ),
    );
  }
}
