import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';

class OpCashClosingConfirmDialog extends StatelessWidget {
  const OpCashClosingConfirmDialog({
    super.key,
    required this.dateText,
    required this.retailCash,
    required this.retailOnline,
    required this.retailFootfall,
    required this.clinicCash,
    required this.labCash,
    required this.clinicDenominations,
    required this.labDenominations,
    this.retailDenominations = const {},
    required this.onConfirm,
  });

  final String dateText;
  final int retailCash;
  final int retailOnline;
  final int retailFootfall;
  final int clinicCash;
  final int labCash;
  final Map<int, int> clinicDenominations;
  final Map<int, int> labDenominations;
  final Map<int, int> retailDenominations;
  final VoidCallback onConfirm;

  String _formatCurrency(int value) {
    final absVal = value.abs();
    final str = absVal.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
    return '${rest.replaceAll(reg, ',')},$lastThree';
  }

  void _appendDepartmentDenominations(
    List<_DenomSummaryItem> items,
    String department,
    Map<int, int> counts,
  ) {
    final keys = counts.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final note in keys) {
      final qty = counts[note] ?? 0;
      if (qty > 0) {
        items.add(
          _DenomSummaryItem(
            department: department,
            denomination: note,
            qty: qty,
          ),
        );
      }
    }
  }

  List<_DenomSummaryItem> _buildBreakdownItems() {
    final items = <_DenomSummaryItem>[];
    _appendDepartmentDenominations(items, 'Clinic', clinicDenominations);
    _appendDepartmentDenominations(items, 'Lab', labDenominations);
    _appendDepartmentDenominations(items, 'Retail', retailDenominations);
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final grandTotal = retailCash + retailOnline + clinicCash + labCash;
    final breakdownItems = _buildBreakdownItems();
    final maxHeight = MediaQuery.of(context).size.height * 0.86;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSummaryCard(grandTotal),
                    if (breakdownItems.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildDenominationBreakdown(breakdownItems),
                    ],
                    const SizedBox(height: 12),
                    _buildImportantNotice(),
                  ],
                ),
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: PortalColors.brand,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Please Re-check Your Entry',
                  style: portalText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Saving for $dateText',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
              color: Colors.white,
            ),
            tooltip: 'Close',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(int grandTotal) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PortalColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildSummaryRow(
            backgroundColor: const Color(0xFFF0FDF4),
            icon: Icons.payments_outlined,
            iconColor: const Color(0xFF059669),
            label: 'Cash',
            value: '₹${_formatCurrency(retailCash)}',
            valueColor: const Color(0xFF059669),
          ),
          const Divider(height: 1, thickness: 1, color: PortalColors.border),
          _buildSummaryRow(
            backgroundColor: const Color(0xFFF0F9FF),
            icon: Icons.language_rounded,
            iconColor: const Color(0xFF0284C7),
            label: 'Online',
            value: '₹${_formatCurrency(retailOnline)}',
            valueColor: const Color(0xFF0284C7),
          ),
          const Divider(height: 1, thickness: 1, color: PortalColors.border),
          _buildSummaryRow(
            backgroundColor: const Color(0xFFFAF5FF),
            icon: Icons.people_outline_rounded,
            iconColor: const Color(0xFF7C3AED),
            label: 'FootFall',
            value: '$retailFootfall',
            valueColor: const Color(0xFF7C3AED),
          ),
          if (clinicCash > 0) ...[
            const Divider(height: 1, thickness: 1, color: PortalColors.border),
            _buildSummaryRow(
              backgroundColor: const Color(0xFFF5F8FF),
              icon: Icons.local_hospital_outlined,
              iconColor: const Color(0xFF2563EB),
              label: 'Clinic Cash',
              value: '₹${_formatCurrency(clinicCash)}',
              valueColor: const Color(0xFF2563EB),
            ),
          ],
          if (labCash > 0) ...[
            const Divider(height: 1, thickness: 1, color: PortalColors.border),
            _buildSummaryRow(
              backgroundColor: const Color(0xFFFAF5FF),
              icon: Icons.biotech_outlined,
              iconColor: const Color(0xFF9333EA),
              label: 'Lab Cash',
              value: '₹${_formatCurrency(labCash)}',
              valueColor: const Color(0xFF9333EA),
            ),
          ],
          const Divider(height: 1, thickness: 1, color: PortalColors.border),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'GRAND TOTAL',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: PortalColors.brand,
                  ),
                ),
                Text(
                  '₹${_formatCurrency(grandTotal)}',
                  style: portalText(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: PortalColors.brand,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required Color backgroundColor,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      color: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 8),
          Text(
            label,
            style: portalText(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: iconColor,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: portalText(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDenominationBreakdown(List<_DenomSummaryItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PortalColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: PortalColors.brandTint,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              'CASH DENOMINATION BREAKDOWN',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: PortalColors.brand,
              ),
            ),
          ),
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: PortalColors.border,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Text(
                    '${items[i].department} · ₹${items[i].denomination} × ${items[i].qty}',
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PortalColors.heading,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatCurrency(items[i].denomination * items[i].qty),
                    style: portalText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.brand,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImportantNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 17,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF991B1B),
                  height: 1.4,
                ),
                children: [
                  TextSpan(
                    text: 'IMPORTANT: ',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                  const TextSpan(text: 'Once saved, this entry '),
                  TextSpan(
                    text: 'cannot be edited',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF7F1D1D),
                    ),
                  ),
                  const TextSpan(
                    text: '. If you need to make any changes later, ',
                  ),
                  TextSpan(
                    text: 'please contact your administrator.',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF7F1D1D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: PortalColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 46,
        child: ElevatedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm();
          },
          icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
          label: Text(
            'Yes, Save Permanently',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: PortalColors.brand,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
    );
  }
}

class _DenomSummaryItem {
  const _DenomSummaryItem({
    required this.department,
    required this.denomination,
    required this.qty,
  });

  final String department;
  final int denomination;
  final int qty;
}
