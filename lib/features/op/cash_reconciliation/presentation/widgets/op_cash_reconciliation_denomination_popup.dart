import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/models/op_cash_reconciliation_api_response.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/models/op_cash_reconciliation_ui.dart';

class OpCashReconciliationDenominationPopup extends StatefulWidget {
  const OpCashReconciliationDenominationPopup({
    super.key,
    required this.initialDenominations,
    required this.readOnly,
    required this.onSave,
    this.title = 'Pharmacy Cash Denominations',
  });

  final List<OpDenominationEntry> initialDenominations;
  final bool readOnly;
  final void Function(int totalAmount, List<OpDenominationEntry> breakdown)
      onSave;
  final String title;

  @override
  State<OpCashReconciliationDenominationPopup> createState() =>
      _OpCashReconciliationDenominationPopupState();
}

class _OpCashReconciliationDenominationPopupState
    extends State<OpCashReconciliationDenominationPopup> {
  late final Map<int, TextEditingController> _controllers;
  late bool _isEditing;

  @override
  void initState() {
    super.initState();
    _isEditing = !widget.readOnly;
    final initialMap = <int, int>{};
    for (final entry in widget.initialDenominations) {
      if (OpCashReconciliationUi.denominations.contains(entry.denomination) &&
          entry.qty > 0) {
        initialMap[entry.denomination] =
            (initialMap[entry.denomination] ?? 0) + entry.qty;
      }
    }
    _controllers = {
      for (final d in OpCashReconciliationUi.denominations)
        d: TextEditingController(
          text: (initialMap[d] ?? 0) > 0 ? '${initialMap[d]}' : '',
        ),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _effectiveReadOnly => widget.readOnly && !_isEditing;

  int _qtyOf(int denom) =>
      int.tryParse(_controllers[denom]?.text.trim() ?? '') ?? 0;

  int get _totalNotes {
    var sum = 0;
    for (final d in OpCashReconciliationUi.denominations) {
      sum += _qtyOf(d);
    }
    return sum;
  }

  int get _totalAmount {
    var sum = 0;
    for (final d in OpCashReconciliationUi.denominations) {
      sum += d * _qtyOf(d);
    }
    return sum;
  }

  void _clear() {
    if (_effectiveReadOnly) return;
    HapticFeedback.selectionClick();
    for (final c in _controllers.values) {
      c.clear();
    }
    setState(() {});
  }

  void _apply() {
    final breakdown = <OpDenominationEntry>[];
    for (final d in OpCashReconciliationUi.denominations) {
      final q = _qtyOf(d);
      if (q > 0) {
        breakdown.add(
          OpDenominationEntry(denomination: d, qty: q, amount: d * q),
        );
      }
    }
    widget.onSave(_totalAmount, breakdown);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            if (_effectiveReadOnly)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: const BoxDecoration(
                  color: PortalColors.brandTint,
                  border: Border(
                    bottom: BorderSide(color: PortalColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: PortalColors.brand,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "Saved entry is locked. Click 'Edit' above to modify.",
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PortalColors.heading,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Flexible(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PortalColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTableHeader(),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: PortalColors.border,
                    ),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: OpCashReconciliationUi.denominations.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: PortalColors.border,
                        ),
                        itemBuilder: (_, i) => _buildRow(
                          OpCashReconciliationUi.denominations[i],
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: PortalColors.border,
                    ),
                    Container(
                      color: PortalColors.brandTint,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TOTAL CASH · $_totalNotes notes',
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: PortalColors.brand,
                            ),
                          ),
                          Text(
                            OpCashReconciliationUi.formatIndianCurrency(
                              _totalAmount,
                            ),
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: PortalColors.brand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: PortalColors.border)),
              ),
              child: Row(
                children: [
                  if (!_effectiveReadOnly)
                    OutlinedButton(
                      onPressed: _clear,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PortalColors.red,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        minimumSize: const Size(84, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        'Clear',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: PortalColors.red,
                        ),
                      ),
                    ),
                  if (!_effectiveReadOnly) const SizedBox(width: 12),
                  if (_effectiveReadOnly)
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: PortalColors.secondaryText,
                            side: const BorderSide(color: PortalColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Close',
                            style: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: PortalColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: _apply,
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 17,
                          ),
                          label: Text(
                            'Apply ${OpCashReconciliationUi.formatIndianCurrency(_totalAmount)}',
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
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
              Icons.payments_outlined,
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
                  'Cash Denomination',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _effectiveReadOnly
                      ? '${widget.title} · View Only'
                      : widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          if (widget.readOnly) ...[
            GestureDetector(
              onTap: () => setState(() => _isEditing = !_isEditing),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _effectiveReadOnly
                          ? Icons.edit_outlined
                          : Icons.lock_outline_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _effectiveReadOnly ? 'Edit' : 'Lock',
                      style: portalText(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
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

  Widget _buildTableHeader() {
    return Container(
      color: PortalColors.brandTint,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              'DENOMINATION',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: PortalColors.brand,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              'QTY',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: PortalColors.brand,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'AMOUNT',
              textAlign: TextAlign.right,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: PortalColors.brand,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(int denom) {
    final count = _qtyOf(denom);
    final amt = denom * count;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              alignment: Alignment.centerLeft,
              child: Text(
                '₹$denom',
                style: portalText(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.heading,
                ),
              ),
            ),
          ),
          const VerticalDivider(
            width: 1,
            thickness: 1,
            color: PortalColors.border,
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Center(
                child: _effectiveReadOnly
                    ? Text(
                        count > 0 ? '$count' : '0',
                        style: portalText(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: count > 0
                              ? PortalColors.heading
                              : const Color(0xFF94A3B8),
                        ),
                      )
                    : SizedBox(
                        height: 36,
                        child: TextField(
                          controller: _controllers[denom],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(5),
                          ],
                          onChanged: (_) => setState(() {}),
                          style: portalText(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: PortalColors.heading,
                          ),
                          decoration: InputDecoration(
                            hintText: '0',
                            hintStyle: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                            contentPadding: EdgeInsets.zero,
                            fillColor: Colors.white,
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide:
                                  const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide:
                                  const BorderSide(color: Color(0xFFCBD5E1)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: PortalColors.brand,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const VerticalDivider(
            width: 1,
            thickness: 1,
            color: PortalColors.border,
          ),
          Expanded(
            flex: 3,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              alignment: Alignment.centerRight,
              child: Text(
                amt > 0
                    ? OpCashReconciliationUi.formatIndianCurrency(amt)
                    : '—',
                style: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: amt > 0 ? PortalColors.brand : const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
