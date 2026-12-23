import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';

class PortalStatCard extends StatelessWidget {
  const PortalStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.caption,
  });

  static const height = 74.0;

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? caption;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
    decoration: BoxDecoration(
      color: Color.alphaBlend(color.withValues(alpha: .07), Colors.white),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: .26)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  label.toUpperCase(),
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.secondaryText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(icon, size: 14, color: color),
          ],
        ),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: portalText(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ),
        if (caption != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              caption!,
              style: portalText(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: PortalColors.secondaryText,
              ),
            ),
          ),
      ],
    ),
  );
}
