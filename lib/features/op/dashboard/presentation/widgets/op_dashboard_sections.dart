import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_ui.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

class OpStickyHeader extends StatelessWidget {
  const OpStickyHeader({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF26204A),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onMenuTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: OpColors.primaryTint,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                'assets/icons/top_bar/ic_top_menu.svg',
                width: 18,
                height: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OP Dashboard',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  'Overview & quick actions',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          const TopNotificationButton(),
        ],
      ),
    );
  }
}

class OpSearchFiltersBar extends StatelessWidget {
  const OpSearchFiltersBar({
    super.key,
    required this.searchController,
    required this.filters,
    required this.selectedPeriod,
    required this.onPeriodSelected,
  });

  final TextEditingController searchController;
  final List<String> filters;
  final String selectedPeriod;
  final ValueChanged<String> onPeriodSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, size: 16, color: Color(0xFF94A3B8)),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: searchController,
                  style: portalText(fontSize: 12, color: OpColors.heading),
                  decoration: InputDecoration(
                    hintText: 'Search patients, doctors, MRN...',
                    hintStyle: portalText(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        OpPeriodFiltersRow(
          filters: filters,
          selected: selectedPeriod,
          onSelected: onPeriodSelected,
        ),
      ],
    );
  }
}

class OpPeriodFiltersRow extends StatelessWidget {
  const OpPeriodFiltersRow({
    super.key,
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - (3 * 6)) / 4;

        return SizedBox(
          height: 32,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < filters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => onSelected(filters[i]),
                    child: Container(
                      width: itemWidth,
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: filters[i] == selected
                            ? const Color(0xFF26204A)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: filters[i] == selected
                              ? const Color(0xFF26204A)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          filters[i],
                          maxLines: 1,
                          style: portalText(
                            fontSize: 12,
                            fontWeight: filters[i] == selected
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: filters[i] == selected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class OpRegisterBanner extends StatelessWidget {
  const OpRegisterBanner({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _radius = 16.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF26204A).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(_radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_radius),
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF26204A),
              borderRadius: BorderRadius.circular(_radius),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Color(0xFF34D399),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Register Patient',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Add new OP patient',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xCCDDD6FE),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Add Customer',
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF26204A),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: Color(0xFF26204A),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OpQuickActionsRow extends StatelessWidget {
  const OpQuickActionsRow({super.key, required this.actions, this.onTap});

  final List<OpQuickActionUi> actions;
  final ValueChanged<OpQuickActionUi>? onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - (3 * 8)) / 4;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                GestureDetector(
                  onTap: onTap == null ? null : () => onTap!(actions[i]),
                  child: Container(
                    width: itemWidth,
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE9E7F2)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0C0F172A),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: actions[i].tint,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: actions[i].accent.withValues(alpha: 0.18),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            actions[i].icon,
                            size: 16,
                            color: actions[i].accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            actions[i].label,
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class OpTotalCollectedCard extends StatelessWidget {
  const OpTotalCollectedCard({super.key, required this.data});

  final OpCollectedUi data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF26204A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF26204A).withValues(alpha: 0.35),
            blurRadius: 14,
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
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0x3334D399),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0x4D34D399)),
                ),
                alignment: Alignment.center,
                child: Text(
                  '₹',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF34D399),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'TOTAL COLLECTED',
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFDDD6FE),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 9),
          Text(
            data.amount,
            style: portalText(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < data.breakdown.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.breakdown[i].label,
                          style: portalText(
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xB3DDD6FE),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          data.breakdown[i].value,
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: data.breakdown[i].color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class OpMetricsGrid extends StatelessWidget {
  const OpMetricsGrid({
    super.key,
    required this.metrics,
  });

  final List<OpMetricUi> metrics;

  @override
  Widget build(BuildContext context) {
    final cards = metrics.take(5).toList();
    const gap = 6.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardW = (constraints.maxWidth - (gap * 3)) / 4;
        return SizedBox(
          height: 74,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, i) {
              return SizedBox(
                width: cardW,
                child: _StatCard(data: cards[i]),
              );
            },
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final OpMetricUi data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8ECF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    data.title.toUpperCase(),
                    maxLines: 1,
                    softWrap: false,
                    style: portalText(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF94A3B8),
                      letterSpacing: 0.15,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 28,
                height: 28,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: data.tint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    data.icon,
                    size: 16,
                    color: data.accent,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF0F172A),
              height: 1.05,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}
