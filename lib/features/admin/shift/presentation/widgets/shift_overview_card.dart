import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';

class ShiftDistributionSlice {
  const ShiftDistributionSlice({
    required this.label,
    required this.count,
    required this.percent,
    required this.color,
  });

  final String label;
  final int count;
  final int percent;
  final Color color;
}

class ShiftOverviewCard extends StatelessWidget {
  const ShiftOverviewCard({
    super.key,
    required this.records,
  });

  final List<AdminShiftEmployeeItem> records;

  static const _chartColors = <Color>[
    Color(0xFF0D5C4B),
    Color(0xFFDFBE8A),
    Color(0xFFC4B5FD),
    Color(0xFF5A5D7A),
    Color(0xFF9E1B32),
    Color(0xFF2563EB),
    Color(0xFF059669),
  ];

  static List<ShiftDistributionSlice> buildSlices(
    List<AdminShiftEmployeeItem> items,
  ) {
    final counts = <String, int>{};
    for (final item in items) {
      final key = item.isAssigned ? item.shiftName : 'Unassigned';
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = items.isEmpty ? 1 : items.length;
    final top = sorted.take(5).toList();
    if (sorted.length > 5) {
      final rest = sorted.skip(5).fold<int>(0, (sum, e) => sum + e.value);
      if (rest > 0) {
        top.add(MapEntry('Others', rest));
      }
    }

    return [
      for (var i = 0; i < top.length; i++)
        ShiftDistributionSlice(
          label: top[i].key,
          count: top[i].value,
          percent: ((top[i].value / total) * 100).round(),
          color: _chartColors[i % _chartColors.length],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final slices = buildSlices(records);
    final total = records.length;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF0FA),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.language_rounded,
                  size: 16,
                  color: Color(0xFF4338CA),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shift Overview',
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    Text(
                      'Employee distribution across shifts',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 10.5,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFA7F3D0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$total Total',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF065F46),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 86,
                height: 86,
                child: CustomPaint(
                  painter: _ShiftDonutPainter(
                    slices: slices,
                    total: total,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          'Total',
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
              ),
              const SizedBox(width: 14),
              Expanded(
                child: slices.isEmpty
                    ? Text(
                        'No shift data available',
                        style: portalText(
                          fontSize: 11,
                          color: PortalColors.muted,
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final slice in slices)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2.5),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6.5,
                                    height: 6.5,
                                    decoration: BoxDecoration(
                                      color: slice.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      slice.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: portalText(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: PortalColors.secondaryText,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${slice.count} (${slice.percent}%)',
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: PortalColors.heading,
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
        ],
      ),
    );
  }
}

class _ShiftDonutPainter extends CustomPainter {
  const _ShiftDonutPainter({
    required this.slices,
    required this.total,
  });

  final List<ShiftDistributionSlice> slices;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    const strokeW = 10.0;

    final trackPaint = Paint()
      ..color = const Color(0xFFEAECEF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || slices.isEmpty) return;

    var startAngle = -math.pi / 2;
    for (final s in slices) {
      if (s.count <= 0) continue;
      final sweep = (s.count / total) * math.pi * 2;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _ShiftDonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.slices != slices;
}
