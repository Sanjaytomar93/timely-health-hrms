import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/datasources/op_cash_reconciliation_remote_datasource.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/models/op_cash_reconciliation_api_response.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/models/op_cash_reconciliation_ui.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/widgets/op_cash_reconciliation_denomination_popup.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/widgets/op_cash_reconciliation_popup.dart';
import 'package:timelay_health/features/op/cash_reconciliation/presentation/widgets/op_cash_reconciliation_widgets.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

class OpCashReconciliationScreen extends StatefulWidget {
  const OpCashReconciliationScreen({
    super.key,
    this.onMenuTap,
    this.remoteDataSource,
  });

  final VoidCallback? onMenuTap;
  final OpCashReconciliationRemoteDataSource? remoteDataSource;

  @override
  State<OpCashReconciliationScreen> createState() =>
      _OpCashReconciliationScreenState();
}

class _OpCashReconciliationScreenState
    extends State<OpCashReconciliationScreen> {
  late final OpCashReconciliationRemoteDataSource _remoteDataSource =
      widget.remoteDataSource ?? OpCashReconciliationRemoteDataSource();

  String _selectedPeriod = 'Today';
  late DateTime _fromDate;
  late DateTime _toDate;
  late int _selectedYr;
  late int _selectedMth;

  bool _isLoading = true;
  String? _errorMessage;
  int _requestId = 0;

  List<OpCashReconciliationRowUi> _rows = const [];

  @override
  void initState() {
    super.initState();
    _applyPresetDates('Today');
    _fetchAnalytics();
  }

  String get _submitterName {
    final emp = AuthSession.currentEmployee;
    final name = emp?.displayName.trim() ?? '';
    return name.isNotEmpty ? name : 'Admin';
  }

  void _applyPresetDates(String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (period) {
      case 'Yesterday':
        final y = today.subtract(const Duration(days: 1));
        _fromDate = y;
        _toDate = y;
        _selectedYr = y.year;
        _selectedMth = y.month;
        break;
      case 'Last 7 Days':
        _fromDate = today.subtract(const Duration(days: 6));
        _toDate = today;
        _selectedYr = today.year;
        _selectedMth = today.month;
        break;
      case 'This Month':
        _fromDate = DateTime(today.year, today.month, 1);
        _toDate = DateTime(today.year, today.month + 1, 0);
        _selectedYr = today.year;
        _selectedMth = today.month;
        break;
      case 'Last Month':
        final lm = DateTime(today.year, today.month - 1, 1);
        _fromDate = lm;
        _toDate = DateTime(lm.year, lm.month + 1, 0);
        _selectedYr = lm.year;
        _selectedMth = lm.month;
        break;
      case 'Today':
      default:
        _fromDate = today;
        _toDate = today;
        _selectedYr = today.year;
        _selectedMth = today.month;
        break;
    }
  }

  void _onPeriodSelected(String period) {
    if (_selectedPeriod == period) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPeriod = period;
      _applyPresetDates(period);
    });
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics({bool showLoading = true}) async {
    final reqId = ++_requestId;
    final fromStr = OpCashReconciliationUi.formatIsoDate(_fromDate);
    final toStr = OpCashReconciliationUi.formatIsoDate(_toDate);

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      setState(() => _errorMessage = null);
    }

    try {
      final res = await _remoteDataSource.fetchRevenueAnalytics(
        from: fromStr,
        to: toStr,
      );
      if (!mounted || reqId != _requestId) return;

      setState(() {
        _rows = _buildActiveDaysList(res.rows);
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('Error loading cash reconciliation analytics: $e\n$st');
      if (!mounted || reqId != _requestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<OpCashReconciliationRowUi> _buildActiveDaysList(
    List<OpCashReconciliationApiRow> apiRows,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayIso = OpCashReconciliationUi.formatIsoDate(today);
    final byDate = <String, OpCashReconciliationApiRow>{
      for (final r in apiRows)
        if (r.date.isNotEmpty) r.date: r,
    };

    OpCashReconciliationRowUi mapOrEmpty(String dStr) {
      final match = byDate[dStr];
      if (match != null) {
        return OpCashReconciliationRowUi.fromApiRow(match, todayIso: todayIso);
      }
      return OpCashReconciliationRowUi.empty(dStr, todayIso: todayIso);
    }

    if (_selectedPeriod == 'Today') {
      return [mapOrEmpty(todayIso)];
    }

    if (_selectedPeriod == 'Yesterday') {
      final yIso = OpCashReconciliationUi.formatIsoDate(
        today.subtract(const Duration(days: 1)),
      );
      return [mapOrEmpty(yIso)];
    }

    if (_selectedPeriod == 'This Month') {
      final isCurrentMonth =
          _selectedYr == today.year && _selectedMth == today.month;
      final maxDay = isCurrentMonth
          ? today.day
          : DateTime(_selectedYr, _selectedMth + 1, 0).day;
      final ymPrefix =
          '$_selectedYr-${_selectedMth.toString().padLeft(2, '0')}';
      // Ascending: 1st → today at bottom
      return [
        for (var day = 1; day <= maxDay; day++)
          mapOrEmpty('$ymPrefix-${day.toString().padLeft(2, '0')}'),
      ];
    }

    if (_selectedPeriod == 'Last Month') {
      final daysInMonth = DateTime(_selectedYr, _selectedMth + 1, 0).day;
      final ymPrefix =
          '$_selectedYr-${_selectedMth.toString().padLeft(2, '0')}';
      // Ascending: 1st → last day at bottom
      return [
        for (var day = 1; day <= daysInMonth; day++)
          mapOrEmpty('$ymPrefix-${day.toString().padLeft(2, '0')}'),
      ];
    }

    // Last 7 Days — oldest first, Today at the bottom
    return [
      for (var i = 6; i >= 0; i--)
        mapOrEmpty(
          OpCashReconciliationUi.formatIsoDate(
            today.subtract(Duration(days: i)),
          ),
        ),
    ];
  }

  Future<void> _showNumberInputDialog({
    required String title,
    required String subtitle,
    required int initialValue,
    required ValueChanged<int> onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => _NumberInputDialog(
        title: title,
        subtitle: subtitle,
        initialValue: initialValue,
        onConfirm: onConfirm,
      ),
    );
  }

  void _onEditField(int index, String fieldName) {
    final row = _rows[index];
    if (row.isSaved) return;

    final int current;
    if (fieldName == 'Pharm Cash') {
      current = row.pharmCash;
    } else if (fieldName == 'Pharm Online') {
      current = row.pharmOnline;
    } else {
      current = row.footfall;
    }

    _showNumberInputDialog(
      title: 'Update $fieldName',
      subtitle: 'Date: ${row.dateLabel}',
      initialValue: current,
      onConfirm: (val) {
        setState(() {
          if (fieldName == 'Pharm Cash') {
            _rows[index] = row.copyWith(pharmCash: val, isSaved: false);
          } else if (fieldName == 'Pharm Online') {
            _rows[index] = row.copyWith(pharmOnline: val, isSaved: false);
          } else {
            _rows[index] = row.copyWith(footfall: val, isSaved: false);
          }
        });
      },
    );
  }

  void _onOpenCashDenom(int index, bool readOnly) {
    final row = _rows[index];
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: OpCashReconciliationDenominationPopup(
          initialDenominations: row.cashDenominations,
          readOnly: readOnly,
          onSave: (totalAmount, breakdown) {
            setState(() {
              _rows[index] = _rows[index].copyWith(
                pharmCash: totalAmount,
                cashDenominations: breakdown,
                isSaved: false,
              );
            });
          },
        ),
      ),
    );
  }

  void _onReconcileTap(int index) {
    final row = _rows[index];
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: OpCashReconciliationPopup(
          rowLabel: row.dateLabel,
          seed: OpCashReconciliationPopupSeed(
            pharmEmp: row.cashDenominations,
            pharmRcvd: row.rcvdCashDenominations,
            clinicEmp: row.clinicCashDenominations,
            clinicRcvd: row.clinicRcvdCashDenominations,
            labEmp: row.labCashDenominations,
            labRcvd: row.labRcvdCashDenominations,
          ),
          onSave: (result) => _handleCashReconSave(index, result),
        ),
      ),
    );
  }

  Future<bool> _handleCashReconSave(
    int index,
    OpCashReconciliationPopupResult result,
  ) async {
    final row = _rows[index];
    final empPharmTotal =
        OpDenominationEntry.sumAmount(result.pharmEmpBreakdown).round();
    final pharmCash = empPharmTotal > 0 ? empPharmTotal : row.pharmCash;

    final totalRcvd =
        (OpDenominationEntry.sumAmount(result.pharmRcvdBreakdown) +
                OpDenominationEntry.sumAmount(result.clinicRcvdBreakdown) +
                OpDenominationEntry.sumAmount(result.labRcvdBreakdown))
            .round();

    final clinicEmpSum =
        OpDenominationEntry.sumAmount(result.clinicBreakdown).round();
    final labEmpSum =
        OpDenominationEntry.sumAmount(result.labBreakdown).round();
    final clinicCashVal =
        clinicEmpSum > 0 ? clinicEmpSum : row.clinicSystemCash;
    final labCashVal = labEmpSum > 0 ? labEmpSum : row.labSystemCash;
    final systemCash = clinicCashVal + labCashVal + pharmCash;
    final diff = totalRcvd - systemCash;
    final statusStr = OpCashReconciliationUi.statusLabel(
      OpCashReconciliationUi.statusOf(totalRcvd, systemCash),
    );

    try {
      await _remoteDataSource.saveReconciliation(
        rowKey: row.rawDate,
        bankCredit: row.bankCredit ?? 0,
        cashReceived: totalRcvd,
        grandTotal: systemCash,
        cashDiff: diff,
        cashStatus: statusStr,
        pharmEmpBreakdown: result.pharmEmpBreakdown,
        pharmRcvdBreakdown: result.pharmRcvdBreakdown,
        clinicBreakdown: result.clinicBreakdown,
        labBreakdown: result.labBreakdown,
        clinicRcvdBreakdown: result.clinicRcvdBreakdown,
        labRcvdBreakdown: result.labRcvdBreakdown,
        reconciledBy: _submitterName,
        retailCash: pharmCash,
        retailOnline: row.pharmOnline,
        retailFootFall: row.footfall,
      );

      if (!mounted) return true;
      setState(() {
        _rows[index] = _rows[index].copyWith(
          clinicCash: clinicCashVal,
          labCash: labCashVal,
          pharmCash: pharmCash,
          cashDenominations: result.pharmEmpBreakdown,
          rcvdCashDenominations: result.pharmRcvdBreakdown,
          clinicCashDenominations: result.clinicBreakdown,
          labCashDenominations: result.labBreakdown,
          clinicRcvdCashDenominations: result.clinicRcvdBreakdown,
          labRcvdCashDenominations: result.labRcvdBreakdown,
          cashRcvd: totalRcvd,
          savedCashDiff: diff,
          savedCashStatus: statusStr,
          reconciledByName: _submitterName,
          isSaved: true,
        );
      });
      _showSnack(
        'Cash reconciled! Total: ${OpCashReconciliationUi.formatIndianCurrency(totalRcvd)}',
      );
      _fetchAnalytics(showLoading: false);
      return true;
    } catch (e) {
      if (mounted) {
        _showSnack(
          e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        );
      }
      return false;
    }
  }

  Future<void> _onSaveRowTap(int index) async {
    final row = _rows[index];
    if (row.isSaving) return;
    HapticFeedback.lightImpact();

    final cr = row.cashRcvd ?? 0;
    final systemCash = row.totalCash;
    final diff = cr > 0 ? (cr - systemCash) : (row.savedCashDiff ?? 0);
    final statusStr = (cr > 0 || systemCash > 0)
        ? OpCashReconciliationUi.statusLabel(
            OpCashReconciliationUi.statusOf(cr, systemCash),
          )
        : (row.savedCashStatus.isNotEmpty ? row.savedCashStatus : '—');

    setState(() {
      _rows[index] = row.copyWith(isSaving: true);
    });

    try {
      await _remoteDataSource.saveRow(
        rowDate: row.rawDate,
        bankCredit: row.bankCredit ?? 0,
        cashReceived: cr,
        grandTotal: systemCash,
        cashDiff: diff,
        cashStatus: statusStr,
        cashDenominations: row.cashDenominations,
        rcvdCashDenominations: row.rcvdCashDenominations,
        savedBy: _submitterName,
        retailCash: row.pharmCash,
        retailOnline: row.pharmOnline,
        retailFootFall: row.footfall,
      );

      if (!mounted) return;
      setState(() {
        _rows[index] = _rows[index].copyWith(
          isSaving: false,
          isSaved: true,
          savedCashDiff: diff,
          savedCashStatus: statusStr,
          submittedByName: _submitterName,
        );
      });
      _showSnack('Saved data for ${row.dateLabel}');
      _fetchAnalytics(showLoading: false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _rows[index] = _rows[index].copyWith(isSaving: false);
      });
      _showSnack(
        e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  void _onToggleEditRowTap(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _rows[index] = _rows[index].copyWith(isSaved: false);
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: portalText(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor:
            isError ? const Color(0xFFE11D48) : PortalColors.brand,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: Color(0xFFDC2626)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage ?? 'Failed to fetch analytics.',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF991B1B),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _fetchAnalytics,
            child: Text(
              'Retry',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFDC2626),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = OpCashReconciliationTotalsUi.fromRows(_rows);

    return ColoredBox(
      color: PortalColors.background,
      child: Column(
        children: [
          OpCashReconciliationTopBar(onMenuTap: widget.onMenuTap),
          if (_isLoading && _rows.isNotEmpty)
            const LinearProgressIndicator(
              minHeight: 2.5,
              color: PortalColors.brand,
              backgroundColor: Color(0xFFE2E8F0),
            ),
          Expanded(
            child: RefreshIndicator(
              color: PortalColors.brand,
              onRefresh: () => _fetchAnalytics(showLoading: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  OpCashReconciliationPeriodBar(
                    periods: OpCashReconciliationUi.periods,
                    selectedPeriod: _selectedPeriod,
                    onSelected: _onPeriodSelected,
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    _buildErrorBanner(),
                  ],
                  if (_isLoading && _rows.isEmpty) ...[
                    const SizedBox(height: 14),
                    const OpCashClosingShimmer(),
                  ] else ...[
                    const SizedBox(height: 14),
                    OpCashReconciliationHeroCard(totals: totals),
                    const SizedBox(height: 14),
                    OpCashReconciliationBreakdownCard(
                      rows: _rows,
                      totals: totals,
                      onEditField: _onEditField,
                      onOpenCashDenom: _onOpenCashDenom,
                      onReconcileTap: _onReconcileTap,
                      onSaveRowTap: _onSaveRowTap,
                      onToggleEditRowTap: _onToggleEditRowTap,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.subtitle,
    required this.initialValue,
    required this.onConfirm,
  });

  final String title;
  final String subtitle;
  final int initialValue;
  final ValueChanged<int> onConfirm;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue > 0 ? '${widget.initialValue}' : '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.title,
            style: portalText(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: PortalColors.heading,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.subtitle,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: PortalColors.muted,
            ),
          ),
        ],
      ),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          hintText: '0',
          hintStyle: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: PortalColors.brand,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: PortalColors.muted,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: PortalColors.brand,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            final value = int.tryParse(_controller.text.trim()) ?? 0;
            Navigator.of(context).pop();
            widget.onConfirm(value);
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
