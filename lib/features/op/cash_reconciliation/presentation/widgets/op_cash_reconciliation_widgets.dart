import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/models/op_cash_reconciliation_ui.dart';

class OpCashReconciliationTopBar extends StatelessWidget {
  const OpCashReconciliationTopBar({super.key, this.onMenuTap});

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
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: PortalColors.brandTint,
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
                  'Cash Reconciliation',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  'Clinic • Lab • Retail Pharmacy',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          const TopNotificationButton(width: 34, height: 34),
        ],
      ),
    );
  }
}

class OpCashReconciliationPeriodBar extends StatelessWidget {
  const OpCashReconciliationPeriodBar({
    super.key,
    required this.periods,
    required this.selectedPeriod,
    required this.onSelected,
  });

  final List<String> periods;
  final String selectedPeriod;
  final ValueChanged<String> onSelected;

  int _flexFor(String label) {
    switch (label) {
      case 'Today':
        return 14;
      case 'Yesterday':
        return 19;
      case 'Last 7 Days':
        return 22;
      case 'This Month':
      case 'Last Month':
        return 21;
      default:
        return 18;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < periods.length; i++) ...[
            if (i > 0) const SizedBox(width: 2.5),
            Expanded(
              flex: _flexFor(periods[i]),
              child: _PeriodPill(
                label: periods[i],
                selected: periods[i] == selectedPeriod,
                onTap: () => onSelected(periods[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodPill extends StatelessWidget {
  const _PeriodPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 33,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF26204A) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: portalText(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : PortalColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class OpCashReconciliationHeroCard extends StatelessWidget {
  const OpCashReconciliationHeroCard({super.key, required this.totals});

  final OpCashReconciliationTotalsUi totals;

  @override
  Widget build(BuildContext context) {
    final statusStyle = OpCashReconciliationUi.statusStyle(totals.statusType);
    final dwColor = totals.cashDw == 0
        ? const Color(0xFF34D399)
        : (totals.cashDw > 0
            ? const Color(0xFF60A5FA)
            : const Color(0xFFFB7185));

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF26204A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF26204A).withValues(alpha: 0.32),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'GRAND TOTAL SUMMARY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFCBD5E1),
                          letterSpacing: 0.75,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusStyle.darkBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusStyle.darkBorder),
                      ),
                      child: Text(
                        statusStyle.label,
                        style: portalText(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: statusStyle.darkText,
                          letterSpacing: 0.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _HeroPrimaryMetric(
                        label: 'Total Cash',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.totalCash,
                        ),
                        valueColor: Colors.white,
                        alignment: CrossAxisAlignment.start,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroPrimaryMetric(
                        label: 'Cash Rcvd',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.cashRcvd,
                        ),
                        valueColor: const Color(0xFF34D399),
                        alignment: CrossAxisAlignment.start,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroPrimaryMetric(
                        label: 'Cash D/W',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.cashDw,
                        ),
                        valueColor: dwColor,
                        alignment: CrossAxisAlignment.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Clinic',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.clinicCash,
                        ),
                        valueColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6.5),
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Lab',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.labCash,
                        ),
                        valueColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6.5),
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Footfall',
                        value: '${totals.footfall}',
                        valueColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6.5),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Pharm. Cash',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.pharmCash,
                        ),
                        valueColor: const Color(0xFFFBBF24),
                      ),
                    ),
                    const SizedBox(width: 6.5),
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Pharm. Online',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.pharmOnline,
                        ),
                        valueColor: const Color(0xFF93C5FD),
                      ),
                    ),
                    const SizedBox(width: 6.5),
                    Expanded(
                      child: _HeroMiniStatBox(
                        label: 'Pharm. Total',
                        value: OpCashReconciliationUi.formatIndianCurrency(
                          totals.pharmTotal,
                        ),
                        valueColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
      ),
    );
  }
}

class _HeroPrimaryMetric extends StatelessWidget {
  const _HeroPrimaryMetric({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.alignment,
  });

  final String label;
  final String value;
  final Color valueColor;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: const Color(0xFFB4B2D0),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.end
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: portalText(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroMiniStatBox extends StatelessWidget {
  const _HeroMiniStatBox({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.085)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFFA8A6C8),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OpCashReconciliationBreakdownCard extends StatefulWidget {
  const OpCashReconciliationBreakdownCard({
    super.key,
    required this.rows,
    required this.totals,
    required this.onEditField,
    required this.onOpenCashDenom,
    required this.onReconcileTap,
    required this.onSaveRowTap,
    required this.onToggleEditRowTap,
  });

  final List<OpCashReconciliationRowUi> rows;
  final OpCashReconciliationTotalsUi totals;
  final void Function(int rowIndex, String fieldName) onEditField;
  final void Function(int rowIndex, bool readOnly) onOpenCashDenom;
  final void Function(int rowIndex) onReconcileTap;
  final void Function(int rowIndex) onSaveRowTap;
  final void Function(int rowIndex) onToggleEditRowTap;

  @override
  State<OpCashReconciliationBreakdownCard> createState() =>
      _OpCashReconciliationBreakdownCardState();
}

class _TableColWidths {
  const _TableColWidths({
    required this.dateW,
    required this.clinicW,
    required this.labW,
    required this.pharmCashW,
    required this.pharmOnlineW,
  });

  factory _TableColWidths.fromMaxWidth(double maxW) {
    final dateW = (maxW * 0.235).clamp(80.0, 96.0);
    final viewportW = (maxW - dateW).clamp(220.0, 640.0);
    final clinicW = viewportW * 0.19;
    final labW = viewportW * 0.21;
    final pharmCashW = viewportW * 0.285;
    final pharmOnlineW = viewportW - clinicW - labW - pharmCashW;
    return _TableColWidths(
      dateW: dateW,
      clinicW: clinicW,
      labW: labW,
      pharmCashW: pharmCashW,
      pharmOnlineW: pharmOnlineW,
    );
  }

  final double dateW;
  final double clinicW;
  final double labW;
  final double pharmCashW;
  final double pharmOnlineW;

  static const double pharmTotalW = 94.0;
  static const double footfallW = 76.0;
  static const double totalCashW = 90.0;
  static const double cashRcvdW = 110.0;
  static const double cashDwW = 82.0;
  static const double cashStatusW = 120.0;
  static const double reconciledByW = 138.0;
  static const double submittedByW = 162.0;
  static const double actionW = 124.0;

  double get scrollableWidth =>
      clinicW +
      labW +
      pharmCashW +
      pharmOnlineW +
      pharmTotalW +
      footfallW +
      totalCashW +
      cashRcvdW +
      cashDwW +
      cashStatusW +
      reconciledByW +
      submittedByW +
      actionW;
}

class _OpCashReconciliationBreakdownCardState
    extends State<OpCashReconciliationBreakdownCard> {
  final ScrollController _hScroll = ScrollController();

  static const double _groupHeaderH = 32.0;
  static const double _subHeaderH = 28.0;
  static const double _headerH = _groupHeaderH + _subHeaderH;
  static const double _rowH = 44.0;
  static const double _totalRowH = 42.0;

  @override
  void dispose() {
    _hScroll.dispose();
    super.dispose();
  }

  void _nudgeScrollRight() {
    if (!_hScroll.hasClients) return;
    final max = _hScroll.position.maxScrollExtent;
    final target = (_hScroll.offset + 180).clamp(0.0, max);
    _hScroll.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final totals = widget.totals;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 15,
                    decoration: BoxDecoration(
                      color: PortalColors.brand,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Daily Breakdown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _nudgeScrollRight,
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      'Swipe →',
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = _TableColWidths.fromMaxWidth(constraints.maxWidth);
                return Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: cols.dateW),
                      child: ClipRect(
                        child: SingleChildScrollView(
                          controller: _hScroll,
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: SizedBox(
                            width: cols.scrollableWidth,
                            child: Column(
                              children: [
                                _buildScrollableHeaderRow(cols),
                                for (var i = 0; i < rows.length; i++)
                                  _buildScrollableDataRow(i, rows[i], cols),
                                _buildScrollableTotalRow(totals, cols),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: cols.dateW,
                      child: _buildFrozenDateColumn(rows, cols.dateW),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrozenDateColumn(
    List<OpCashReconciliationRowUi> rows,
    double dateColW,
  ) {
    return Container(
      width: dateColW,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFCBD5E1))),
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 8,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: _groupHeaderH,
            decoration: const BoxDecoration(
              color: Color(0xFF1E40AF),
              border: Border(
                right: BorderSide(color: Colors.white24, width: 0.8),
                bottom: BorderSide(color: Colors.white24, width: 1),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              'DATE',
              maxLines: 1,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Container(
            height: _subHeaderH,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              'DAY',
              maxLines: 1,
              style: portalText(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1D4ED8),
                letterSpacing: 0.35,
              ),
            ),
          ),
          for (final row in rows)
            Container(
              height: _rowH,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: row.isSaved
                    ? const Color(0xFFF8FAFC)
                    : const Color(0xFFFFFBEB).withValues(alpha: 0.55),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      row.dateLabel,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                        height: 1.1,
                      ),
                    ),
                  ),
                  if (row.isActive) ...[
                    const SizedBox(height: 1),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: Text(
                        'Active',
                        style: portalText(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFB45309),
                          height: 1.05,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Container(
            height: _totalRowH,
            decoration: const BoxDecoration(
              color: PortalColors.brand,
              border: Border(top: BorderSide(color: PortalColors.brand)),
            ),
            alignment: Alignment.center,
            child: Text(
              'TOTAL',
              maxLines: 1,
              style: portalText(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableHeaderRow(_TableColWidths cols) {
    final retailPharmGroupW = cols.pharmCashW +
        cols.pharmOnlineW +
        _TableColWidths.pharmTotalW +
        _TableColWidths.footfallW;

    return SizedBox(
      height: _headerH,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Row(
                children: [
                  _groupHeaderCell(
                    'CLINIC',
                    cols.clinicW,
                    const Color(0xFF1E40AF),
                  ),
                  _groupHeaderCell(
                    'LAB',
                    cols.labW,
                    const Color(0xFF7E22CE),
                  ),
                  _groupHeaderCell(
                    'RETAIL PHARMACY',
                    retailPharmGroupW,
                    const Color(0xFFD97706),
                    align: Alignment.centerLeft,
                    horizontalPadding: 10,
                  ),
                ],
              ),
              Row(
                children: [
                  _subHeaderCell(
                    'CASH',
                    cols.clinicW,
                    const Color(0xFFEFF6FF),
                    const Color(0xFF1D4ED8),
                  ),
                  _subHeaderCell(
                    'CASH',
                    cols.labW,
                    const Color(0xFFFAF5FF),
                    const Color(0xFF7E22CE),
                  ),
                  _subHeaderCell(
                    'CASH',
                    cols.pharmCashW,
                    const Color(0xFFFFFBEB),
                    const Color(0xFFB45309),
                  ),
                  _subHeaderCell(
                    'ONLINE',
                    cols.pharmOnlineW,
                    const Color(0xFFFFFBEB),
                    const Color(0xFFB45309),
                  ),
                  _subHeaderCell(
                    'TOTAL',
                    _TableColWidths.pharmTotalW,
                    const Color(0xFFFFFBEB),
                    const Color(0xFFB45309),
                    isBold: true,
                  ),
                  _subHeaderCell(
                    'FOOTFALL',
                    _TableColWidths.footfallW,
                    const Color(0xFFFFFBEB),
                    const Color(0xFFB45309),
                  ),
                ],
              ),
            ],
          ),
          _fullHeaderCell(
            'TOTAL CASH',
            _TableColWidths.totalCashW,
            const Color(0xFF4338CA),
          ),
          _fullHeaderCell(
            'CASH RCVD',
            _TableColWidths.cashRcvdW,
            const Color(0xFF00796B),
          ),
          _fullHeaderCell(
            'CASH D/W',
            _TableColWidths.cashDwW,
            const Color(0xFF00796B),
          ),
          _fullHeaderCell(
            'CASH STATUS',
            _TableColWidths.cashStatusW,
            const Color(0xFF00796B),
          ),
          _fullHeaderCell(
            'RECONCILED BY',
            _TableColWidths.reconciledByW,
            const Color(0xFF334155),
          ),
          _fullHeaderCell(
            'EMPLOYEE SUBMITTED BY',
            _TableColWidths.submittedByW,
            const Color(0xFF334155),
          ),
          _fullHeaderCell(
            'ACTION',
            _TableColWidths.actionW,
            const Color(0xFFD97706),
          ),
        ],
      ),
    );
  }

  Widget _groupHeaderCell(
    String label,
    double width,
    Color bg, {
    Alignment align = Alignment.center,
    double horizontalPadding = 4,
  }) {
    return Container(
      width: width,
      height: _groupHeaderH,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          right: const BorderSide(color: Colors.white24, width: 0.8),
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
      alignment: align,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align,
        child: Text(
          label,
          maxLines: 1,
          style: portalText(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _subHeaderCell(
    String label,
    double width,
    Color bg,
    Color textColor, {
    bool isBold = false,
  }) {
    return Container(
      width: width,
      height: _subHeaderH,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: portalText(
            fontSize: 9,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
            color: textColor,
            letterSpacing: 0.3,
            height: 1.05,
          ),
        ),
      ),
    );
  }

  Widget _fullHeaderCell(
    String label,
    double width,
    Color bg,
  ) {
    return Container(
      width: width,
      height: _headerH,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          right: BorderSide(color: Colors.white24, width: 0.8),
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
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

  Widget _buildScrollableDataRow(
    int index,
    OpCashReconciliationRowUi row,
    _TableColWidths cols,
  ) {
    final canEditNumbers = !row.isSaved;

    return SizedBox(
      height: _rowH,
      child: Row(
        children: [
          _amountCell(
            OpCashReconciliationUi.formatIndianCurrency(
              row.clinicCash,
              includeSymbol: false,
            ),
            cols.clinicW,
            bgColor: const Color(0xFFF3F7FF),
            color: const Color(0xFF1E40AF),
          ),
          _amountCell(
            OpCashReconciliationUi.formatIndianCurrency(
              row.labCash,
              includeSymbol: false,
            ),
            cols.labW,
            bgColor: const Color(0xFFFCF7FF),
            color: const Color(0xFF6B21A8),
          ),
          _buildPharmCashCell(index, row, cols.pharmCashW),
          _editableNumberCell(
            text: canEditNumbers && row.pharmOnline == 0
                ? '0'
                : OpCashReconciliationUi.formatIndianCurrency(
                    row.pharmOnline,
                    includeSymbol: false,
                  ),
            width: cols.pharmOnlineW,
            editable: canEditNumbers,
            bgColor: const Color(0xFFFFFDF3),
            onTap: () => widget.onEditField(index, 'Pharm Online'),
          ),
          _amountCell(
            canEditNumbers && row.pharmTotal == 0
                ? '0'
                : OpCashReconciliationUi.formatIndianCurrency(
                    row.pharmTotal,
                    includeSymbol: false,
                  ),
            _TableColWidths.pharmTotalW,
            bgColor: const Color(0xFFFFFDF3),
            color: const Color(0xFF92400E),
          ),
          _editableNumberCell(
            text: '${row.footfall}',
            width: _TableColWidths.footfallW,
            editable: canEditNumbers,
            bgColor: const Color(0xFFFFFDF3),
            onTap: () => widget.onEditField(index, 'Footfall'),
          ),
          _amountCell(
            OpCashReconciliationUi.formatIndianCurrency(
              row.totalCash,
              includeSymbol: false,
            ),
            _TableColWidths.totalCashW,
            bgColor: const Color(0xFFF1F5F9),
            color: const Color(0xFF0F172A),
            bold: true,
          ),
          _buildCashRcvdCell(index, row),
          _buildCashDwCell(row),
          _buildStatusPillCell(row.statusType),
          _buildActorCell(
            row.reconciledByName,
            row.reconciledByTime,
            _TableColWidths.reconciledByW,
          ),
          _buildActorCell(
            row.submittedByName,
            row.submittedByTime,
            _TableColWidths.submittedByW,
          ),
          _buildActionCell(index, row),
        ],
      ),
    );
  }

  Widget _amountCell(
    String value,
    double width, {
    required Color bgColor,
    required Color color,
    bool bold = false,
  }) {
    return Container(
      width: width,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bgColor,
        border: const Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          maxLines: 1,
          style: portalText(
            fontSize: 11.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildPharmCashCell(
    int index,
    OpCashReconciliationRowUi row,
    double width,
  ) {
    if (row.isSaved) {
      return Container(
        width: width,
        height: _rowH,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: const BoxDecoration(
          color: Color(0xFFFFFDF3),
          border: Border(
            right: BorderSide(color: Color(0xFFE2E8F0)),
            bottom: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () => widget.onOpenCashDenom(index, true),
          behavior: HitTestBehavior.opaque,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(
                  row.pharmCash,
                  includeSymbol: false,
                ),
                maxLines: 1,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF78350F),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: width,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFDF3),
        border: Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () => widget.onEditField(index, 'Pharm Cash'),
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: const BoxConstraints(minWidth: 38),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                alignment: Alignment.center,
                child: Text(
                  row.pharmCash == 0
                      ? '0'
                      : OpCashReconciliationUi.formatIndianCurrency(
                          row.pharmCash,
                          includeSymbol: false,
                        ),
                  maxLines: 1,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 3),
            GestureDetector(
              onTap: () => widget.onOpenCashDenom(index, false),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.payments_outlined,
                  size: 11.5,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editableNumberCell({
    required String text,
    required double width,
    required bool editable,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final child = Container(
      width: width,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bgColor,
        border: const Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: editable
            ? Container(
                constraints: const BoxConstraints(minWidth: 42),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFFCD34D)),
                ),
                alignment: Alignment.center,
                child: Text(
                  text,
                  maxLines: 1,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              )
            : Text(
                text,
                maxLines: 1,
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
      ),
    );
    if (!editable) return child;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: child,
    );
  }

  Widget _buildCashRcvdCell(int index, OpCashReconciliationRowUi row) {
    const cellBg = Color(0xFFF5F4F8);

    if (!row.isReconciled || row.cashRcvd == null) {
      return Container(
        width: _TableColWidths.cashRcvdW,
        height: _rowH,
        decoration: const BoxDecoration(
          color: cellBg,
          border: Border(
            right: BorderSide(color: Color(0xFFE2E8F0)),
            bottom: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () => widget.onReconcileTap(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: PortalColors.brand,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: PortalColors.brandLight),
            ),
            child: Text(
              'Reconcile',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: _TableColWidths.cashRcvdW,
      height: _rowH,
      decoration: const BoxDecoration(
        color: cellBg,
        border: Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () => widget.onReconcileTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: PortalColors.border),
              ),
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(row.cashRcvd!),
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.brand,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 8.5,
                  color: PortalColors.green,
                ),
                const SizedBox(width: 2.5),
                Text(
                  'Reconciled',
                  style: portalText(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashDwCell(OpCashReconciliationRowUi row) {
    final dw = row.cashDw;
    final status = row.statusType;
    final Color textColor;
    if (status == OpCashStatusType.matched) {
      textColor = const Color(0xFF047857);
    } else if (status == OpCashStatusType.rcvdMore) {
      textColor = const Color(0xFF1D4ED8);
    } else if (status == OpCashStatusType.rcvdLess) {
      textColor = const Color(0xFFBE123C);
    } else {
      textColor = const Color(0xFF475569);
    }

    final String text;
    if (status == OpCashStatusType.none) {
      text = '—';
    } else if (dw.abs() < 0.5) {
      text = '0';
    } else if (dw > 0) {
      text =
          '+${OpCashReconciliationUi.formatIndianCurrency(dw, includeSymbol: false)}';
    } else {
      text =
          '-${OpCashReconciliationUi.formatIndianCurrency(dw.abs(), includeSymbol: false)}';
    }

    return Container(
      width: _TableColWidths.cashDwW,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: Color(0xFFF6FCFB),
        border: Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: portalText(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPillCell(OpCashStatusType status) {
    final style = OpCashReconciliationUi.statusStyle(status);
    final isNone = status == OpCashStatusType.none;

    return Container(
      width: _TableColWidths.cashStatusW,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: Color(0xFFF6FCFB),
        border: Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
          decoration: BoxDecoration(
            color: isNone ? const Color(0xFFE2E8F0) : style.solidBg,
            borderRadius: BorderRadius.circular(14),
            border: isNone
                ? Border.all(color: const Color(0xFFCBD5E1))
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (style.icon != null) ...[
                Icon(style.icon, size: 10, color: Colors.white),
                const SizedBox(width: 3),
              ],
              Text(
                style.label,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: isNone ? const Color(0xFF1E293B) : Colors.white,
                  letterSpacing: 0.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActorCell(String? name, String? timestamp, double width) {
    final cleanName = (name ?? '').trim();
    final cleanTime = (timestamp ?? '').trim();

    if (cleanName.isEmpty) {
      return Container(
        width: width,
        height: _rowH,
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          border: Border(
            right: BorderSide(color: Color(0xFFE2E8F0)),
            bottom: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '—',
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF94A3B8),
          ),
        ),
      );
    }

    return Container(
      width: width,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(
          right: BorderSide(color: Color(0xFFE2E8F0)),
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            cleanName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
          if (cleanTime.isNotEmpty) ...[
            const SizedBox(height: 1.5),
            Text(
              cleanTime,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 8.5,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionCell(int index, OpCashReconciliationRowUi row) {
    if (!row.isSaved) {
      return Container(
        width: _TableColWidths.actionW,
        height: _rowH,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB).withValues(alpha: 0.4),
          border: const Border(
            bottom: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: row.isSaving ? null : () => widget.onSaveRowTap(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
            decoration: BoxDecoration(
              color: row.isSaving
                  ? const Color(0xFFD97706).withValues(alpha: 0.7)
                  : const Color(0xFFD97706),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (row.isSaving)
                  const SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.save_outlined,
                    size: 12.5,
                    color: Colors.white,
                  ),
                const SizedBox(width: 4),
                Text(
                  row.isSaving ? 'Saving' : 'Save',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      width: _TableColWidths.actionW,
      height: _rowH,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF6EE7B7)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 11.5,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 3.5),
                  Text(
                    'Saved',
                    style: portalText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF065F46),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            GestureDetector(
              onTap: () => widget.onToggleEditRowTap(index),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.edit_outlined,
                  size: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollableTotalRow(
    OpCashReconciliationTotalsUi totals,
    _TableColWidths cols,
  ) {
    final statusStyle = OpCashReconciliationUi.statusStyle(totals.statusType);

    return Container(
      height: _totalRowH,
      decoration: const BoxDecoration(
        color: PortalColors.brand,
        border: Border(top: BorderSide(color: PortalColors.brand)),
      ),
      child: Row(
        children: [
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.clinicCash),
            cols.clinicW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.labCash),
            cols.labW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.pharmCash),
            cols.pharmCashW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.pharmOnline),
            cols.pharmOnlineW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.pharmTotal),
            _TableColWidths.pharmTotalW,
          ),
          _totalAmountCell(
            '${totals.footfall}',
            _TableColWidths.footfallW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.totalCash),
            _TableColWidths.totalCashW,
          ),
          _totalAmountCell(
            OpCashReconciliationUi.formatIndianCurrency(totals.cashRcvd),
            _TableColWidths.cashRcvdW,
          ),
          _totalAmountCell(
            totals.cashDw == 0
                ? '₹0'
                : OpCashReconciliationUi.formatIndianCurrency(totals.cashDw),
            _TableColWidths.cashDwW,
          ),
          Container(
            width: _TableColWidths.cashStatusW,
            height: _totalRowH,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                statusStyle.label,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          _totalAmountCell('—', _TableColWidths.reconciledByW),
          _totalAmountCell('—', _TableColWidths.submittedByW),
          _totalAmountCell(
            '—',
            _TableColWidths.actionW,
            hasBorder: false,
          ),
        ],
      ),
    );
  }

  Widget _totalAmountCell(
    String value,
    double width, {
    bool hasBorder = true,
  }) {
    return Container(
      width: width,
      height: _totalRowH,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: hasBorder
            ? Border(
                right: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              )
            : null,
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          maxLines: 1,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
