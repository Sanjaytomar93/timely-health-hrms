import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/dashboard/data/repositories_impl/admin_dashboard_repository_impl.dart';
import 'package:timelay_health/features/admin/dashboard/presentation/models/admin_dashboard_ui.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/dashboard_card.dart';

class AdminStaffAttendanceSummaryCard extends StatelessWidget {
  const AdminStaffAttendanceSummaryCard({
    super.key,
    required this.totalStaff,
    required this.present,
    required this.absent,
    required this.late,
    required this.attendanceRate,
    this.onTotalTap,
    this.onPresentTap,
    this.onAbsentTap,
    this.onLateTap,
    this.onRateTap,
  });

  final int totalStaff;
  final int present;
  final int absent;
  final int late;
  final double attendanceRate;
  final VoidCallback? onTotalTap;
  final VoidCallback? onPresentTap;
  final VoidCallback? onAbsentTap;
  final VoidCallback? onLateTap;
  final VoidCallback? onRateTap;

  static const _deepIndigo = Color(0xFF26204A);
  static const _deepIndigoSurface = Color(0xFF312A5E);
  static const _deepIndigoTrack = Color(0xFF413978);
  static const _primaryMuted = Color(0xFFC7C2EA);
  static const _onlineAccent = Color(0xFF34D399);

  @override
  Widget build(BuildContext context) {
    final total = totalStaff < 0 ? 0 : totalStaff;
    final presentCount = present < 0 ? 0 : present;
    final absentCount = absent < 0 ? 0 : absent;
    final lateCount = late < 0 ? 0 : late;
    final presentFrac = total <= 0 ? 0.0 : (presentCount / total).clamp(0.0, 1.0);
    final absentFrac = total <= 0 ? 0.0 : (1.0 - presentFrac).clamp(0.0, 1.0);
    final rateLabel = attendanceRate % 1 == 0
        ? '${attendanceRate.toStringAsFixed(0)}%'
        : '${attendanceRate.toStringAsFixed(1)}%';
    final radius = BorderRadius.circular(20);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _deepIndigo,
          borderRadius: radius,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepIndigo.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: onTotalTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _deepIndigoSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: _deepIndigoTrack),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.groups_rounded,
                          size: 18,
                          color: _primaryMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL STAFF',
                              style: portalText(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: _primaryMuted,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  '$total',
                                  style: portalText(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.25,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.trending_up_rounded,
                                  size: 14,
                                  color: _onlineAccent,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'active employees',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: portalText(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: _onlineAccent,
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
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    width: double.infinity,
                    color: _deepIndigoTrack,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final presentW = w * presentFrac;
                        final gap = presentFrac > 0 && absentFrac > 0 ? 2.0 : 0.0;
                        final absentW =
                            math.max(0.0, w * absentFrac - gap);
                        return Stack(
                          children: [
                            if (presentW > 0)
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: presentW,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _onlineAccent,
                                    borderRadius: BorderRadius.horizontal(
                                      left: Radius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            if (absentW > 0)
                              Positioned(
                                left: presentW + gap,
                                top: 0,
                                bottom: 0,
                                width: absentW,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFFDC2626),
                                    borderRadius: BorderRadius.horizontal(
                                      right: Radius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetricTile(
                        value: '$presentCount',
                        label: 'Present Today',
                        icon: Icons.how_to_reg_outlined,
                        iconBg: const Color(0xFFECFDF5),
                        iconColor: const Color(0xFF059669),
                        onTap: onPresentTap,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _SummaryMetricTile(
                        value: '$absentCount',
                        label: 'Absent Today',
                        icon: Icons.person_off_outlined,
                        iconBg: const Color(0xFFFEE2E2),
                        iconColor: const Color(0xFFDC2626),
                        onTap: onAbsentTap,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetricTile(
                        value: '$lateCount',
                        label: 'Late Arrival',
                        icon: Icons.schedule_rounded,
                        iconBg: const Color(0xFFFFFBEB),
                        iconColor: const Color(0xFFD97706),
                        onTap: onLateTap,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _SummaryMetricTile(
                        value: rateLabel,
                        label: 'Attendance Rate',
                        icon: Icons.trending_up_rounded,
                        iconBg: const Color(0xFFEFF6FF),
                        iconColor: const Color(0xFF2563EB),
                        onTap: onRateTap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Material(
      color: const Color(0xFF312A5E),
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: Color(0xFF413978)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFC7C2EA),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminTodayAttendanceCard extends StatelessWidget {
  const AdminTodayAttendanceCard({
    super.key,
    required this.slices,
    required this.overallRate,
    this.onMenuTap,
  });

  final List<AdminAttendanceSlice> slices;
  final double overallRate;
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    // Show all active slices in the multicolor donut circle
    final activeSlices = slices.where((s) => s.count > 0 || s.fraction > 0).toList();
    final painterSlices = activeSlices.isNotEmpty ? activeSlices : slices;

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Today's Attendance",
                  style: portalText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              InkWell(
                onTap: onMenuTap,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: PortalColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _MultiSegmentDonutPainter(slices: painterSlices),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${overallRate.toStringAsFixed(0)}%',
                          style: portalText(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          'Overall',
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final s in slices)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: PortalColors.secondaryText,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${s.count} (${s.percentLabel})',
                                style: portalText(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: PortalColors.heading,
                                  height: 1.1,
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
        ],
      ),
    );
  }
}

class _MultiSegmentDonutPainter extends CustomPainter {
  _MultiSegmentDonutPainter({required this.slices});

  final List<AdminAttendanceSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 8;
    const strokeW = 12.0;

    final bgPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;
    canvas.drawCircle(c, r, bgPaint);

    final activeSlices =
        slices.where((s) => s.count > 0 || s.fraction > 0).toList();
    final total = activeSlices.fold<int>(0, (sum, s) => sum + s.count);

    if (total <= 0 &&
        (activeSlices.isEmpty || activeSlices.every((s) => s.fraction <= 0))) {
      // Default multicolor segments
      final defaultSlices = [
        (0.27, const Color(0xFF10B981)), // Green
        (0.12, const Color(0xFF06B6D4)), // Cyan
        (0.15, const Color(0xFFF59E0B)), // Amber
        (0.46, const Color(0xFFEF4444)), // Red
      ];
      var start = -math.pi / 2;
      for (final s in defaultSlices) {
        final sweep = s.$1 * math.pi * 2;
        final paint = Paint()
          ..color = s.$2
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          start,
          sweep,
          false,
          paint,
        );
        start += sweep;
      }
      return;
    }

    var startAngle = -math.pi / 2;
    for (final s in activeSlices) {
      final fraction = total > 0 ? (s.count / total) : s.fraction;
      if (fraction <= 0) continue;
      final sweep = fraction * math.pi * 2;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _MultiSegmentDonutPainter oldDelegate) =>
      oldDelegate.slices != slices;
}

class AdminHeatmapCard extends StatelessWidget {
  const AdminHeatmapCard({
    super.key,
    required this.values,
    required this.month,
    required this.monthLabel,
    this.onMonthTap,
    this.onMenuTap,
  });

  final List<double> values;
  final DateTime month;
  final String monthLabel;
  final VoidCallback? onMonthTap;
  final VoidCallback? onMenuTap;

  static List<List<int?>> _weeksForMonth(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = DateTime(month.year, month.month, 1).weekday - 1;
    final cells = <int?>[...List<int?>.filled(leading, null)];
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(d);
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final weeks = <List<int?>>[];
    for (var i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, i + 7));
    }
    return weeks;
  }

  static double _rateForDay(List<double> values, int? day) {
    if (day == null || day < 1 || day > values.length) return 0;
    return values[day - 1];
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _weeksForMonth(month);

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attendance Heat Map',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$monthLabel weekly patterns',
                      style: portalText(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onMenuTap ?? onMonthTap,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: PortalColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  'Wk',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.muted,
                  ),
                ),
              ),
              for (final day in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: portalText(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var w = 0; w < weeks.length; w++) ...[
            if (w > 0) const SizedBox(height: 5),
            Row(
              children: [
                SizedBox(
                  width: 26,
                  child: Text(
                    'W${w + 1}',
                    style: portalText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: PortalColors.muted,
                    ),
                  ),
                ),
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                      child: _HeatmapCell(
                        day: weeks[w][d],
                        rate: _rateForDay(values, weeks[w][d]),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'High Attendance',
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.muted,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in const [
                    Color(0xFF4ADE80),
                    Color(0xFF2DD4BF),
                    Color(0xFFFBBF24),
                    Color(0xFFFED7AA),
                    Color(0xFFDBEAFE),
                  ]) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                  ],
                ],
              ),
              Text(
                'Low',
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({required this.day, required this.rate});

  final int? day;
  final double rate;

  static Color _colorForRate(double rate) {
    if (rate >= 0.70) return const Color(0xFF4ADE80);
    if (rate >= 0.55) return const Color(0xFF2DD4BF);
    if (rate >= 0.40) return const Color(0xFFFBBF24);
    if (rate > 0) return const Color(0xFFFED7AA);
    return const Color(0xFFDBEAFE);
  }

  @override
  Widget build(BuildContext context) {
    if (day == null) {
      return Container(
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(6),
        ),
      );
    }

    return Container(
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _colorForRate(rate),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$day',
        style: portalText(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
        ),
      ),
    );
  }
}

class AdminPerformersAndStreaksCard extends StatefulWidget {
  const AdminPerformersAndStreaksCard({
    super.key,
    required this.topPerformers,
    required this.streaks,
  });

  final List<AdminPerformerItem> topPerformers;
  final List<AdminStreakItem> streaks;

  @override
  State<AdminPerformersAndStreaksCard> createState() =>
      _AdminPerformersAndStreaksCardState();
}

class _AdminPerformersAndStreaksCardState
    extends State<AdminPerformersAndStreaksCard> {
  bool _isPerformers = true;

  static const _badgeColors = [
    Color(0xFFF59E0B), // 1: orange
    Color(0xFF2563EB), // 2: blue
    Color(0xFFEA580C), // 3: amber
    Color(0xFF7C3AED), // 4: purple
    Color(0xFF0D9488), // 5: teal
  ];

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => setState(() => _isPerformers = true),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _isPerformers
                              ? const Color(0xFFEFF6FF)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _isPerformers
                                ? const Color(0xFFBFDBFE)
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          '🏆 Top Performers',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _isPerformers
                                ? const Color(0xFF2563EB)
                                : PortalColors.muted,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _isPerformers = false),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: !_isPerformers
                              ? const Color(0xFFFFF7ED)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: !_isPerformers
                                ? const Color(0xFFFED7AA)
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          'Streaks 🔥',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: !_isPerformers
                                ? const Color(0xFFEA580C)
                                : PortalColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 14),
          if (_isPerformers)
            for (var i = 0; i < widget.topPerformers.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _badgeColors[i % _badgeColors.length],
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.topPerformers[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                        Text(
                          widget.topPerformers[i].subtitle,
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 70,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: widget.topPerformers[i].percent / 100,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFF1F5F9),
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.topPerformers[i].percent.toStringAsFixed(2)}%',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PortalColors.heading,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ]
          else
            for (var i = 0; i < widget.streaks.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.streaks[i].name,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.heading,
                      ),
                    ),
                  ),
                  Text(
                    '🔥 ${widget.streaks[i].days}d',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFEA580C),
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}

class AdminDeptPerformanceCard extends StatelessWidget {
  const AdminDeptPerformanceCard({
    super.key,
    required this.items,
    this.onViewAll,
  });

  final List<AdminDeptItem> items;
  final VoidCallback? onViewAll;

  static const _rowH = 38.0;
  static const _labelW = 76.0;

  static Color tierColor(double pct) {
    if (pct >= 75) return const Color(0xFF4DC884);
    if (pct >= 55) return const Color(0xFFE7C034);
    return const Color(0xFFE67625);
  }

  @override
  Widget build(BuildContext context) {
    final depts = [...items]..sort((a, b) => a.percent.compareTo(b.percent));
    final maxStaff = depts.fold<int>(
      1,
      (m, d) => d.employeeCount > m ? d.employeeCount : m,
    );
    final chartH = depts.isEmpty ? 0.0 : depts.length * _rowH;

    return DashboardCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    size: 17,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Dept & Staff Performance',
                    style: portalText(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF111827),
                    ),
                  ),
                ),
                if (onViewAll != null)
                  InkWell(
                    onTap: onViewAll,
                    borderRadius: BorderRadius.circular(8),
                    child: Text(
                      'View All',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F6)),
          if (depts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No department data',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.muted,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 10, 12),
              child: Column(
                children: [
                  SizedBox(
                    height: chartH,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Center(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Text(
                                'Staff & Dept',
                                style: portalText(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: _labelW,
                          child: Column(
                            children: [
                              for (final d in depts)
                                SizedBox(
                                  height: _rowH,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Text(
                                        d.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                        style: portalText(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF374151),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _DeptBarChartPainter(
                              depts: depts,
                              maxStaff: maxStaff,
                              rowH: _rowH,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(left: 90),
                    child: SizedBox(
                      height: 18,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          // Same scale as painter: plotW = width - 36
                          final plotW = math.max(1.0, c.maxWidth - 36);
                          return Stack(
                            children: [
                              for (var pct = 0; pct <= 100; pct += 20)
                                Positioned(
                                  left: pct == 0
                                      ? 0
                                      : pct == 100
                                          ? plotW - 28
                                          : (pct / 100) * plotW - 12,
                                  child: Text(
                                    '$pct%',
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 90),
                    child: Text(
                      'Performance (%)',
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF4B5563),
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

class _DeptBarChartPainter extends CustomPainter {
  _DeptBarChartPainter({
    required this.depts,
    required this.maxStaff,
    required this.rowH,
  });

  final List<AdminDeptItem> depts;
  final int maxStaff;
  final double rowH;

  @override
  void paint(Canvas canvas, Size size) {
    // Right pad only for % text — bar scale still 0→100 of (width - pad)
    const rightPad = 36.0;
    final plotW = math.max(1.0, size.width - rightPad);

    final axisPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(0, size.height), axisPaint);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(plotW, size.height),
      axisPaint,
    );

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1;
    for (var i = 1; i <= 5; i++) {
      final x = plotW * (i / 5);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    for (var i = 0; i < depts.length; i++) {
      final d = depts[i];
      final pct = d.percent.clamp(0.0, 100.0);
      final barW = plotW * (pct / 100.0); // exact 0% → 100%
      final cy = i * rowH + rowH / 2;
      final color = AdminDeptPerformanceCard.tierColor(pct);

      final barH = 11.0;
      final barRect = RRect.fromLTRBR(
        0,
        cy - barH / 2,
        barW,
        cy + barH / 2,
        const Radius.circular(999),
      );
      canvas.drawRRect(barRect, Paint()..color = color);

      final t = maxStaff <= 0
          ? 0.5
          : math.sqrt((d.employeeCount / maxStaff).clamp(0.0, 1.0));
      final circleR = (15 + t * 10) / 2;
      final cx = barW; // tip of bar = exact %

      canvas.drawCircle(
        Offset(cx, cy),
        circleR + 2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(Offset(cx, cy), circleR, Paint()..color = color);

      final empTp = TextPainter(
        text: TextSpan(
          text: '${d.employeeCount}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      empTp.paint(
        canvas,
        Offset(cx - empTp.width / 2, cy - empTp.height / 2),
      );

      final pctTp = TextPainter(
        text: TextSpan(
          text: '${pct.toStringAsFixed(0)}%',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      pctTp.paint(
        canvas,
        Offset(cx + circleR + 5, cy - pctTp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DeptBarChartPainter old) =>
      old.depts != depts || old.maxStaff != maxStaff || old.rowH != rowH;
}

class AdminTrendCard extends StatefulWidget {
  const AdminTrendCard({
    super.key,
    required this.points,
    required this.year,
  });

  final List<AdminTrendPoint> points;
  final int year;

  @override
  State<AdminTrendCard> createState() => _AdminTrendCardState();
}

class _AdminTrendCardState extends State<AdminTrendCard> {
  bool _isThisYear = true;
  bool _loading = false;
  int _selectedIndex = 0;
  List<AdminTrendPoint>? _lastYearPoints;

  List<AdminTrendPoint> get _activePoints =>
      _isThisYear ? widget.points : (_lastYearPoints ?? const []);

  @override
  void initState() {
    super.initState();
    _selectedIndex = _defaultIndex(widget.points);
  }

  int _defaultIndex(List<AdminTrendPoint> points) {
    if (points.isEmpty) return 0;
    final nowMonth = DateTime.now().month;
    if (_isThisYear &&
        widget.year == DateTime.now().year &&
        nowMonth - 1 < points.length) {
      return nowMonth - 1;
    }
    var best = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].attendance > points[best].attendance) best = i;
    }
    return best;
  }

  @override
  void didUpdateWidget(covariant AdminTrendCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.year != widget.year || oldWidget.points != widget.points) {
      if (oldWidget.year != widget.year) {
        _isThisYear = true;
        _lastYearPoints = null;
        _loading = false;
      }
      _selectedIndex = _defaultIndex(_activePoints);
    }
  }

  Future<void> _onSelectYear({required bool thisYear}) async {
    if (thisYear) {
      setState(() {
        _isThisYear = true;
        _selectedIndex = _defaultIndex(widget.points);
      });
      return;
    }
    if (_lastYearPoints != null) {
      setState(() {
        _isThisYear = false;
        _selectedIndex = _defaultIndex(_lastYearPoints!);
      });
      return;
    }

    setState(() {
      _loading = true;
      _isThisYear = false;
    });

    try {
      final ui = await AdminDashboardRepositoryImpl().getSummary(
        month: 12,
        year: widget.year - 1,
      );
      if (!mounted) return;
      setState(() {
        _lastYearPoints = ui.trend;
        _loading = false;
        _selectedIndex = _defaultIndex(ui.trend);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _isThisYear = true;
        _selectedIndex = _defaultIndex(widget.points);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load last year trend.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showYearMenu() async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final offset = box.localToGlobal(Offset.zero);
    final selected = await showMenu<bool>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx + box.size.width - 140,
        offset.dy + 48,
        16,
        0,
      ),
      items: const [
        PopupMenuItem<bool>(value: true, child: Text('This Year')),
        PopupMenuItem<bool>(value: false, child: Text('Last Year')),
      ],
    );
    if (selected == null || !mounted) return;
    await _onSelectYear(thisYear: selected);
  }

  @override
  Widget build(BuildContext context) {
    final points = _activePoints;
    final index =
        points.isEmpty ? 0 : _selectedIndex.clamp(0, points.length - 1);
    final selected = points.isEmpty ? null : points[index];

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.show_chart_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Monthly Trend',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              InkWell(
                onTap: _loading ? null : _showYearMenu,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: PortalColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isThisYear ? 'This Year' : 'Last Year',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: PortalColors.secondaryText,
                        ),
                      ),
                      const SizedBox(width: 2),
                      if (_loading)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.6),
                        )
                      else
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: PortalColors.muted,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (points.isEmpty || selected == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Text(
                'No trend data',
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.muted,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 12),
            _TrendHeroChart(
              points: points,
              selectedIndex: index,
              onSelect: (i) => setState(() => _selectedIndex = i),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < points.length; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedIndex = i),
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: i == index
                              ? const Color(0xFF2563EB)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            points[i].label,
                            maxLines: 1,
                            softWrap: false,
                            style: portalText(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: i == index
                                  ? Colors.white
                                  : PortalColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            _TrendSelectedDetail(point: selected),
          ],
        ],
      ),
    );
  }
}

class _TrendHeroChart extends StatelessWidget {
  const _TrendHeroChart({
    required this.points,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<AdminTrendPoint> points;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 148,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _HeroTrendPainter(
                values: points.map((p) => p.attendance).toList(),
                selectedIndex: selectedIndex,
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (var i = 0; i < points.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            top: 10,
            child: Text(
              'ATTENDANCE',
              style: portalText(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: PortalColors.muted,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 8,
            child: Text(
              '${points[selectedIndex].attendance.toStringAsFixed(0)}%',
              style: portalText(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTrendPainter extends CustomPainter {
  _HeroTrendPainter({
    required this.values,
    required this.selectedIndex,
  });

  final List<double> values;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const padL = 10.0;
    const padR = 10.0;
    const padT = 34.0;
    const padB = 16.0;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padT + h * i / 3;
      canvas.drawLine(Offset(padL, y), Offset(padL + w, y), gridPaint);
    }

    Offset at(int i) {
      final x = values.length == 1
          ? padL + w / 2
          : padL + w * i / (values.length - 1);
      final y = padT + h * (1 - (values[i].clamp(0, 100) / 100));
      return Offset(x, y);
    }

    final pts = [for (var i = 0; i < values.length; i++) at(i)];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final fill = Path.from(path)
      ..lineTo(pts.last.dx, padT + h)
      ..lineTo(pts.first.dx, padT + h)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF10B981).withValues(alpha: 0.22),
            const Color(0xFF10B981).withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(padL, padT, w, h)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF059669)
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final sel = selectedIndex.clamp(0, pts.length - 1);
    final p = pts[sel];
    canvas.drawLine(
      Offset(p.dx, padT),
      Offset(p.dx, padT + h),
      Paint()
        ..color = const Color(0xFF94A3B8).withValues(alpha: 0.45)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(p, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      p,
      6.5,
      Paint()
        ..color = const Color(0xFF059669)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(p, 3.2, Paint()..color = const Color(0xFF059669));
  }

  @override
  bool shouldRepaint(covariant _HeroTrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _TrendSelectedDetail extends StatelessWidget {
  const _TrendSelectedDetail({required this.point});

  final AdminTrendPoint point;

  @override
  Widget build(BuildContext context) {
    final rate = point.attendance.clamp(0, 100).toDouble();
    final leaves = point.leave.round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.label,
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Selected month overview',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: PortalColors.muted,
                  ),
                ),
              ],
            ),
          ),
          _DetailPill(
            label: '${rate.toStringAsFixed(0)}%',
            hint: 'Rate',
            color: const Color(0xFF2563EB),
            bg: const Color(0xFFEFF6FF),
          ),
          const SizedBox(width: 8),
          _DetailPill(
            label: '$leaves',
            hint: 'Leaves',
            color: const Color(0xFFDC2626),
            bg: const Color(0xFFFEF2F2),
          ),
        ],
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
    required this.label,
    required this.hint,
    required this.color,
    required this.bg,
  });

  final String label;
  final String hint;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminHolidaysCard extends StatefulWidget {
  const AdminHolidaysCard({
    super.key,
    required this.month,
    required this.monthLabel,
    required this.holidayDots,
    this.onViewCalendar,
  });

  final DateTime month;
  final String monthLabel;
  final List<AdminHolidayDot> holidayDots;
  final VoidCallback? onViewCalendar;

  @override
  State<AdminHolidaysCard> createState() => _AdminHolidaysCardState();
}

class _AdminHolidaysCardState extends State<AdminHolidaysCard> {
  static const _selectColor = PortalColors.purpleNav;
  static const _typeLegend = [
    (Color(0xFFEE7D3D), 'Festival'),
    (Color(0xFF1FA971), 'National'),
    (Color(0xFF26204A), 'Company'),
    (Color(0xFFE0499B), 'Restricted'),
  ];
  int? _selectedDay;

  @override
  void didUpdateWidget(covariant AdminHolidaysCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) {
      _selectedDay = null;
    }
  }

  List<AdminHolidayDot> _itemsForDay(int day) {
    final seen = <String>{};
    final items = <AdminHolidayDot>[];
    for (final h in widget.holidayDots) {
      if (h.day != day) continue;
      final key = '${h.title}|${h.category}|${h.isEvent}';
      if (!seen.add(key)) continue;
      items.add(h);
    }
    return items;
  }

  List<AdminHolidayDot> get _uniqueMonthItems {
    final seen = <String>{};
    final items = <AdminHolidayDot>[];
    for (final h in widget.holidayDots) {
      final key = '${h.title}|${h.category}|${h.rangeLabel}|${h.isEvent}';
      if (!seen.add(key)) continue;
      items.add(h);
    }
    items.sort((a, b) => a.day.compareTo(b.day));
    return items;
  }

  void _onDayTap(int day) {
    setState(() => _selectedDay = _selectedDay == day ? null : day);
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.month;
    final holidayDots = widget.holidayDots;
    final now = DateTime.now();
    final isCurrentMonth =
        now.year == month.year && now.month == month.month;
    final today = isCurrentMonth ? now.day : null;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = DateTime(month.year, month.month, 1).weekday - 1;
    final byDay = <int, AdminHolidayDot>{};
    for (final h in holidayDots) {
      byDay.putIfAbsent(h.day, () => h);
    }
    final cellCount = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final unique = _uniqueMonthItems;
    final selectedItems =
        _selectedDay == null ? const <AdminHolidayDot>[] : _itemsForDay(_selectedDay!);

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.event_note_rounded,
                  size: 18,
                  color: Color(0xFFEA580C),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Holidays & Events',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    Text(
                      widget.monthLabel,
                      style: portalText(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: widget.onViewCalendar,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View Calendar',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _selectColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, thickness: 1, color: PortalColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final dayNum = index - leading + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }
              final item = byDay[dayNum];
              final isMarked = item != null;
              final isSelected = _selectedDay == dayNum;
              final isToday = today == dayNum;
              final markColor = item?.color ?? const Color(0xFFF97316);
              final shortName = item?.title.split(RegExp(r'\s+')).first;

              return InkWell(
                onTap: () => _onDayTap(dayNum),
                borderRadius: BorderRadius.circular(6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _selectColor
                              : isMarked
                                  ? markColor.withValues(alpha: 0.18)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: !isSelected && isToday
                              ? Border.all(color: _selectColor, width: 1.5)
                              : null,
                        ),
                        child: Text(
                          '$dayNum',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.white
                                : isMarked
                                    ? markColor
                                    : isToday
                                        ? _selectColor
                                        : PortalColors.heading,
                          ),
                        ),
                      ),
                      if (isMarked && shortName != null) ...[
                        const SizedBox(height: 1),
                        SizedBox(
                          width: 36,
                          child: Row(
                            children: [
                              Container(
                                width: 2,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: markColor,
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  shortName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 7,
                                    fontWeight: FontWeight.w700,
                                    color: markColor,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _selectedDay == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: PortalColors.brandTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: PortalColors.brand.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            today == _selectedDay
                                ? 'Today · Day $_selectedDay'
                                : 'Day $_selectedDay',
                            style: portalText(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (selectedItems.isEmpty)
                            Text(
                              'No holiday or event on this day',
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: PortalColors.muted,
                              ),
                            )
                          else
                            for (final item in selectedItems)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: item.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: portalText(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: PortalColors.heading,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            [
                                              item.category,
                                              if (item.rangeLabel.isNotEmpty)
                                                item.rangeLabel,
                                            ].join(' · '),
                                            style: portalText(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: PortalColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
          ),
          if (unique.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'This month',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.heading,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final item in unique)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => _onDayTap(item.day),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                    decoration: BoxDecoration(
                      color: _selectedDay == item.day
                          ? _selectColor.withValues(alpha: 0.08)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _selectedDay == item.day
                            ? _selectColor.withValues(alpha: 0.35)
                            : PortalColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            '${item.day}',
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: item.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: portalText(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.heading,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  item.category,
                                  if (item.rangeLabel.isNotEmpty)
                                    item.rangeLabel,
                                ].join(' · '),
                                style: portalText(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: PortalColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          item.isEvent
                              ? Icons.celebration_outlined
                              : Icons.beach_access_outlined,
                          size: 16,
                          color: item.color,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final item in _typeLegend)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: item.$1,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      item.$2.toUpperCase(),
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.secondaryText,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminPendingLeavesCard extends StatelessWidget {
  const AdminPendingLeavesCard({
    super.key,
    required this.items,
    this.onApprove,
    this.onReject,
    this.onViewAll,
  });

  final List<AdminLeaveRequestItem> items;
  final ValueChanged<AdminLeaveRequestItem>? onApprove;
  final ValueChanged<AdminLeaveRequestItem>? onReject;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.assignment_outlined,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'Pending Requests',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFED7AA),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${items.length}',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onViewAll,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View All',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _RequestCard(
              item: items[i],
              avatarColor: PortalColors.brand,
              onApprove: () => onApprove?.call(items[i]),
              onReject: () => onReject?.call(items[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.item,
    required this.avatarColor,
    required this.onApprove,
    required this.onReject,
  });

  final AdminLeaveRequestItem item;
  final Color avatarColor;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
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
                  color: avatarColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  item.initials,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    Text(
                      item.type,
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.duration,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: PortalColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                item.dates,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: PortalColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onApprove,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Color(0xFF059669),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Approve',
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: onReject,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Reject',
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                      ],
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
