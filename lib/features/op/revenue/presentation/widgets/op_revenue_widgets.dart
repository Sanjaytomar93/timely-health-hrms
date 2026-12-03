import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/revenue/presentation/models/op_revenue_analytics_ui.dart';

// =========================================================
// 1. Top Mode Switcher Tab Button
// =========================================================
class OpRevenueTabButton extends StatelessWidget {
  const OpRevenueTabButton({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.activeTextColor,
    required this.inactiveTextColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final Color activeTextColor;
  final Color inactiveTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 42,
        decoration: BoxDecoration(
          color: isSelected ? activeColor : inactiveColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? activeTextColor : inactiveTextColor,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: portalText(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? activeTextColor : inactiveTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// 2. Grand Total Hero Card
// =========================================================
class OpRevenueGrandTotalCard extends StatelessWidget {
  const OpRevenueGrandTotalCard({super.key, required this.data});

  final OpRevenueGrandTotalUi data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E2042), Color(0xFF151433)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF151433).withValues(alpha: 0.4),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '₹',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'GRAND TOTAL',
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: data.isSurplus
                      ? const Color(0xFF064E3B)
                      : const Color(0xFF581C26),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: data.isSurplus
                        ? const Color(0xFF10B981).withValues(alpha: 0.4)
                        : const Color(0xFFEF4444).withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  data.shortfallPercent,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: data.isSurplus
                        ? const Color(0xFF34D399)
                        : const Color(0xFFFB7185),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Two boxes: Total Revenue & Footfall Total
          Row(
            children: [
              // Total Revenue
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Revenue',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${data.totalRevenue} ',
                              style: portalText(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            TextSpan(
                              text: '/ ${data.revenueTarget}',
                              style: portalText(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            data.isSurplus
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: 13,
                            color: data.isSurplus
                                ? const Color(0xFF34D399)
                                : const Color(0xFFF43F5E),
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              data.shortfallText,
                              overflow: TextOverflow.ellipsis,
                              style: portalText(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: data.isSurplus
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFFF43F5E),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Footfall Total
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Footfall Total',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${data.footfallTotal} ',
                              style: portalText(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            TextSpan(
                              text: '/ ${data.footfallTarget}',
                              style: portalText(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 13,
                            color: Color(0xFFFBBF24),
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              data.conversionRate,
                              overflow: TextOverflow.ellipsis,
                              style: portalText(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFFBBF24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Target Progress / Shortfall Percentage
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                data.targetDaysHeader,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFCBD5E1),
                ),
              ),
              Text(
                data.shortfallPercent.replaceAll('Shortfall ', '').replaceAll('Exceeded ', ''),
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: data.isSurplus
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFB7185),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 5,
              color: const Color(0xFF2E2D55),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (data.targetProgressPercent / 100).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBBF24),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Bottom 3 breakdown pills
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Cash',
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.cash,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Online',
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF34D399),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.online,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF34D399),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Due',
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFB7185),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.due,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFFB7185),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 10),

          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _GrandDeptMini(
                    label: 'Clinic',
                    revenue: data.clinicRevenue,
                    target: data.clinicTarget,
                    footfall: data.clinicFootfall,
                    footfallTarget: data.clinicFootfallTarget,
                    shortfall: data.clinicShortfall,
                    isSurplus: data.clinicIsSurplus,
                    color: const Color(0xFF60A5FA),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GrandDeptMini(
                    label: 'Lab',
                    revenue: data.labRevenue,
                    target: data.labTarget,
                    footfall: data.labFootfall,
                    footfallTarget: data.labFootfallTarget,
                    shortfall: data.labShortfall,
                    isSurplus: data.labIsSurplus,
                    color: const Color(0xFFC084FC),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _GrandDeptMini(
                    label: 'Clinic Pharmacy',
                    revenue: data.clinicPharmRevenue,
                    target: data.clinicPharmTarget,
                    footfall: data.clinicPharmFootfall,
                    footfallTarget: data.clinicPharmFootfallTarget,
                    shortfall: data.clinicPharmShortfall,
                    isSurplus: data.clinicPharmIsSurplus,
                    color: const Color(0xFF34D399),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GrandDeptMini(
                    label: 'Total Pharmacy',
                    revenue: data.totalPharmRevenue,
                    target: data.totalPharmTarget,
                    footfall: data.totalPharmFootfall,
                    footfallTarget: data.totalPharmFootfallTarget,
                    shortfall: data.totalPharmShortfall,
                    isSurplus: data.totalPharmIsSurplus,
                    color: const Color(0xFFFBBF24),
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

class _GrandDeptMini extends StatelessWidget {
  const _GrandDeptMini({
    required this.label,
    required this.revenue,
    required this.target,
    required this.footfall,
    required this.footfallTarget,
    required this.shortfall,
    required this.isSurplus,
    required this.color,
  });

  final String label;
  final String revenue;
  final String target;
  final String footfall;
  final String footfallTarget;
  final String shortfall;
  final bool isSurplus;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String statusLabel;
    final String percentText;
    final Color shortfallColor;
    if (shortfall == 'No target set') {
      statusLabel = 'No target';
      percentText = '—';
      shortfallColor = const Color(0xFF94A3B8);
    } else if (shortfall == '0%') {
      statusLabel = 'Matched';
      percentText = '0%';
      shortfallColor = const Color(0xFF34D399);
    } else if (isSurplus) {
      statusLabel = 'Exceeded';
      percentText = shortfall;
      shortfallColor = const Color(0xFF34D399);
    } else {
      statusLabel = 'Shortfall';
      percentText = shortfall;
      shortfallColor = const Color(0xFFFB7185);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Total',
                  style: portalText(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 2),
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: revenue,
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      TextSpan(
                        text: ' / $target',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Footfall',
                  style: portalText(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.groups_rounded,
                      size: 12,
                      color: color.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$footfall / $footfallTarget',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFCBD5E1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                statusLabel,
                style: portalText(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: shortfallColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                percentText,
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: shortfallColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================
// 3. Department Performance Card (Mobile App UI - Compact & Clean)
// =========================================================
class OpDepartmentPerformanceCard extends StatelessWidget {
  const OpDepartmentPerformanceCard({super.key, required this.item});

  final OpDepartmentPerformanceItemUi item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Icon(
                  item.icon,
                  size: 14,
                  color: item.accentColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: item.isSurplus
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: item.isSurplus
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFFECACA),
                  ),
                ),
                child: Text(
                  item.shortfallBadge,
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: item.isSurplus
                        ? const Color(0xFF059669)
                        : const Color(0xFFEF4444),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Two mobile stat tiles: TOTAL REVENUE & FOOTFALL
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFF1F5F9),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL REVENUE',
                        style: portalText(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: Icon(
                                  item.isAmountShort
                                      ? Icons.south_east_rounded
                                      : Icons.north_east_rounded,
                                  size: 13,
                                  color: item.isAmountShort
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF10B981),
                                ),
                              ),
                            ),
                            TextSpan(
                              text: item.totalRevenue,
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: item.isAmountShort
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                              ),
                            ),
                            TextSpan(
                              text: ' / ${item.revenueTarget}',
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFF1F5F9),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FOOTFALL',
                        style: portalText(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 2),
                                child: Icon(
                                  item.isFootfallShort
                                      ? Icons.south_east_rounded
                                      : Icons.north_east_rounded,
                                  size: 13,
                                  color: item.isFootfallShort
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF10B981),
                                ),
                              ),
                            ),
                            TextSpan(
                              text: item.footfall,
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: item.isFootfallShort
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                              ),
                            ),
                            TextSpan(
                              text: ' / ${item.footfallTarget}',
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),

          // Cash | Online | Due breakdown bar
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              children: [
                Text(
                  'Cash: ',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                Text(
                  item.cash,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 1,
                  height: 9,
                  color: const Color(0xFFE2E8F0),
                ),
                const Spacer(),
                Text(
                  'Online: ',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                Text(
                  item.online,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: item.onlineColor ?? const Color(0xFF0F172A),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 1,
                  height: 9,
                  color: const Color(0xFFE2E8F0),
                ),
                const Spacer(),
                Text(
                  'Due: ',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                Text(
                  item.due,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: item.dueColor ?? const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),

          // Progress bar if targetProgress > 0
          if (item.targetProgress > 0) ...[
            if (item.targetDaysHeader != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.targetDaysHeader!,
                    style: portalText(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  Text(
                    item.shortfallBadge,
                    style: portalText(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: item.isSurplus
                          ? const Color(0xFF059669)
                          : const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
            ],
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Container(
                height: 3.5,
                color: const Color(0xFFF1F5F9),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: item.targetProgress.clamp(0.0, 1.0),
                  child: Container(
                    color: item.isSurplus
                        ? const Color(0xFF10B981)
                        : item.accentColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
          ],

          // Footer Target & Shortfall
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  item.targetText,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                item.shortfallText,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: item.isSurplus
                      ? const Color(0xFF059669)
                      : const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =========================================================
// 4. Complete Audit & Dept Breakdown Table (Data Grid)
// =========================================================
class OpRevenueAuditTable extends StatefulWidget {
  const OpRevenueAuditTable({
    super.key,
    required this.rows,
    this.onRetailPharmacyChanged,
    this.onSaveRetailPharmacy,
  });

  final List<OpAuditTableRowUi> rows;
  final void Function(
    String rowKey, {
    num? cash,
    num? online,
    num? footfall,
  })? onRetailPharmacyChanged;
  final void Function(String rowKey)? onSaveRetailPharmacy;

  static const double colWidth = 62.0;
  static const double dateColWidth = 72.0;

  // Total Pharmacy column widths (editable Cash, Online, Footfall + Total/Save)
  static const double totalPharmInputColWidth = 72.0;
  static const double totalPharmTotalColWidth = 92.0;
  static const double totalPharmGroupWidth =
      totalPharmInputColWidth * 3 + totalPharmTotalColWidth;

  // Audit column widths designed to prevent clipping of currency and badges
  static const double cashRcvdColWidth = 82.0;
  static const double cashDwColWidth = 58.0;
  static const double cashStatusColWidth = 76.0;

  static const double bankCreditColWidth = 86.0;
  static const double bankDwColWidth = 62.0;
  static const double bankStatusColWidth = 76.0;

  static const double employeeSubmittedByColWidth = 136.0;

  static const double cashAuditTotalWidth =
      cashRcvdColWidth + cashDwColWidth + cashStatusColWidth;
  static const double bankAuditTotalWidth =
      bankCreditColWidth + bankDwColWidth + bankStatusColWidth;

  @override
  State<OpRevenueAuditTable> createState() => _OpRevenueAuditTableState();
}

class _TotalPharmRowControllers {
  _TotalPharmRowControllers({
    required this.cashCtrl,
    required this.onlineCtrl,
    required this.footfallCtrl,
    required this.cashFocus,
    required this.onlineFocus,
    required this.footfallFocus,
  });

  final TextEditingController cashCtrl;
  final TextEditingController onlineCtrl;
  final TextEditingController footfallCtrl;
  final FocusNode cashFocus;
  final FocusNode onlineFocus;
  final FocusNode footfallFocus;

  void dispose() {
    cashCtrl.dispose();
    onlineCtrl.dispose();
    footfallCtrl.dispose();
    cashFocus.dispose();
    onlineFocus.dispose();
    footfallFocus.dispose();
  }
}

class _OpRevenueAuditTableState extends State<OpRevenueAuditTable> {
  final Map<String, _TotalPharmRowControllers> _rowControllers = {};
  final ScrollController _dateVScroll = ScrollController();
  final ScrollController _dataVScroll = ScrollController();
  bool _syncingVertical = false;
  static const double _rowHeight = 40.0;
  static const double _headerHeight = 60.0;

  double get colWidth => OpRevenueAuditTable.colWidth;
  double get dateColWidth => OpRevenueAuditTable.dateColWidth;
  double get totalPharmInputColWidth =>
      OpRevenueAuditTable.totalPharmInputColWidth;
  double get totalPharmTotalColWidth =>
      OpRevenueAuditTable.totalPharmTotalColWidth;
  double get totalPharmGroupWidth => OpRevenueAuditTable.totalPharmGroupWidth;
  double get cashRcvdColWidth => OpRevenueAuditTable.cashRcvdColWidth;
  double get cashDwColWidth => OpRevenueAuditTable.cashDwColWidth;
  double get cashStatusColWidth => OpRevenueAuditTable.cashStatusColWidth;
  double get bankCreditColWidth => OpRevenueAuditTable.bankCreditColWidth;
  double get bankDwColWidth => OpRevenueAuditTable.bankDwColWidth;
  double get bankStatusColWidth => OpRevenueAuditTable.bankStatusColWidth;
  double get employeeSubmittedByColWidth =>
      OpRevenueAuditTable.employeeSubmittedByColWidth;
  double get cashAuditTotalWidth => OpRevenueAuditTable.cashAuditTotalWidth;
  double get bankAuditTotalWidth => OpRevenueAuditTable.bankAuditTotalWidth;

  double get _scrollableContentWidth =>
      colWidth * 5 * 5 +
      totalPharmGroupWidth +
      cashAuditTotalWidth +
      bankAuditTotalWidth +
      employeeSubmittedByColWidth;

  @override
  void initState() {
    super.initState();
    _dateVScroll.addListener(_onDateVScroll);
    _dataVScroll.addListener(_onDataVScroll);
    _syncControllers();
  }

  void _onDateVScroll() {
    if (_syncingVertical || !_dataVScroll.hasClients) return;
    _syncingVertical = true;
    if (_dataVScroll.offset != _dateVScroll.offset) {
      _dataVScroll.jumpTo(
        _dateVScroll.offset.clamp(
          0.0,
          _dataVScroll.position.maxScrollExtent,
        ),
      );
    }
    _syncingVertical = false;
  }

  void _onDataVScroll() {
    if (_syncingVertical || !_dateVScroll.hasClients) return;
    _syncingVertical = true;
    if (_dateVScroll.offset != _dataVScroll.offset) {
      _dateVScroll.jumpTo(
        _dataVScroll.offset.clamp(
          0.0,
          _dateVScroll.position.maxScrollExtent,
        ),
      );
    }
    _syncingVertical = false;
  }

  @override
  void didUpdateWidget(covariant OpRevenueAuditTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
    if (oldWidget.rows.length != widget.rows.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_dateVScroll.hasClients) _dateVScroll.jumpTo(0);
        if (_dataVScroll.hasClients) _dataVScroll.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _dateVScroll.removeListener(_onDateVScroll);
    _dataVScroll.removeListener(_onDataVScroll);
    _dateVScroll.dispose();
    _dataVScroll.dispose();
    for (final c in _rowControllers.values) {
      c.dispose();
    }
    _rowControllers.clear();
    super.dispose();
  }

  String _formatEditableNum(num v) {
    if (v == 0) return '';
    if (v % 1 == 0) return v.toInt().toString();
    return v.toString();
  }

  void _syncControllers() {
    final activeKeys = <String>{};
    for (final row in widget.rows) {
      if (row.isSummaryRow || !row.isRetailEditable || row.rowKey.isEmpty) {
        continue;
      }
      activeKeys.add(row.rowKey);
      final cashText = _formatEditableNum(row.rawTotalPharmCash);
      final onlineText = _formatEditableNum(row.rawTotalPharmOnline);
      final ffText = _formatEditableNum(row.rawTotalPharmFootfall);

      final existing = _rowControllers[row.rowKey];
      if (existing == null) {
        _rowControllers[row.rowKey] = _TotalPharmRowControllers(
          cashCtrl: TextEditingController(text: cashText),
          onlineCtrl: TextEditingController(text: onlineText),
          footfallCtrl: TextEditingController(text: ffText),
          cashFocus: FocusNode(),
          onlineFocus: FocusNode(),
          footfallFocus: FocusNode(),
        );
      } else {
        if (!existing.cashFocus.hasFocus &&
            existing.cashCtrl.text != cashText) {
          existing.cashCtrl.text = cashText;
        }
        if (!existing.onlineFocus.hasFocus &&
            existing.onlineCtrl.text != onlineText) {
          existing.onlineCtrl.text = onlineText;
        }
        if (!existing.footfallFocus.hasFocus &&
            existing.footfallCtrl.text != ffText) {
          existing.footfallCtrl.text = ffText;
        }
      }
    }

    final staleKeys =
        _rowControllers.keys.where((k) => !activeKeys.contains(k)).toList();
    for (final k in staleKeys) {
      _rowControllers.remove(k)?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final screenH = MediaQuery.sizeOf(context).height;
    final bodyH = rows.length * _rowHeight;
    final maxBodyH = (screenH * 0.55).clamp(200.0, 480.0);
    final tableBodyH = bodyH < maxBodyH ? bodyH : maxBodyH;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _headerHeight + tableBodyH,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: dateColWidth,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(
                        right:
                            BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4,
                          offset: const Offset(2, 0),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _headerCell(
                          'DATE',
                          dateColWidth,
                          const Color(0xFF1E40AF),
                        ),
                        _subCell(
                          'DAY',
                          dateColWidth,
                          bgColor: const Color(0xFFEFF6FF),
                          textColor: const Color(0xFF1D4ED8),
                          isBold: true,
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: _dateVScroll,
                            itemExtent: _rowHeight,
                            itemCount: rows.length,
                            padding: EdgeInsets.zero,
                            physics: const ClampingScrollPhysics(),
                            itemBuilder: (context, index) =>
                                _buildDateCell(rows[index]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: _scrollableContentWidth,
                        height: _headerHeight + tableBodyH,
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildScrollableGroupHeaderRow(),
                                    _buildScrollableSubHeaderRow(),
                                  ],
                                ),
                                _buildFullHeightHeaderCell(
                                  'EMPLOYEE SUBMITTED BY',
                                  employeeSubmittedByColWidth,
                                  const Color(0xFF334155),
                                ),
                              ],
                            ),
                            Expanded(
                              child: ListView.builder(
                                controller: _dataVScroll,
                                itemExtent: _rowHeight,
                                itemCount: rows.length,
                                padding: EdgeInsets.zero,
                                physics: const ClampingScrollPhysics(),
                                itemBuilder: (context, index) =>
                                    _buildScrollableDataRow(rows[index]),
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 9,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Swipe horizontally to view Lab, Pharmacy & Audits',
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 9,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateCell(OpAuditTableRowUi row) {
    final isSum = row.isSummaryRow;
    return Container(
      width: dateColWidth,
      height: 40,
      decoration: BoxDecoration(
        color: isSum ? const Color(0xFFE2E8F0) : const Color(0xFFF8FAFC),
        border: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        row.dateLabel,
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
          height: 1.1,
        ),
      ),
    );
  }

  Widget _buildScrollableGroupHeaderRow() {
    return Container(
      height: 32,
      color: const Color(0xFF0F172A),
      child: Row(
        children: [
          _headerCell('CLINIC', colWidth * 5, const Color(0xFF1E40AF)),
          _headerCell('LAB', colWidth * 5, const Color(0xFF7E22CE)),
          _headerCell('CLINIC PHARMACY', colWidth * 5, const Color(0xFF047857)),
          _headerCell(
            'W PHARMACY',
            colWidth * 5,
            const Color(0xFF0E7490),
            icon: Icons.directions_walk_rounded,
          ),
          _headerCell(
            'TOTAL PHARMACY',
            totalPharmGroupWidth,
            const Color(0xFFD97706),
          ),
          _headerCell('GRAND TOTAL', colWidth * 5, const Color(0xFF4338CA)),
          _headerCell('CASH AUDIT', cashAuditTotalWidth, const Color(0xFF00796B)),
          _headerCell('BANK AUDIT', bankAuditTotalWidth, const Color(0xFFBE123C)),
        ],
      ),
    );
  }

  Widget _buildFullHeightHeaderCell(
    String title,
    double width,
    Color bg,
  ) {
    return Container(
      width: width,
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          maxLines: 1,
          style: portalText(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.35,
          ),
        ),
      ),
    );
  }

  Widget _headerCell(
    String title,
    double width,
    Color bg, {
    IconData? icon,
  }) {
    return Container(
      width: width,
      height: 32,
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          right: const BorderSide(color: Colors.white24, width: 0.8),
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1.0,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            title,
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableSubHeaderRow() {
    return Container(
      height: 28,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          // Clinic (Blue tint)
          _subCell(
            'CASH',
            colWidth,
            bgColor: const Color(0xFFEFF6FF),
            textColor: const Color(0xFF1D4ED8),
          ),
          _subCell(
            'ONLINE',
            colWidth,
            bgColor: const Color(0xFFEFF6FF),
            textColor: const Color(0xFF1D4ED8),
          ),
          _subCell(
            'DUE',
            colWidth,
            bgColor: const Color(0xFFFFF1F2),
            textColor: const Color(0xFFE11D48),
          ),
          _subCell(
            'TOTAL',
            colWidth,
            bgColor: const Color(0xFFEFF6FF),
            textColor: const Color(0xFF1D4ED8),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            colWidth,
            bgColor: const Color(0xFFEFF6FF),
            textColor: const Color(0xFF1D4ED8),
          ),
          // Lab (Purple tint)
          _subCell(
            'CASH',
            colWidth,
            bgColor: const Color(0xFFFAF5FF),
            textColor: const Color(0xFF7E22CE),
          ),
          _subCell(
            'ONLINE',
            colWidth,
            bgColor: const Color(0xFFFAF5FF),
            textColor: const Color(0xFF7E22CE),
          ),
          _subCell(
            'DUE',
            colWidth,
            bgColor: const Color(0xFFFFF1F2),
            textColor: const Color(0xFFE11D48),
          ),
          _subCell(
            'TOTAL',
            colWidth,
            bgColor: const Color(0xFFFAF5FF),
            textColor: const Color(0xFF7E22CE),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            colWidth,
            bgColor: const Color(0xFFFAF5FF),
            textColor: const Color(0xFF7E22CE),
          ),
          // Clinic Pharm (Emerald tint)
          _subCell(
            'CASH',
            colWidth,
            bgColor: const Color(0xFFECFDF5),
            textColor: const Color(0xFF047857),
          ),
          _subCell(
            'ONLINE',
            colWidth,
            bgColor: const Color(0xFFECFDF5),
            textColor: const Color(0xFF047857),
          ),
          _subCell(
            'DUE',
            colWidth,
            bgColor: const Color(0xFFFFF1F2),
            textColor: const Color(0xFFE11D48),
          ),
          _subCell(
            'TOTAL',
            colWidth,
            bgColor: const Color(0xFFECFDF5),
            textColor: const Color(0xFF047857),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            colWidth,
            bgColor: const Color(0xFFECFDF5),
            textColor: const Color(0xFF047857),
          ),
          // W Pharm (Cyan tint)
          _subCell(
            'CASH',
            colWidth,
            bgColor: const Color(0xFFECFEFF),
            textColor: const Color(0xFF0E7490),
          ),
          _subCell(
            'ONLINE',
            colWidth,
            bgColor: const Color(0xFFECFEFF),
            textColor: const Color(0xFF0E7490),
          ),
          _subCell(
            'DUE',
            colWidth,
            bgColor: const Color(0xFFFFF1F2),
            textColor: const Color(0xFFE11D48),
          ),
          _subCell(
            'TOTAL',
            colWidth,
            bgColor: const Color(0xFFECFEFF),
            textColor: const Color(0xFF0E7490),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            colWidth,
            bgColor: const Color(0xFFECFEFF),
            textColor: const Color(0xFF0E7490),
          ),
          // Total Pharm (Amber tint)
          _subCell(
            'CASH',
            totalPharmInputColWidth,
            bgColor: const Color(0xFFFFFBEB),
            textColor: const Color(0xFFB45309),
          ),
          _subCell(
            'ONLINE',
            totalPharmInputColWidth,
            bgColor: const Color(0xFFFFFBEB),
            textColor: const Color(0xFFB45309),
          ),
          _subCell(
            'TOTAL',
            totalPharmTotalColWidth,
            bgColor: const Color(0xFFFFFBEB),
            textColor: const Color(0xFFB45309),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            totalPharmInputColWidth,
            bgColor: const Color(0xFFFFFBEB),
            textColor: const Color(0xFFB45309),
          ),
          // Grand Total (Indigo tint)
          _subCell(
            'CASH',
            colWidth,
            bgColor: const Color(0xFFEEF2FF),
            textColor: const Color(0xFF4338CA),
          ),
          _subCell(
            'ONLINE',
            colWidth,
            bgColor: const Color(0xFFEEF2FF),
            textColor: const Color(0xFF4338CA),
          ),
          _subCell(
            'DUE',
            colWidth,
            bgColor: const Color(0xFFFFF1F2),
            textColor: const Color(0xFFE11D48),
          ),
          _subCell(
            'GRAND\nTOTAL',
            colWidth,
            bgColor: const Color(0xFFEEF2FF),
            textColor: const Color(0xFF4338CA),
            isBold: true,
          ),
          _subCell(
            'FOOTFALL',
            colWidth,
            bgColor: const Color(0xFFEEF2FF),
            textColor: const Color(0xFF4338CA),
          ),
          // Cash Audit (Dark Teal header background with white text matching screenshot)
          _subCell(
            'CASH\nRCVD',
            cashRcvdColWidth,
            bgColor: const Color(0xFF00796B),
            textColor: Colors.white,
            isBold: true,
          ),
          _subCell(
            'CASH\nD/W',
            cashDwColWidth,
            bgColor: const Color(0xFF00796B),
            textColor: Colors.white,
            isBold: true,
          ),
          _subCell(
            'CASH\nSTATUS',
            cashStatusColWidth,
            bgColor: const Color(0xFF00796B),
            textColor: Colors.white,
            isBold: true,
          ),
          // Bank Audit (Dark Crimson header background with white text matching screenshot)
          _subCell(
            'BANK\nCREDIT',
            bankCreditColWidth,
            bgColor: const Color(0xFFBE123C),
            textColor: Colors.white,
            isBold: true,
          ),
          _subCell(
            'CREDITED\nD/W',
            bankDwColWidth,
            bgColor: const Color(0xFFBE123C),
            textColor: Colors.white,
            isBold: true,
          ),
          _subCell(
            'STATUS',
            bankStatusColWidth,
            bgColor: const Color(0xFFBE123C),
            textColor: Colors.white,
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _subCell(
    String label,
    double width, {
    Color? textColor,
    Color? bgColor,
    bool isBold = false,
  }) {
    final isDarkHeader = bgColor == const Color(0xFF00796B) ||
        bgColor == const Color(0xFFBE123C);

    return Container(
      width: width,
      height: 28,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          right: BorderSide(
            color: isDarkHeader ? Colors.white24 : const Color(0xFFE2E8F0),
            width: 0.8,
          ),
          bottom: const BorderSide(
            color: Color(0xFFCBD5E1),
            width: 1.2,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: 8.5,
          fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
          color: textColor ?? const Color(0xFF64748B),
          height: 1.05,
        ),
      ),
    );
  }

  Widget _buildScrollableDataRow(OpAuditTableRowUi row) {
    final isSum = row.isSummaryRow;
    final rowBg = isSum ? const Color(0xFFF1F5F9) : Colors.white;

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: rowBg,
        border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          // Clinic (5 cols) - Pastel light blue in summary row
          _dataCell(
            row.clinicCash,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFEFF6FF),
          ),
          _dataCell(
            row.clinicOnline,
            colWidth,
            textColor: const Color(0xFF2563EB),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFEFF6FF),
          ),
          _dataCell(
            row.clinicDue,
            colWidth,
            textColor: const Color(0xFFEF4444),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFEFF6FF),
          ),
          _dataCell(
            row.clinicTotal,
            colWidth,
            textColor: const Color(0xFF2563EB),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFDBEAFE),
          ),
          _dataCell(
            row.clinicFootfall,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFEFF6FF),
          ),

          // Lab (5 cols) - Pastel light purple in summary row
          _dataCell(
            row.labCash,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFFAF5FF),
          ),
          _dataCell(
            row.labOnline,
            colWidth,
            textColor: const Color(0xFF9333EA),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFFAF5FF),
          ),
          _dataCell(
            row.labDue,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFFAF5FF),
          ),
          _dataCell(
            row.labTotal,
            colWidth,
            textColor: const Color(0xFF9333EA),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFF3E8FF),
          ),
          _dataCell(
            row.labFootfall,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFFAF5FF),
          ),

          // Clinic Pharm (5 cols) - Pastel light green in summary row
          _dataCell(
            row.clinicPharmCash,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0FDF4),
          ),
          _dataCell(
            row.clinicPharmOnline,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0FDF4),
          ),
          _dataCell(
            row.clinicPharmDue,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0FDF4),
          ),
          _dataCell(
            row.clinicPharmTotal,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFDCFCE7),
          ),
          _dataCell(
            row.clinicPharmFootfall,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0FDF4),
          ),

          // IV Pharm (5 cols) - Pastel light cyan in summary row
          _dataCell(
            row.ivPharmCash,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0F9FF),
          ),
          _dataCell(
            row.ivPharmOnline,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0F9FF),
          ),
          _dataCell(
            row.ivPharmDue,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0F9FF),
          ),
          _dataCell(
            row.ivPharmTotal,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFE0F2FE),
          ),
          _dataCell(
            row.ivPharmFootfall,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFF0F9FF),
          ),

          // Total Pharm (4 cols: editable Cash, Online, Footfall + computed Total & Save)
          if (!isSum && row.isRetailEditable && _rowControllers[row.rowKey] != null) ...[
            _buildTotalPharmInputCell(
              controller: _rowControllers[row.rowKey]!.cashCtrl,
              focusNode: _rowControllers[row.rowKey]!.cashFocus,
              width: totalPharmInputColWidth,
              allowDecimal: true,
              onChanged: (val) {
                final parsed = num.tryParse(val.trim()) ?? 0;
                widget.onRetailPharmacyChanged?.call(row.rowKey, cash: parsed);
              },
            ),
            _buildTotalPharmInputCell(
              controller: _rowControllers[row.rowKey]!.onlineCtrl,
              focusNode: _rowControllers[row.rowKey]!.onlineFocus,
              width: totalPharmInputColWidth,
              allowDecimal: true,
              onChanged: (val) {
                final parsed = num.tryParse(val.trim()) ?? 0;
                widget.onRetailPharmacyChanged?.call(row.rowKey, online: parsed);
              },
            ),
            _buildTotalPharmTotalCell(row),
            _buildTotalPharmInputCell(
              controller: _rowControllers[row.rowKey]!.footfallCtrl,
              focusNode: _rowControllers[row.rowKey]!.footfallFocus,
              width: totalPharmInputColWidth,
              allowDecimal: false,
              onChanged: (val) {
                final parsed = int.tryParse(val.trim()) ?? 0;
                widget.onRetailPharmacyChanged?.call(row.rowKey, footfall: parsed);
              },
            ),
          ] else ...[
            _dataCell(
              row.totalPharmCash,
              totalPharmInputColWidth,
              isSum: isSum,
              sumBg: const Color(0xFFFFFBEB),
            ),
            _dataCell(
              row.totalPharmOnline,
              totalPharmInputColWidth,
              isSum: isSum,
              sumBg: const Color(0xFFFFFBEB),
            ),
            _dataCell(
              row.totalPharmTotal,
              totalPharmTotalColWidth,
              textColor: const Color(0xFFB45309),
              isBold: true,
              isSum: isSum,
              sumBg: const Color(0xFFFEF3C7),
            ),
            _dataCell(
              row.totalPharmFootfall,
              totalPharmInputColWidth,
              isSum: isSum,
              sumBg: const Color(0xFFFFFBEB),
            ),
          ],

          // Grand Total (5 cols) - Pastel light indigo in summary row
          _dataCell(
            row.grandCash,
            colWidth,
            isSum: isSum,
            sumBg: const Color(0xFFEEF2FF),
          ),
          _dataCell(
            row.grandOnline,
            colWidth,
            textColor: const Color(0xFF2563EB),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFEEF2FF),
          ),
          _dataCell(
            row.grandDue,
            colWidth,
            textColor: const Color(0xFFEF4444),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFEEF2FF),
          ),
          _dataCell(
            row.grandTotal,
            colWidth,
            textColor: const Color(0xFF1E1B4B),
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFE0E7FF),
          ),
          _dataCell(
            row.grandFootfall,
            colWidth,
            isBold: true,
            isSum: isSum,
            sumBg: const Color(0xFFEEF2FF),
          ),

          // Cash Audit (3 cols - Exact Match to user design)
          _buildCashRcvdCell(row.cashRcvd, isSum: isSum),
          _buildCashDwCell(row.cashDw, row.cashStatus, isSum: isSum),
          _buildStatusBadgeCell(
            row.cashStatus,
            cashStatusColWidth,
            isSum: isSum,
            isBank: false,
          ),

          // Bank Audit (3 cols - Exact Match to user design)
          _buildBankCreditCell(row.bankCredit, isSum: isSum),
          _buildBankDwCell(row.creditedDw, row.bankStatus, isSum: isSum),
          _buildStatusBadgeCell(
            row.bankStatus,
            bankStatusColWidth,
            isSum: isSum,
            isBank: true,
          ),

          // Employee Submitted By (1 col after Bank Audit)
          _buildEmployeeSubmittedByCell(
            isSum ? '—' : row.employeeSubmittedBy,
            isSum: isSum,
          ),
        ],
      ),
    );
  }

  Widget _buildTotalPharmInputCell({
    required TextEditingController controller,
    required FocusNode focusNode,
    required double width,
    required bool allowDecimal,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      width: width,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBEB),
        border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: AnimatedBuilder(
        animation: focusNode,
        builder: (context, child) {
          final focused = focusNode.hasFocus;
          return Container(
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: focused
                    ? const Color(0xFFD97706)
                    : const Color(0xFFE2E8F0),
                width: focused ? 1.3 : 1.0,
              ),
            ),
            alignment: Alignment.center,
            child: child,
          );
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
          inputFormatters: [
            if (allowDecimal)
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
            else
              FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: onChanged,
          style: portalText(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            isCollapsed: true,
            hintText: '0',
            hintStyle: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF94A3B8),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTotalPharmTotalCell(OpAuditTableRowUi row) {
    final canSave = row.hasUnsavedRetailChange && !row.isSavingRetail;
    return Container(
      width: totalPharmTotalColWidth,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBEB),
        border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              row.totalPharmTotal,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFB45309),
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: canSave
                ? () => widget.onSaveRetailPharmacy?.call(row.rowKey)
                : null,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: canSave
                    ? const Color(0xFFD97706)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: canSave
                      ? const Color(0xFFB45309)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              alignment: Alignment.center,
              child: row.isSavingRetail
                  ? const SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: Color(0xFFD97706),
                      ),
                    )
                  : Icon(
                      Icons.save_rounded,
                      size: 12.5,
                      color: canSave ? Colors.white : const Color(0xFF94A3B8),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeSubmittedByCell(String text, {bool isSum = false}) {
    final clean = text.trim();
    final isDash = clean.isEmpty || clean == '—' || clean == '-';
    return Container(
      width: employeeSubmittedByColWidth,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isSum ? const Color(0xFFF8FAFC) : Colors.white,
      ),
      alignment: Alignment.center,
      child: Text(
        isDash ? '—' : clean,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: isDash ? 11 : 9.5,
          fontWeight: isDash ? FontWeight.w600 : FontWeight.w700,
          color: isDash ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
          height: 1.15,
        ),
      ),
    );
  }

  Widget _buildCashRcvdCell(String val, {bool isSum = false}) {
    final bg = isSum ? const Color(0xFFDCFCE7) : const Color(0xFFF0FDF4);
    if (val == '-' || val.isEmpty) {
      return Container(
        width: cashRcvdColWidth,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          '-',
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }
    // Total row me status message show nahi karna, sirf number aur color
    if (isSum) {
      return Container(
        width: cashRcvdColWidth,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          val,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF047857),
          ),
        ),
      );
    }
    return Container(
      width: cashRcvdColWidth,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Text(
              val,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF047857),
              ),
            ),
          ),
          const SizedBox(height: 1.5),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 8.5,
                color: Color(0xFF059669),
              ),
              const SizedBox(width: 2),
              Text(
                'Reconciled',
                style: portalText(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF059669),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCashDwCell(String val, String status, {bool isSum = false}) {
    final bg = isSum ? const Color(0xFFDCFCE7) : Colors.transparent;
    final cleanStatus = status.trim().toUpperCase();
    final Color textColor;
    if (val == '-' || val.isEmpty) {
      textColor = const Color(0xFF94A3B8);
    } else if (cleanStatus == 'MATCHED' || val == '0' || val == '0.00') {
      textColor = const Color(0xFF059669);
    } else if (cleanStatus.contains('MORE')) {
      textColor = const Color(0xFF1D4ED8);
    } else if (cleanStatus.contains('LESS')) {
      textColor = const Color(0xFFDC2626);
    } else {
      textColor = const Color(0xFF1E293B);
    }

    return Container(
      width: cashDwColWidth,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Text(
        val,
        style: portalText(
          fontSize: isSum ? 10.0 : 10.5,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildBankCreditCell(String val, {bool isSum = false}) {
    final bg = isSum ? const Color(0xFFFEE2E2) : const Color(0xFFFFF1F2);
    if (val == '-' || val.isEmpty) {
      return Container(
        width: bankCreditColWidth,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          '-',
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }
    // Total row me status message show nahi karna, sirf number aur color
    if (isSum) {
      return Container(
        width: bankCreditColWidth,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          val,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFBE123C),
          ),
        ),
      );
    }
    return Container(
      width: bankCreditColWidth,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            val,
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFBE123C),
            ),
          ),
          const SizedBox(height: 1.5),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 8.5,
                color: Color(0xFF059669),
              ),
              const SizedBox(width: 2),
              Text(
                'Saved',
                style: portalText(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF059669),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankDwCell(String val, String status, {bool isSum = false}) {
    final bg = isSum ? const Color(0xFFFEE2E2) : Colors.transparent;
    final cleanStatus = status.trim().toUpperCase();
    final Color textColor;
    if (val == '-' || val.isEmpty) {
      textColor = const Color(0xFF94A3B8);
    } else if (cleanStatus == 'MATCHED' || val == '0' || val == '0.00') {
      textColor = const Color(0xFF059669);
    } else if (cleanStatus.contains('MORE')) {
      textColor = const Color(0xFF1D4ED8);
    } else if (cleanStatus.contains('LESS')) {
      textColor = const Color(0xFFDC2626);
    } else {
      textColor = const Color(0xFF1E293B);
    }

    return Container(
      width: bankDwColWidth,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Text(
        val,
        style: portalText(
          fontSize: isSum ? 10.0 : 10.5,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildStatusBadgeCell(
    String text,
    double width, {
    bool isSum = false,
    bool isBank = false,
  }) {
    final bg = isSum
        ? (isBank ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7))
        : Colors.transparent;

    // Total row me status message show nahi karna, blank background
    if (isSum) {
      return Container(
        width: width,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
      );
    }

    final clean = text.trim().toUpperCase();

    if (clean == '-' || clean.isEmpty) {
      return Container(
        width: width,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          '-',
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }

    if (clean == 'MATCHED') {
      return Container(
        width: width,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '=',
                style: portalText(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 3),
              Text(
                'MATCHED',
                style: portalText(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF059669),
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isMore = clean.contains('MORE');
    final isLess = clean.contains('LESS');
    final String line1 = isBank ? 'CREDIT' : 'RCVD';
    final String line2 = isMore ? 'MORE' : (isLess ? 'LESS' : clean);

    final Color badgeBg =
        isMore ? const Color(0xFFEFF6FF) : const Color(0xFFFEF2F2);
    final Color badgeBorder =
        isMore ? const Color(0xFFBFDBFE) : const Color(0xFFFECACA);
    final Color badgeText =
        isMore ? const Color(0xFF1D4ED8) : const Color(0xFFDC2626);
    final IconData icon =
        isMore ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;

    return Container(
      width: width,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: badgeBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 9.5, color: badgeText),
            const SizedBox(width: 2),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line1,
                  style: portalText(
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    color: badgeText,
                    height: 1.0,
                  ),
                ),
                Text(
                  line2,
                  style: portalText(
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    color: badgeText,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dataCell(
    String val,
    double width, {
    Color? textColor,
    bool isBold = false,
    bool isSum = false,
    Color? sumBg,
  }) {
    return Container(
      width: width,
      height: 40,
      decoration: BoxDecoration(
        color: isSum ? (sumBg ?? const Color(0xFFF1F5F9)) : Colors.transparent,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Text(
        val,
        style: portalText(
          fontSize: isSum ? 9.5 : 10.5,
          fontWeight: isBold || isSum ? FontWeight.w800 : FontWeight.w600,
          color: textColor ?? const Color(0xFF1E293B),
        ),
      ),
    );
  }


}

// =========================================================
// 5. Revenue Ring Gauge Card (Image 1:1 Matching)
// =========================================================
class RevenueRingGaugeCard extends StatelessWidget {
  const RevenueRingGaugeCard({
    super.key,
    this.totalRevenue = '₹7.7K',
    this.targetRevenue = '₹26.7K',
    this.shortfallLabel = '71% SHORT',
    this.clinicProgress = 0.09,
    this.labProgress = 0.49,
    this.pharmProgress = 0.17,
    this.totalPharmProgress = 0.0,
    this.clinicPercent = '9%',
    this.labPercent = '49%',
    this.pharmPercent = '17%',
    this.totalPharmPercent = '0%',
  });

  final String totalRevenue;
  final String targetRevenue;
  final String shortfallLabel;
  final double clinicProgress;
  final double labProgress;
  final double pharmProgress;
  final double totalPharmProgress;
  final String clinicPercent;
  final String labPercent;
  final String pharmPercent;
  final String totalPharmPercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF9333EA),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'REVENUE RING GAUGE',
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '4 Verticals',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: 290,
            height: 290,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(290, 290),
                  painter: RevenueRingGaugePainter(
                    clinicProgress: clinicProgress,
                    labProgress: labProgress,
                    pharmProgress: pharmProgress,
                    totalPharmProgress: totalPharmProgress,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'GRAND TOTAL',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF94A3B8),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalRevenue,
                      style: portalText(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'of $targetRevenue target',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      shortfallLabel,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: shortfallLabel.toLowerCase().contains('exceed') ||
                                shortfallLabel
                                    .toLowerCase()
                                    .contains('matched')
                            ? const Color(0xFF059669)
                            : (shortfallLabel
                                    .toLowerCase()
                                    .contains('no target')
                                ? const Color(0xFF64748B)
                                : const Color(0xFFEF4444)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildLegendItem(
                  color: const Color(0xFF2563EB),
                  label: 'Clinic',
                  percent: clinicPercent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildLegendItem(
                  color: const Color(0xFF9333EA),
                  label: 'Lab',
                  percent: labPercent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildLegendItem(
                  color: const Color(0xFF10B981),
                  label: 'Clinic Pharmacy',
                  percent: pharmPercent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildLegendItem(
                  color: const Color(0xFFF59E0B),
                  label: 'Total Pharmacy',
                  percent: totalPharmPercent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required String percent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            percent,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}

class RevenueRingGaugePainter extends CustomPainter {
  const RevenueRingGaugePainter({
    this.clinicProgress = 0.09,
    this.labProgress = 0.49,
    this.pharmProgress = 0.17,
    this.totalPharmProgress = 0.0,
  });

  final double clinicProgress;
  final double labProgress;
  final double pharmProgress;
  final double totalPharmProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final scale = size.width / 250.0;
    final rings = [
      _RingData(
        radius: 108 * scale,
        strokeWidth: 9.0 * scale,
        color: const Color(0xFF2563EB),
        progress: clinicProgress,
      ),
      _RingData(
        radius: 90 * scale,
        strokeWidth: 9.0 * scale,
        color: const Color(0xFF9333EA),
        progress: labProgress,
      ),
      _RingData(
        radius: 72 * scale,
        strokeWidth: 9.0 * scale,
        color: const Color(0xFF10B981),
        progress: pharmProgress,
      ),
      _RingData(
        radius: 54 * scale,
        strokeWidth: 9.0 * scale,
        color: const Color(0xFFF59E0B),
        progress: totalPharmProgress,
      ),
    ];

    const startAngle = -math.pi / 2;

    for (final ring in rings) {
      // 1. Background full circle track
      final bgPaint = Paint()
        ..color = ring.color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ring.strokeWidth;
      canvas.drawCircle(center, ring.radius, bgPaint);

      // 2. Progress arc
      if (ring.progress > 0) {
        final sweepAngle = 2 * math.pi * ring.progress;
        final arcPaint = Paint()
          ..color = ring.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring.strokeWidth
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(
          Rect.fromCircle(center: center, radius: ring.radius),
          startAngle,
          sweepAngle,
          false,
          arcPaint,
        );

        // 3. Small circular ring cap at arc end
        final endAngle = startAngle + sweepAngle;
        final capCenter = Offset(
          center.dx + ring.radius * math.cos(endAngle),
          center.dy + ring.radius * math.sin(endAngle),
        );

        final dotFill = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        final dotBorder = Paint()
          ..color = ring.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

        canvas.drawCircle(capCenter, 4.0, dotFill);
        canvas.drawCircle(capCenter, 4.0, dotBorder);
      } else {
        // Top marker for 0%
        final capCenter = Offset(center.dx, center.dy - ring.radius);
        final dotFill = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        final dotBorder = Paint()
          ..color = ring.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;

        canvas.drawCircle(capCenter, 3.5, dotFill);
        canvas.drawCircle(capCenter, 3.5, dotBorder);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RingData {
  const _RingData({
    required this.radius,
    required this.strokeWidth,
    required this.color,
    required this.progress,
  });

  final double radius;
  final double strokeWidth;
  final Color color;
  final double progress;
}

// =========================================================
// 6. Department Performance Card in Graph View
// =========================================================
class RevenueGraphDeptCard extends StatelessWidget {
  const RevenueGraphDeptCard({
    super.key,
    required this.name,
    required this.amount,
    required this.progress,
    required this.targetLabel,
    required this.shortfallLabel,
    required this.color,
    required this.cash,
    required this.online,
    required this.footfall,
  });

  final String name;
  final String amount;
  final double progress;
  final String targetLabel;
  final String shortfallLabel;
  final Color color;
  final String cash;
  final String online;
  final String footfall;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              Text(
                amount,
                style: portalText(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 4.5,
              color: const Color(0xFFF1F5F9),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(color: color),
              ),
            ),
          ),
          const SizedBox(height: 6),

          Row(
            children: [
              Expanded(
                child: Text(
                  targetLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  shortfallLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: shortfallLabel.toLowerCase().contains('surplus') ||
                            shortfallLabel.toLowerCase().contains('met')
                        ? const Color(0xFF059669)
                        : (shortfallLabel.toLowerCase().contains('no target')
                            ? const Color(0xFF64748B)
                            : const Color(0xFFEF4444)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _buildChip(
                label: 'Cash $cash',
                bgColor: const Color(0xFFECFDF5),
                textColor: const Color(0xFF059669),
              ),
              const SizedBox(width: 6),
              _buildChip(
                label: 'Online $online',
                bgColor: const Color(0xFFEFF6FF),
                textColor: const Color(0xFF2563EB),
              ),
              const Spacer(),
              _buildChip(
                label: 'Footfall $footfall',
                bgColor: const Color(0xFFFAF5FF),
                textColor: const Color(0xFF9333EA),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

// =========================================================
// 7. Overall Collection Mix Card
// =========================================================
class RevenueCollectionMixCard extends StatelessWidget {
  const RevenueCollectionMixCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.bar_chart_rounded,
                  size: 15,
                  color: Color(0xFF4F46E5),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Overall Collection Mix',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  '-₹19.0K Deficit',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFEF4444),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3 Metric Boxes
          Row(
            children: [
              Expanded(
                child: _buildBox(
                  label: 'CASH REC.',
                  amount: '₹0',
                  amountColor: const Color(0xFF0F172A),
                  subtitle: '0% share',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildBox(
                  label: 'ONLINE REC.',
                  amount: '₹7,374',
                  amountColor: const Color(0xFF2563EB),
                  subtitle: '96% share',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildBox(
                  label: 'DUE AMOUNT',
                  amount: '₹300',
                  amountColor: const Color(0xFFEF4444),
                  subtitle: '4% pending',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBox({
    required String label,
    required String amount,
    required Color amountColor,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: amountColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
