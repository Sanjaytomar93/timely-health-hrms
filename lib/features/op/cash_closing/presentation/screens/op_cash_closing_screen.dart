import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/cash_closing/data/datasources/op_cash_closing_remote_datasource.dart';
import 'package:timelay_health/features/op/cash_closing/presentation/widgets/op_cash_closing_confirm_dialog.dart';
import 'package:timelay_health/features/op/cash_closing/presentation/widgets/op_denomination_sheet.dart';
import 'package:timelay_health/features/op/revenue/data/datasources/op_revenue_remote_datasource.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';
import 'package:timelay_health/features/op/revenue/data/repositories/op_revenue_targets_repository.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

class OpCashClosingScreen extends StatefulWidget {
  const OpCashClosingScreen({
    super.key,
    this.onMenuTap,
    this.remoteDataSource,
  });

  final VoidCallback? onMenuTap;
  final OpCashClosingRemoteDataSource? remoteDataSource;

  @override
  State<OpCashClosingScreen> createState() => _OpCashClosingScreenState();
}

class _OpCashClosingScreenState extends State<OpCashClosingScreen> {
  late final OpCashClosingRemoteDataSource _remoteDataSource =
      widget.remoteDataSource ?? OpCashClosingRemoteDataSource();
  final OpRevenueRemoteDataSource _revenueDataSource =
      OpRevenueRemoteDataSource();

  String _selectedDay = 'today';
  bool _isLoading = true;
  String? _errorMessage;

  int _targetAmount = 0;

  int _retailCash = 0;
  Map<int, int> _retailDenominations = {};
  int _retailOnline = 0;
  int _retailDue = 0;
  int _retailFootfall = 0;
  String? _submittedByEmployee;

  // ---- Lock / save flags (parity with React RetailPharmacyAnalytics) ----
  // Pharmacy Cash/Online/Footfall lock after pharmacy save.
  bool _retailSaved = false;
  // Clinic / Lab lock only after THEIR denomination save — not with pharmacy.
  bool _clinicSavedOnServer = false;
  bool _labSavedOnServer = false;
  // Local clinic/lab edit after load/save → Save button again (React `ci.dirty`).
  bool _clDirty = false;
  bool _isSaving = false;

  int _clinicCash = 0;
  Map<int, int> _clinicDenominations = {};

  int _labCash = 0;
  Map<int, int> _labDenominations = {};

  int get _retailTotal => _retailCash + _retailOnline;

  // Clinic editable until saved; then view-only denomination (unless dirty).
  bool get _clinicLocked => _clinicSavedOnServer && !_clDirty;

  // Lab editable until saved; then view-only denomination (unless dirty).
  bool get _labLocked => _labSavedOnServer && !_clDirty;

  bool get _hasPharmacyEntry =>
      _retailCash > 0 || _retailOnline > 0 || _retailFootfall > 0;

  // "Saved" button when pharmacy saved, or clinic/lab saved with no unsaved pharmacy.
  bool get _rowSaved {
    final pharmacyUnsaved = !_retailSaved && _hasPharmacyEntry;
    final clSaved = _clinicSavedOnServer || _labSavedOnServer;
    return (_retailSaved || (clSaved && !pharmacyUnsaved)) && !_clDirty;
  }

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  String _formatApiDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _ensureTargetsLoaded() async {
    if (OpRevenueTargetsRepository.instance.rawTargets.isNotEmpty) return;
    try {
      final res = await _revenueDataSource.fetchRevenueTargets();
      if (res.success && res.targets.isNotEmpty) {
        OpRevenueTargetsRepository.instance.updateFromApi(res.targets);
      }
    } catch (e) {
      debugPrint('Error loading revenue targets for cash closing: $e');
    }
  }

  void _refreshTargetAmount() {
    final date = _activeDate;
    final tg = OpRevenueTargetsRepository.instance.getTargetsForRange(
      date,
      date,
    );
    _targetAmount = tg.tpTarget.round();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _ensureTargetsLoaded();
      final date = _formatApiDate(_activeDate);
      final res = await _remoteDataSource.fetchRevenueAnalytics(
        from: date,
        to: date,
      );
      if (!mounted) return;
      setState(() {
        _applyResponse(res);
        _refreshTargetAmount();
        _isLoading = false;
      });
    } catch (e, st) {
      debugPrint('Error loading cash closing analytics: $e\n$st');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _applyResponse(OpRevenueAnalyticsApiResponse res) {
    final retail = res.totalPharmacy;
    final row = res.rows.isNotEmpty ? res.rows.first : null;
    final savedBy = row?.savedBy?.trim();

    _clinicCash = row?.clinicCashReceived?.round() ?? 0;
    _labCash = row?.labCashReceived?.round() ?? 0;
    _clinicDenominations = Map<int, int>.from(
      row?.clinicCashDenominations ?? const {},
    );
    _labDenominations = Map<int, int>.from(
      row?.labCashDenominations ?? const {},
    );
    _retailDenominations = Map<int, int>.from(
      row?.retailCashDenominations ?? const {},
    );

    _retailCash = retail.cash.round();
    _retailOnline = (retail.online + retail.card).round();
    _retailDue = retail.due.round();
    _retailFootfall = retail.footFall.round();

    // Pharmacy lock is independent of clinic/lab (same as React `isSaved`).
    _retailSaved = !res.isRetailZero;
    _clinicSavedOnServer = _clinicDenominations.isNotEmpty;
    _labSavedOnServer = _labDenominations.isNotEmpty;
    _clDirty = false;

    final hasSavedAmounts =
        _retailSaved || _clinicSavedOnServer || _labSavedOnServer;
    _submittedByEmployee =
        (hasSavedAmounts && savedBy != null && savedBy.isNotEmpty)
            ? savedBy
            : null;
  }

  String _formatCurrency(num value) {
    final absVal = value.abs().round();
    final str = absVal.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
    return '${rest.replaceAll(reg, ',')},$lastThree';
  }

  String _formatCompact(num value) {
    final rounded = value.round();
    if (rounded >= 100000) {
      final inLakhs = rounded / 100000.0;
      final s = inLakhs.toStringAsFixed(inLakhs >= 10 ? 0 : 1);
      final clean = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      return '₹${clean}L';
    }
    if (rounded >= 1000) {
      final k = rounded / 1000.0;
      final s = k.toStringAsFixed(1);
      final clean = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      return '₹${clean}K';
    }
    return '₹$rounded';
  }

  DateTime get _activeDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_selectedDay == 'yesterday') {
      return today.subtract(const Duration(days: 1));
    }
    return today;
  }

  String get _formattedDate {
    final d = _activeDate;
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  void _selectDay(String day) {
    if (_selectedDay == day) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDay = day;
      _retailCash = 0;
      _retailDenominations = {};
      _retailOnline = 0;
      _retailDue = 0;
      _retailFootfall = 0;
      _clinicCash = 0;
      _clinicDenominations = {};
      _labCash = 0;
      _labDenominations = {};
      _submittedByEmployee = null;
      _retailSaved = false;
      _clinicSavedOnServer = false;
      _labSavedOnServer = false;
      _clDirty = false;
    });
    _loadAnalytics();
  }

  void _openDenominationSheet({
    required String title,
    required Map<int, int> currentCounts,
    required void Function(int total, Map<int, int> counts) onSaved,
    bool readOnly = false,
  }) {
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: OpDenominationSheet(
          departmentTitle: title,
          dateText: _formattedDate,
          initialCounts: currentCounts,
          readOnly: readOnly,
          onSave: (counts) {
            if (readOnly) return;
            int total = 0;
            for (final entry in counts.entries) {
              total += entry.key * entry.value;
            }
            onSaved(total, counts);
          },
        ),
      ),
    );
  }

  void _showDirectNumberDialog({
    required String title,
    required int initialValue,
    required ValueChanged<int> onValueSubmitted,
  }) {
    final controller = TextEditingController(
      text: initialValue > 0 ? initialValue.toString() : '',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Enter $title',
          style: portalText(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        content: TextField(
          controller: controller,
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
            onPressed: () => Navigator.of(ctx).pop(),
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
              final val = int.tryParse(controller.text.trim()) ?? 0;
              onValueSubmitted(val);
              Navigator.of(ctx).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _onSavePressed() {
    if (_rowSaved || _isSaving) return;
    // Pharmacy entry → confirm ("cannot edit later"); else clinic/lab-only save.
    final pharmacyHasEntry = !_retailSaved && _hasPharmacyEntry;
    if (pharmacyHasEntry) {
      _openSaveConfirmationDialog();
    } else {
      _onSaveRetail(markRetailSaved: false);
    }
  }

  void _openSaveConfirmationDialog() {
    if (_retailSaved) return;
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: OpCashClosingConfirmDialog(
          dateText: _formattedDate,
          retailCash: _retailCash,
          retailOnline: _retailOnline,
          retailFootfall: _retailFootfall,
          clinicCash: _clinicCash,
          labCash: _labCash,
          clinicDenominations: _clinicDenominations,
          labDenominations: _labDenominations,
          retailDenominations: _retailDenominations,
          onConfirm: () => _onSaveRetail(markRetailSaved: true),
        ),
      ),
    );
  }

  List<Map<String, num>> _denomsToPayload(Map<int, int> dens) {
    final keys = dens.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final note in keys)
        if ((dens[note] ?? 0) > 0)
          {
            'denomination': note,
            'qty': dens[note]!,
            'amount': note * dens[note]!,
          },
    ];
  }

  Future<void> _onSaveRetail({required bool markRetailSaved}) async {
    if (_isSaving) return;
    if (markRetailSaved && _retailSaved) return;
    if (!markRetailSaved && !_clDirty && _clinicSavedOnServer && _labSavedOnServer) {
      return;
    }
    HapticFeedback.mediumImpact();

    final empName = AuthSession.currentEmployee?.name.trim();
    final savedBy =
        (empName != null && empName.isNotEmpty) ? empName : 'Admin';
    final date = _formatApiDate(_activeDate);
    final retailTotal = _retailTotal;

    setState(() => _isSaving = true);

    try {
      await _remoteDataSource.saveBankCredit(
        fromDate: date,
        toDate: date,
        rowKey: date,
        grandTotal: retailTotal,
        clinicCashReceived: _clinicCash,
        labCashReceived: _labCash,
        savedBy: savedBy,
        retailCash: _retailCash,
        retailOnline: _retailOnline,
        retailFootFall: _retailFootfall,
        retailTotal: retailTotal,
        cashDenominations: _denomsToPayload(_retailDenominations),
        clinicCashDenominations: _denomsToPayload(_clinicDenominations),
        labCashDenominations: _denomsToPayload(_labDenominations),
      );
      if (!mounted) return;
      setState(() {
        _submittedByEmployee = savedBy;
        if (markRetailSaved) _retailSaved = true;
        _clinicSavedOnServer = _clinicDenominations.isNotEmpty;
        _labSavedOnServer = _labDenominations.isNotEmpty;
        _clDirty = false;
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            markRetailSaved
                ? 'Cash closing details saved successfully!'
                : 'Clinic / Lab cash saved!',
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: PortalColors.brand,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error saving cash closing: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to save cash closing. Please try again.',
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _retailTotal;

    return ColoredBox(
      color: PortalColors.background,
      child: Column(
        children: [
          _buildStickyHeader(),
          Expanded(
            child: RefreshIndicator(
              color: PortalColors.brand,
              onRefresh: _loadAnalytics,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  _buildDaySelector(),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    _buildErrorBanner(),
                  ],
                  if (_isLoading) ...[
                    const SizedBox(height: 14),
                    const OpCashClosingShimmer(),
                  ] else ...[
                    const SizedBox(height: 14),
                    _buildRetailPharmacySummaryCard(total: total),
                    const SizedBox(height: 14),
                    _buildCashClosingHeader(),
                    const SizedBox(height: 14),
                    _buildUnifiedClosingCard(),
                  ],
                ],
              ),
            ),
          ),
        ],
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
              'Failed to load revenue data. Retry.',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF991B1B),
              ),
            ),
          ),
          GestureDetector(
            onTap: _loadAnalytics,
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

  Widget _buildStickyHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF26204A),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onMenuTap,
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
                  'Cash Closing',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  'Daily accounts & reconciliation',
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

  Widget _buildDaySelector() {
    return Container(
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
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _buildDayTab(
              label: 'Today',
              selected: _selectedDay == 'today',
              onTap: () => _selectDay('today'),
            ),
          ),
          Expanded(
            child: _buildDayTab(
              label: 'Yesterday',
              selected: _selectedDay == 'yesterday',
              onTap: () => _selectDay('yesterday'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF26204A) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: portalText(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : PortalColors.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildRetailPharmacySummaryCard({required int total}) {
    final hasTarget = _targetAmount > 0;
    final targetMet = hasTarget && total >= _targetAmount;
    final isSurplus = hasTarget && total > _targetAmount;
    final totalColor =
        targetMet ? const Color(0xFF059669) : const Color(0xFFDC2626);
    final shortfallColor =
        isSurplus ? const Color(0xFF059669) : const Color(0xFFDC2626);
    final diff = total - _targetAmount;
    final pct = hasTarget ? ((total / _targetAmount) * 100).round() : 0;
    final shortfallPct = hasTarget ? (pct - 100) : 0;
    final progress = hasTarget
        ? (total / _targetAmount).clamp(0.0, 1.0)
        : 0.0;
    final targetLabel =
        _selectedDay == 'yesterday' ? "YESTERDAY'S TARGET" : "TODAY'S TARGET";
    final shortfallBadge = !hasTarget
        ? 'No target'
        : isSurplus
            ? '+$shortfallPct%'
            : targetMet
                ? '0%'
                : '$shortfallPct%';
    final shortfallText = !hasTarget
        ? 'No target set'
        : isSurplus
            ? '+₹${_formatCurrency(diff)} surplus ($shortfallPct%)'
            : targetMet
                ? 'Target Met'
                : '-₹${_formatCurrency(diff.abs())} short ($shortfallPct%)';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF9C3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.science_outlined,
                  size: 18,
                  color: Color(0xFFD97706),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'RETAIL PHARMACY',
                style: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: PortalColors.heading,
                ),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              Text(
                'TOTAL:',
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.muted,
                ),
              ),
              const Spacer(),
              Icon(
                targetMet
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 15,
                color: totalColor,
              ),
              const SizedBox(width: 3),
              Text(
                '${_formatCompact(total)} / ${_formatCompact(_targetAmount)}',
                style: portalText(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: totalColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'FOOTFALL:',
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.muted,
                ),
              ),
              const Spacer(),
              Text(
                '$_retailFootfall',
                style: portalText(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.heading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildSummaryPaymentRow(
            iconBg: const Color(0xFFE7F7F0),
            icon: Icons.payments_outlined,
            iconColor: const Color(0xFF059669),
            label: 'Cash',
            amountText: '₹${_formatCurrency(_retailCash)}',
            amountColor: const Color(0xFF059669),
          ),
          const SizedBox(height: 8),
          _buildSummaryPaymentRow(
            iconBg: const Color(0xFFE0F2FE),
            icon: Icons.language_rounded,
            iconColor: const Color(0xFF0284C7),
            label: 'Online',
            amountText: '₹${_formatCurrency(_retailOnline)}',
            amountColor: const Color(0xFF0284C7),
          ),
          const SizedBox(height: 8),
          _buildSummaryPaymentRow(
            iconBg: const Color(0xFFFEE2E2),
            icon: Icons.highlight_off_rounded,
            iconColor: const Color(0xFFDC2626),
            label: 'Due',
            amountText: '₹${_formatCurrency(_retailDue)}',
            amountColor: const Color(0xFFDC2626),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                targetLabel,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: PortalColors.muted,
                ),
              ),
              const Spacer(),
              Text(
                'SHORTFALL',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: shortfallColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '₹${_formatCurrency(total)} / ₹${_formatCurrency(_targetAmount)}',
                style: portalText(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.heading,
                ),
              ),
              const Spacer(),
              Text(
                shortfallBadge,
                style: portalText(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: shortfallColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 5,
              color: const Color(0xFFF1F5F9),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  color: isSurplus || targetMet
                      ? const Color(0xFF10B981)
                      : const Color(0xFFDC2626),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            shortfallText,
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: shortfallColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryPaymentRow({
    required Color iconBg,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String amountText,
    required Color amountColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: portalText(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: PortalColors.secondaryText,
            ),
          ),
          const Spacer(),
          Text(
            amountText,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashClosingHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF26204A),
        borderRadius: BorderRadius.circular(16),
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
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Cash Closing',
                style: portalText(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Denomination par click karke notes ki quantity bharein',
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: const Color(0xFFCBD5E1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedClosingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'DATE',
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _formattedDate,
            style: portalText(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: PortalColors.heading,
            ),
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              Expanded(
                child: _buildDepartmentCashTile(
                  title: 'CLINIC',
                  titleColor: const Color(0xFF2563EB),
                  bgColor: _clinicLocked
                      ? const Color(0xFFF1F5F9)
                      : const Color(0xFFF5F8FF),
                  borderColor: _clinicLocked
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFDBEAFE),
                  value: _clinicCash,
                  locked: _clinicLocked,
                  onTap: () {
                    _openDenominationSheet(
                      title: 'Clinic',
                      currentCounts: _clinicDenominations,
                      readOnly: _clinicLocked,
                      onSaved: (tot, counts) {
                        if (_clinicLocked) return;
                        setState(() {
                          _clinicCash = tot;
                          _clinicDenominations = counts;
                          _clDirty = true;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDepartmentCashTile(
                  title: 'LAB',
                  titleColor: const Color(0xFF9333EA),
                  bgColor: _labLocked
                      ? const Color(0xFFF1F5F9)
                      : const Color(0xFFFAF5FF),
                  borderColor: _labLocked
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFF3E8FF),
                  value: _labCash,
                  locked: _labLocked,
                  onTap: () {
                    _openDenominationSheet(
                      title: 'Lab',
                      currentCounts: _labDenominations,
                      readOnly: _labLocked,
                      onSaved: (tot, counts) {
                        if (_labLocked) return;
                        setState(() {
                          _labCash = tot;
                          _labDenominations = counts;
                          _clDirty = true;
                        });
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              Text(
                'RETAIL PHARMACY',
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: const Color(0xFFB45309),
                ),
              ),
              const Spacer(),
              Text(
                _retailSaved ? 'View only' : 'Breakdown',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildBreakdownPill(
                  label: 'Cash',
                  value: '$_retailCash',
                  locked: _retailSaved,
                  onTap: () {
                    _openDenominationSheet(
                      title: 'Retail Pharmacy',
                      currentCounts: _retailDenominations,
                      readOnly: _retailSaved,
                      onSaved: (tot, counts) {
                        if (_retailSaved) return;
                        setState(() {
                          _retailCash = tot;
                          _retailDenominations = counts;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildBreakdownPill(
                  label: 'Online',
                  value: '$_retailOnline',
                  locked: _retailSaved,
                  onTap: _retailSaved
                      ? null
                      : () {
                          _showDirectNumberDialog(
                            title: 'Online',
                            initialValue: _retailOnline,
                            onValueSubmitted: (val) =>
                                setState(() => _retailOnline = val),
                          );
                        },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildBreakdownPill(
                  label: 'Total',
                  value: _formatCurrency(_retailTotal),
                  backgroundColor: const Color(0xFFFFFBEB),
                  borderColor: const Color(0xFFFDE68A),
                  labelColor: const Color(0xFFB45309),
                  valueColor: const Color(0xFF92400E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildBreakdownPill(
                  label: 'Footfall',
                  value: '$_retailFootfall',
                  locked: _retailSaved,
                  onTap: _retailSaved
                      ? null
                      : () {
                          _showDirectNumberDialog(
                            title: 'Footfall',
                            initialValue: _retailFootfall,
                            onValueSubmitted: (val) =>
                                setState(() => _retailFootfall = val),
                          );
                        },
                ),
              ),
            ],
          ),
          const Divider(height: 24, thickness: 1, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              Text(
                'EMPLOYEE SUBMITTED BY',
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  _submittedByEmployee ?? '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildBottomActionButton(),
        ],
      ),
    );
  }

  Widget _buildDepartmentCashTile({
    required String title,
    required Color titleColor,
    required Color bgColor,
    required Color borderColor,
    required int value,
    required VoidCallback onTap,
    bool locked = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: titleColor,
                  ),
                ),
                if (locked) ...[
                  const Spacer(),
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Cash',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: PortalColors.muted,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatCurrency(value),
                  style: portalText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: locked
                        ? const Color(0xFF92400E)
                        : PortalColors.heading,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownPill({
    required String label,
    required String value,
    VoidCallback? onTap,
    bool locked = false,
    Color backgroundColor = const Color(0xFFF8FAFC),
    Color borderColor = const Color(0xFFE2E8F0),
    Color labelColor = const Color(0xFF64748B),
    Color valueColor = const Color(0xFF0F172A),
  }) {
    final effectiveBg =
        locked ? const Color(0xFFF1F5F9) : backgroundColor;
    final effectiveBorder =
        locked ? const Color(0xFFE2E8F0) : borderColor;
    final effectiveValueColor =
        locked ? const Color(0xFF64748B) : valueColor;

    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: effectiveBorder),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          if (locked) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: Color(0xFF94A3B8),
            ),
          ],
          const Spacer(),
          Text(
            value,
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: effectiveValueColor,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }

  Widget _buildBottomActionButton() {
    if (_rowSaved) {
      return Container(
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF00966B),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              'Saved',
              style: portalText(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _onSavePressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: PortalColors.brand,
          foregroundColor: Colors.white,
          disabledBackgroundColor: PortalColors.brand.withValues(alpha: 0.7),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                'Save',
                style: portalText(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
