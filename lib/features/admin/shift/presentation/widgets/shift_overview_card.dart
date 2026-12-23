import 'dart:math' as math;

import 'package:flutter/material.dart';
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
    const darkPalette = <Color>[
      Color(0xFF34D399),
      Color(0xFFFBBF24),
      Color(0xFFA78BFA),
      Color(0xFF60A5FA),
      Color(0xFFF472B6),
      Color(0xFFFB923C),
    ];
    final slices = [
      for (final (i, s) in buildSlices(records).indexed)
        ShiftDistributionSlice(
          label: s.label,
          count: s.count,
          percent: s.percent,
          color: darkPalette[i % darkPalette.length],
        ),
    ];
    final total = records.length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E1B4B), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF312E81)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.donut_large_rounded,
                  size: 17,
                  color: Color(0xFFC4B5FD),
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
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Employee distribution across shifts',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 10.5,
                        color: Colors.white60,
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
                  color: const Color(0xFF34D399).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF34D399).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  '$total Total',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6EE7B7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.white.withValues(alpha: 0.16),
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
                            color: Colors.white,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          'Total',
                          style: portalText(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white60,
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
                          color: Colors.white60,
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
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${slice.count} (${slice.percent}%)',
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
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
      ..color = Colors.white.withValues(alpha: 0.12)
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
