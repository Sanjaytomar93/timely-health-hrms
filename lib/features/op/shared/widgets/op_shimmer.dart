import 'package:flutter/material.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';

const _opShimmerBase = Color(0xFFD8DBE4);
const _opShimmerHighlight = Color(0xFFF4F5F8);

class OpCardListShimmer extends StatelessWidget {
  const OpCardListShimmer({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.fromLTRB(14, 0, 14, 28),
  });

  final int itemCount;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Padding(
        padding: padding,
        child: Column(
          children: [
            for (var i = 0; i < itemCount; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              const _OpListCardBone(),
            ],
          ],
        ),
      ),
    );
  }
}

class OpWalkinShimmer extends StatelessWidget {
  const OpWalkinShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: double.infinity, height: 168, radius: 18),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: ShimmerBox(height: 78, radius: 14)),
                SizedBox(width: 10),
                Expanded(child: ShimmerBox(height: 78, radius: 14)),
              ],
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: ShimmerBox(height: 78, radius: 14)),
                SizedBox(width: 10),
                Expanded(child: ShimmerBox(height: 78, radius: 14)),
              ],
            ),
            SizedBox(height: 18),
            Row(
              children: [
                ShimmerBox(width: 18, height: 18, radius: 5),
                SizedBox(width: 8),
                ShimmerBox(width: 120, height: 14, radius: 5),
              ],
            ),
            SizedBox(height: 12),
            _OpListCardBone(),
            SizedBox(height: 12),
            _OpListCardBone(),
            SizedBox(height: 12),
            _OpListCardBone(),
            SizedBox(height: 12),
            _OpListCardBone(),
          ],
        ),
      ),
    );
  }
}

class OpCustomerMgmtShimmer extends StatelessWidget {
  const OpCustomerMgmtShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Column(
        children: [
          _OpListCardBone(),
          SizedBox(height: 12),
          _OpListCardBone(),
          SizedBox(height: 12),
          _OpListCardBone(),
          SizedBox(height: 12),
          _OpListCardBone(),
        ],
      ),
    );
  }
}

class OpSlotsShimmer extends StatelessWidget {
  const OpSlotsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          children: [
            _OpSlotCardBone(),
            SizedBox(height: 12),
            _OpSlotCardBone(),
            SizedBox(height: 12),
            _OpSlotCardBone(),
            SizedBox(height: 12),
            _OpSlotCardBone(),
            SizedBox(height: 12),
            _OpSlotCardBone(),
          ],
        ),
      ),
    );
  }
}

class OpRevenueShimmer extends StatelessWidget {
  const OpRevenueShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: ShimmerBox(height: 36, radius: 20)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 36, radius: 20)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 36, radius: 20)),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: ShimmerBox(height: 42, radius: 12)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 42, radius: 12)),
            ],
          ),
          SizedBox(height: 14),
          ShimmerBox(width: double.infinity, height: 120, radius: 18),
          SizedBox(height: 16),
          ShimmerBox(width: 160, height: 14, radius: 5),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 180, radius: 18),
          SizedBox(height: 16),
          ShimmerBox(width: 140, height: 14, radius: 5),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 160, radius: 18),
        ],
      ),
    );
  }
}

class OpCashClosingShimmer extends StatelessWidget {
  const OpCashClosingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: double.infinity, height: 140, radius: 18),
          SizedBox(height: 14),
          ShimmerBox(width: 150, height: 14, radius: 5),
          SizedBox(height: 14),
          ShimmerBox(width: double.infinity, height: 220, radius: 18),
          SizedBox(height: 14),
          ShimmerBox(width: double.infinity, height: 160, radius: 18),
        ],
      ),
    );
  }
}

class OpDetailSheetShimmer extends StatelessWidget {
  const OpDetailSheetShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: _opShimmerBase,
      highlightColor: _opShimmerHighlight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: double.infinity, height: 88, radius: 16),
            SizedBox(height: 14),
            ShimmerBox(width: 120, height: 12, radius: 5),
            SizedBox(height: 10),
            ShimmerBox(width: double.infinity, height: 14, radius: 5),
            SizedBox(height: 8),
            ShimmerBox(width: double.infinity, height: 14, radius: 5),
            SizedBox(height: 8),
            ShimmerBox(width: 180, height: 14, radius: 5),
            SizedBox(height: 16),
            ShimmerBox(width: 100, height: 12, radius: 5),
            SizedBox(height: 10),
            ShimmerBox(width: double.infinity, height: 72, radius: 14),
            SizedBox(height: 12),
            ShimmerBox(width: double.infinity, height: 72, radius: 14),
            SizedBox(height: 12),
            ShimmerBox(width: double.infinity, height: 72, radius: 14),
          ],
        ),
      ),
    );
  }
}

class _OpListCardBone extends StatelessWidget {
  const _OpListCardBone();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E5EC)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerBox(width: 42, height: 42, radius: 12),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 140, height: 14),
                    SizedBox(height: 8),
                    ShimmerBox(width: 100, height: 10),
                  ],
                ),
              ),
              ShimmerBox(width: 56, height: 22, radius: 20),
            ],
          ),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 48, radius: 10),
          SizedBox(height: 10),
          ShimmerBox(width: double.infinity, height: 36, radius: 10),
        ],
      ),
    );
  }
}

class _OpSlotCardBone extends StatelessWidget {
  const _OpSlotCardBone();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E5EC)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: ShimmerBox(width: double.infinity, height: 14)),
              SizedBox(width: 10),
              ShimmerBox(width: 64, height: 22, radius: 20),
            ],
          ),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 40, radius: 10),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: ShimmerBox(height: 28, radius: 8)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 28, radius: 8)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 28, radius: 8)),
            ],
          ),
        ],
      ),
    );
  }
}
