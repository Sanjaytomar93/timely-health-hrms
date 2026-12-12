import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/models/op_cash_reconciliation_api_response.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/models/op_cash_reconciliation_ui.dart';

class OpCashReconciliationPopupSeed {
  const OpCashReconciliationPopupSeed({
    this.pharmEmp = const [],
    this.pharmRcvd = const [],
    this.clinicEmp = const [],
    this.clinicRcvd = const [],
    this.labEmp = const [],
    this.labRcvd = const [],
  });

  final List<OpDenominationEntry> pharmEmp;
  final List<OpDenominationEntry> pharmRcvd;
  final List<OpDenominationEntry> clinicEmp;
  final List<OpDenominationEntry> clinicRcvd;
  final List<OpDenominationEntry> labEmp;
  final List<OpDenominationEntry> labRcvd;
}

class OpCashReconciliationPopupResult {
  const OpCashReconciliationPopupResult({
    required this.pharmEmpBreakdown,
    required this.pharmRcvdBreakdown,
    required this.clinicBreakdown,
    required this.clinicRcvdBreakdown,
    required this.labBreakdown,
    required this.labRcvdBreakdown,
  });

  final List<OpDenominationEntry> pharmEmpBreakdown;
  final List<OpDenominationEntry> pharmRcvdBreakdown;
  final List<OpDenominationEntry> clinicBreakdown;
  final List<OpDenominationEntry> clinicRcvdBreakdown;
  final List<OpDenominationEntry> labBreakdown;
  final List<OpDenominationEntry> labRcvdBreakdown;
}

class OpCashReconciliationPopup extends StatefulWidget {
  const OpCashReconciliationPopup({
    super.key,
    required this.rowLabel,
    required this.seed,
    required this.onSave,
  });

  final String rowLabel;
  final OpCashReconciliationPopupSeed seed;
  final Future<bool> Function(OpCashReconciliationPopupResult result) onSave;

  @override
  State<OpCashReconciliationPopup> createState() =>
      _OpCashReconciliationPopupState();
}

class _OpCashReconciliationPopupState
    extends State<OpCashReconciliationPopup> {
  int _activeTab = 1; // Default to Reconciled Cash, easy switch to Employee Entry
  bool _saving = false;

  late final Map<int, TextEditingController> _clEmp;
  late final Map<int, TextEditingController> _lbEmp;
  late final Map<int, TextEditingController> _phEmp;
  late final Map<int, TextEditingController> _clRcvd;
  late final Map<int, TextEditingController> _lbRcvd;
  late final Map<int, TextEditingController> _phRcvd;

  Map<int, TextEditingController> _buildMap(
    List<OpDenominationEntry> entries,
  ) {
    final qtyMap = <int, int>{};
    for (final e in entries) {
      if (OpCashReconciliationUi.denominations.contains(e.denomination) &&
          e.qty > 0) {
        qtyMap[e.denomination] = (qtyMap[e.denomination] ?? 0) + e.qty;
      }
    }
    return {
      for (final d in OpCashReconciliationUi.denominations)
        d: TextEditingController(
          text: (qtyMap[d] ?? 0) > 0 ? '${qtyMap[d]}' : '',
        ),
    };
  }

  @override
  void initState() {
    super.initState();
    _clEmp = _buildMap(widget.seed.clinicEmp);
    _lbEmp = _buildMap(widget.seed.labEmp);
    _phEmp = _buildMap(widget.seed.pharmEmp);
    _clRcvd = _buildMap(widget.seed.clinicRcvd);
    _lbRcvd = _buildMap(widget.seed.labRcvd);
    _phRcvd = _buildMap(widget.seed.pharmRcvd);
  }

  @override
  void dispose() {
    for (final map in [_clEmp, _lbEmp, _phEmp, _clRcvd, _lbRcvd, _phRcvd]) {
      for (final c in map.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  int _qty(Map<int, TextEditingController> map, int denom) =>
      int.tryParse(map[denom]?.text.trim() ?? '') ?? 0;

  int _sumMap(Map<int, TextEditingController> map) {
    var total = 0;
    for (final d in OpCashReconciliationUi.denominations) {
      total += d * _qty(map, d);
    }
    return total;
  }

  List<OpDenominationEntry> _toBreakdown(Map<int, TextEditingController> map) {
    final list = <OpDenominationEntry>[];
    for (final d in OpCashReconciliationUi.denominations) {
      final q = _qty(map, d);
      if (q > 0) {
        list.add(OpDenominationEntry(denomination: d, qty: q, amount: d * q));
      }
    }
    return list;
  }

  int get _empClinicTotal => _sumMap(_clEmp);
  int get _empLabTotal => _sumMap(_lbEmp);
  int get _empPharmTotal => _sumMap(_phEmp);
  int get _grandEmpTotal => _empClinicTotal + _empLabTotal + _empPharmTotal;

  int get _rcvdClinicTotal => _sumMap(_clRcvd);
  int get _rcvdLabTotal => _sumMap(_lbRcvd);
  int get _rcvdPharmTotal => _sumMap(_phRcvd);
  int get _grandRcvdTotal =>
      _rcvdClinicTotal + _rcvdLabTotal + _rcvdPharmTotal;

  void _clearBoth() {
    if (_saving) return;
    HapticFeedback.selectionClick();
    for (final map in [_clEmp, _lbEmp, _phEmp, _clRcvd, _lbRcvd, _phRcvd]) {
      for (final c in map.values) {
        c.clear();
      }
    }
    setState(() {});
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);

    final ok = await widget.onSave(
      OpCashReconciliationPopupResult(
        pharmEmpBreakdown: _toBreakdown(_phEmp),
        pharmRcvdBreakdown: _toBreakdown(_phRcvd),
        clinicBreakdown: _toBreakdown(_clEmp),
        clinicRcvdBreakdown: _toBreakdown(_clRcvd),
        labBreakdown: _toBreakdown(_lbEmp),
        labRcvdBreakdown: _toBreakdown(_lbRcvd),
      ),
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.9;
    final isRcvd = _activeTab == 1;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModalHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTabButton(
                        title: 'EMPLOYEE ENTRY',
                        amount: _grandEmpTotal,
                        selected: !isRcvd,
                        activeColor: PortalColors.secondaryText,
                        onTap: () => setState(() => _activeTab = 0),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildTabButton(
                        title: 'Reconciled Cash',
                        amount: _grandRcvdTotal,
                        selected: isRcvd,
                        activeColor: PortalColors.brand,
                        onTap: () => setState(() => _activeTab = 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PortalColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: isRcvd
                          ? PortalColors.brand
                          : PortalColors.secondaryText,
                      child: Row(
                        children: [
                          Icon(
                            isRcvd
                                ? Icons.check_circle_outline_rounded
                                : Icons.inventory_2_outlined,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isRcvd ? 'Reconciled Cash' : 'EMPLOYEE ENTRY',
                              style: portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            'Editable',
                            style: portalText(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildColumnsHeader(),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFE2E8F0),
                    ),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: OpCashReconciliationUi.denominations.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFFF1F5F9),
                        ),
                        itemBuilder: (_, i) {
                          final d = OpCashReconciliationUi.denominations[i];
                          return _buildDenomRow(
                            denom: d,
                            clMap: isRcvd ? _clRcvd : _clEmp,
                            lbMap: isRcvd ? _lbRcvd : _lbEmp,
                            phMap: isRcvd ? _phRcvd : _phEmp,
                            isTeal: isRcvd,
                          );
                        },
                      ),
                    ),
                    _buildSectionTotalsFooter(isRcvd: isRcvd),
                  ],
                ),
              ),
            ),
            _buildModalFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildModalHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      color: PortalColors.brand,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.payments_outlined,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cash Reconciliation',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Reconciling for ${widget.rowLabel.isNotEmpty ? widget.rowLabel : 'Selected Date'}',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _saving ? null : () => Navigator.of(context).pop(),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.close_rounded,
                size: 17,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required int amount,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              OpCashReconciliationUi.formatIndianCurrency(amount),
              maxLines: 1,
              style: portalText(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColumnsHeader() {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              'DENOM',
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'CLINIC',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF2563EB),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'LAB',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF9333EA),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'PHARM',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFD97706),
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: Text(
              'AMOUNT',
              textAlign: TextAlign.right,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDenomRow({
    required int denom,
    required Map<int, TextEditingController> clMap,
    required Map<int, TextEditingController> lbMap,
    required Map<int, TextEditingController> phMap,
    required bool isTeal,
  }) {
    final totalAmt = (_qty(clMap, denom) + _qty(lbMap, denom) + _qty(phMap, denom)) * denom;
    final focusColor =
        isTeal ? PortalColors.brand : const Color(0xFF64748B);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '₹$denom ',
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  TextSpan(
                    text: '×',
                    style: portalText(
                      fontSize: 11,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: _qtyBox(
                controller: clMap[denom]!,
                tint: const Color(0xFFEFF6FF),
                focusColor: focusColor,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: _qtyBox(
                controller: lbMap[denom]!,
                tint: const Color(0xFFFAF5FF),
                focusColor: focusColor,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: _qtyBox(
                controller: phMap[denom]!,
                tint: const Color(0xFFFFFBEB),
                focusColor: focusColor,
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                totalAmt > 0
                    ? OpCashReconciliationUi.formatIndianCurrency(
                        totalAmt,
                        includeSymbol: false,
                      )
                    : '—',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF334155),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtyBox({
    required TextEditingController controller,
    required Color tint,
    required Color focusColor,
  }) {
    return SizedBox(
      height: 30,
      child: TextField(
        controller: controller,
        enabled: !_saving,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        style: portalText(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: tint,
          hintText: '0',
          hintStyle: portalText(
            fontSize: 11,
            color: const Color(0xFF94A3B8),
          ),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 6,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: focusColor, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTotalsFooter({required bool isRcvd}) {
    final cTot = isRcvd ? _rcvdClinicTotal : _empClinicTotal;
    final lTot = isRcvd ? _rcvdLabTotal : _empLabTotal;
    final pTot = isRcvd ? _rcvdPharmTotal : _empPharmTotal;
    final gTot = cTot + lTot + pTot;
    final bg = isRcvd ? PortalColors.brand : const Color(0xFFE2E8F0);
    final fg = isRcvd ? Colors.white : const Color(0xFF1E293B);

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              'TOTAL',
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(cTot),
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(lTot),
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(pTot),
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                OpCashReconciliationUi.formatIndianCurrency(gTot),
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Employee: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      TextSpan(
                        text: OpCashReconciliationUi.formatIndianCurrency(
                          _grandEmpTotal,
                        ),
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      TextSpan(
                        text: '  →  Executive: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      TextSpan(
                        text: OpCashReconciliationUi.formatIndianCurrency(
                          _grandRcvdTotal,
                        ),
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(
                onPressed: _saving ? null : _clearBoth,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE11D48),
                  side: const BorderSide(color: Color(0xFFFDA4AF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  'Clear Both',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFE11D48),
                  ),
                ),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF475569),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _saving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PortalColors.brand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 14),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : 'Save (${OpCashReconciliationUi.formatIndianCurrency(_grandRcvdTotal)})',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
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
