import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';

class OpDenominationSheet extends StatefulWidget {
  const OpDenominationSheet({
    super.key,
    required this.departmentTitle,
    required this.initialCounts,
    required this.onSave,
    this.dateText,
    this.readOnly = false,
  });

  final String departmentTitle;
  final Map<int, int> initialCounts;
  final ValueChanged<Map<int, int>> onSave;
  final String? dateText;
  /// View-only after save (React CashDenominationPopup `readOnly`).
  final bool readOnly;

  static const List<int> notes = [500, 200, 100, 50, 20, 10, 5, 2, 1];

  @override
  State<OpDenominationSheet> createState() => _OpDenominationSheetState();
}

class _OpDenominationSheetState extends State<OpDenominationSheet> {
  late final Map<int, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final note in OpDenominationSheet.notes)
        note: TextEditingController(
          text: (widget.initialCounts[note] ?? 0) > 0
              ? (widget.initialCounts[note] ?? 0).toString()
              : '',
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

  int _countFor(int note) {
    return int.tryParse(_controllers[note]?.text.trim() ?? '') ?? 0;
  }

  int get _totalAmount {
    int sum = 0;
    for (final note in OpDenominationSheet.notes) {
      sum += note * _countFor(note);
    }
    return sum;
  }

  String _formatCurrency(int value) {
    final absVal = value.abs();
    final str = absVal.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
    return '${rest.replaceAll(reg, ',')},$lastThree';
  }

  void _onClearTap() {
    HapticFeedback.selectionClick();
    for (final c in _controllers.values) {
      c.clear();
    }
    setState(() {});
  }

  void _onSaveTap() {
    HapticFeedback.lightImpact();
    final counts = <int, int>{};
    for (final note in OpDenominationSheet.notes) {
      counts[note] = _countFor(note);
    }
    widget.onSave(counts);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.86;
    final String subtitle;
    if (widget.readOnly) {
      subtitle = (widget.dateText != null && widget.dateText!.isNotEmpty)
          ? 'Breakdown for ${widget.departmentTitle} · ${widget.dateText}'
          : 'Denomination breakdown';
    } else {
      subtitle = (widget.dateText != null && widget.dateText!.isNotEmpty)
          ? 'Entry for ${widget.departmentTitle} · ${widget.dateText}'
          : 'Entry for ${widget.departmentTitle}';
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context, subtitle),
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
                        itemCount: OpDenominationSheet.notes.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: PortalColors.border,
                        ),
                        itemBuilder: (context, index) {
                          final note = OpDenominationSheet.notes[index];
                          return _buildDenominationRow(note);
                        },
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: PortalColors.border,
                    ),
                    _buildTableTotalRow(),
                  ],
                ),
              ),
            ),
            _buildFooterActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String subtitle) {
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
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Cash Denomination',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (widget.readOnly) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'View Only',
                          style: portalText(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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

  Widget _buildDenominationRow(int note) {
    final count = _countFor(note);
    final subtotal = note * count;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '₹$note',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    TextSpan(
                      text: ' ×',
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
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
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _controllers[note],
                    enabled: !widget.readOnly,
                    readOnly: widget.readOnly,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: portalText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: PortalColors.heading,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                      ),
                      contentPadding: EdgeInsets.zero,
                      fillColor: widget.readOnly
                          ? const Color(0xFFF1F5F9)
                          : Colors.white,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: PortalColors.brand,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: widget.readOnly
                        ? null
                        : (_) => setState(() {}),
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              alignment: Alignment.centerRight,
              child: Text(
                subtotal > 0 ? '₹${_formatCurrency(subtotal)}' : '—',
                style: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: subtotal > 0
                      ? PortalColors.brand
                      : const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableTotalRow() {
    return Container(
      color: PortalColors.brandTint,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'TOTAL CASH',
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: PortalColors.brand,
            ),
          ),
          Text(
            '₹${_formatCurrency(_totalAmount)}',
            style: portalText(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: PortalColors.brand,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: PortalColors.border)),
      ),
      child: widget.readOnly
          ? Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: Text(
                    'Close',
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
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            )
          : Row(
              children: [
                OutlinedButton(
                  onPressed: _onClearTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PortalColors.red,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    minimumSize: const Size(84, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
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
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _onSaveTap,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 17,
                      ),
                      label: Text(
                        'Apply ₹${_formatCurrency(_totalAmount)}',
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
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
