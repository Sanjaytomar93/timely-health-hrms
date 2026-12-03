import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/revenue/data/repositories/op_revenue_targets_repository.dart';
import 'package:timelay_health/features/op/revenue/presentation/models/op_target_matrix_ui.dart';

class OpTargetMatrixWidget extends StatefulWidget {
  const OpTargetMatrixWidget({
    super.key,
    required this.onCancel,
    required this.onSave,
    this.initialRows,
  });

  final VoidCallback onCancel;
  final ValueChanged<List<OpTargetMatrixRowUi>> onSave;
  final List<OpTargetMatrixRowUi>? initialRows;

  @override
  State<OpTargetMatrixWidget> createState() => _OpTargetMatrixWidgetState();
}

class _OpTargetMatrixWidgetState extends State<OpTargetMatrixWidget> {
  late List<OpTargetMatrixRowUi> _rows;
  int _selectedFyStartYear = 2026;

  static const List<int> _availableFyStartYears = [
    2020,
    2021,
    2022,
    2023,
    2024,
    2025,
    2026,
    2027,
    2028,
    2029,
  ];

  String get _selectedFyLabel =>
      'FY $_selectedFyStartYear-${(_selectedFyStartYear + 1).toString().substring(2)}';

  @override
  void initState() {
    super.initState();
    _rows = widget.initialRows ??
        (OpRevenueTargetsRepository.instance.rows.isNotEmpty
            ? OpRevenueTargetsRepository.instance.rows
            : _initialRows);
  }

  List<OpTargetMatrixRowUi> _buildRowsForFY(int startYear) {
    final apiTargets = OpRevenueTargetsRepository.instance.rawTargets;
    final months = [
      (4, startYear),
      (5, startYear),
      (6, startYear),
      (7, startYear),
      (8, startYear),
      (9, startYear),
      (10, startYear),
      (11, startYear),
      (12, startYear),
      (1, startYear + 1),
      (2, startYear + 1),
      (3, startYear + 1),
    ];

    const monthAbbr = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];

    final now = DateTime.now();
    final result = <OpTargetMatrixRowUi>[];

    for (final (m, y) in months) {
      final monthName = '${monthAbbr[m - 1]} $y';
      final isCurrent = now.month == m && now.year == y;

      double clinicAmt = 0;
      int clinicFf = 0;
      double labAmt = 0;
      int labFf = 0;
      double cpAmt = 0;
      int cpFf = 0;
      double wpAmt = 0;
      int wpFf = 0;

      if (apiTargets.isNotEmpty) {
        final matches = apiTargets.where((t) => t.month == m && t.year == y);
        for (final t in matches) {
          switch (t.category) {
            case 'clinic':
              clinicAmt = t.amount / 100000.0;
              clinicFf = t.footFall;
              break;
            case 'lab':
              labAmt = t.amount / 100000.0;
              labFf = t.footFall;
              break;
            case 'clinicPharmacy':
              cpAmt = t.amount / 100000.0;
              cpFf = t.footFall;
              break;
            case 'wPharmacy':
              wpAmt = t.amount / 100000.0;
              wpFf = t.footFall;
              break;
            case 'retailPharmacy':
              if (wpAmt == 0 && t.amount / 100000.0 > cpAmt) {
                wpAmt = (t.amount / 100000.0) - cpAmt;
                wpFf = (t.footFall - cpFf).clamp(0, 999999);
              }
              break;
          }
        }
      } else if (startYear == 2026) {
        final existing = _initialRows.firstWhere(
          (r) => r.month == monthName,
          orElse: () => OpTargetMatrixRowUi(month: monthName),
        );
        clinicAmt = existing.clinicAmountLakhs;
        clinicFf = existing.clinicFootfall;
        labAmt = existing.labAmountLakhs;
        labFf = existing.labFootfall;
        cpAmt = existing.clinicPharmAmountLakhs;
        cpFf = existing.clinicPharmFootfall;
        wpAmt = existing.ivPharmAmountLakhs;
        wpFf = existing.ivPharmFootfall;
      }

      result.add(
        OpTargetMatrixRowUi(
          month: monthName,
          clinicAmountLakhs: clinicAmt,
          clinicFootfall: clinicFf,
          labAmountLakhs: labAmt,
          labFootfall: labFf,
          clinicPharmAmountLakhs: cpAmt,
          clinicPharmFootfall: cpFf,
          ivPharmAmountLakhs: wpAmt,
          ivPharmFootfall: wpFf,
          isHighlighted:
              isCurrent || (clinicAmt > 0 || labAmt > 0 || cpAmt > 0),
        ),
      );
    }

    return result;
  }

  void _openFinancialYearPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Premium Header with gradient & cross button
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6366F1)
                                    .withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Financial Year',
                                style: portalText(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'View & configure 12-month targets',
                                style: portalText(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Prominent Cross Button
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(ctx).pop(),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Scrollable List of FY options with clean modern cards
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _availableFyStartYears.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final startYear = _availableFyStartYears[index];
                    final isSelected = startYear == _selectedFyStartYear;
                    final fyLabel =
                        'FY $startYear-${(startYear + 1).toString().substring(2)}';
                    final dateRangeStr =
                        '01 Apr $startYear  →  31 Mar ${startYear + 1}';

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          if (startYear != _selectedFyStartYear) {
                            setState(() {
                              _selectedFyStartYear = startYear;
                              _rows = _buildRowsForFY(startYear);
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEEF2FF)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.6 : 1.0,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF6366F1)
                                          .withValues(alpha: 0.12),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF6366F1)
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${startYear.toString().substring(2)}-${(startYear + 1).toString().substring(2)}',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fyLabel,
                                      style: portalText(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w700,
                                        color: isSelected
                                            ? const Color(0xFF312E81)
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dateRangeStr,
                                      style: portalText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected
                                            ? const Color(0xFF4F46E5)
                                            : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Active',
                                        style: portalText(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: Color(0xFFCBD5E1),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
            ],
          ),
        );
      },
    );
  }

  // Exact data from Image 1 & Image 2
  static final List<OpTargetMatrixRowUi> _initialRows = [
    const OpTargetMatrixRowUi(
      month: 'Apr 2026',
      clinicAmountLakhs: 0,
      clinicFootfall: 20,
      labAmountLakhs: 0,
      labFootfall: 15,
      clinicPharmAmountLakhs: 0,
      clinicPharmFootfall: 20,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
    ),
    const OpTargetMatrixRowUi(
      month: 'May 2026',
      clinicAmountLakhs: 2,
      clinicFootfall: 3,
      labAmountLakhs: 0,
      labFootfall: 0,
      clinicPharmAmountLakhs: 0,
      clinicPharmFootfall: 0,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
    ),
    const OpTargetMatrixRowUi(month: 'Jun 2026'),
    const OpTargetMatrixRowUi(month: 'Jul 2026'),
    const OpTargetMatrixRowUi(month: 'Aug 2026'),
    const OpTargetMatrixRowUi(month: 'Sep 2026'),
    const OpTargetMatrixRowUi(
      month: 'Oct 2026',
      clinicAmountLakhs: 1,
      clinicFootfall: 200,
      labAmountLakhs: 3,
      labFootfall: 200,
      clinicPharmAmountLakhs: 1,
      clinicPharmFootfall: 200,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
      isHighlighted: true,
    ),
    const OpTargetMatrixRowUi(
      month: 'Nov 2026',
      clinicAmountLakhs: 2,
      clinicFootfall: 700,
      labAmountLakhs: 4,
      labFootfall: 1000,
      clinicPharmAmountLakhs: 1,
      clinicPharmFootfall: 200,
      ivPharmAmountLakhs: 1,
      ivPharmFootfall: 100,
      isHighlighted: true,
    ),
    const OpTargetMatrixRowUi(month: 'Dec 2026'),
    const OpTargetMatrixRowUi(month: 'Jan 2027'),
    const OpTargetMatrixRowUi(month: 'Feb 2027'),
    const OpTargetMatrixRowUi(month: 'Mar 2027'),
  ];

  // Helper getters for grand totals matching exact values from images
  // Clinic total: 5,00,000 / 923
  // Lab total: 7,00,000 / 1215
  // Clinic Pharm: 2,00,000 / 420
  // IV Pharm: 1,00,000 / 100
  // Total Pharm: 3,00,000 / 520
  // Total: 15,00,000 / 2,658
  double get _totalClinicAmount =>
      _rows.fold(0, (sum, r) => sum + r.clinicAmountLakhs);
  int get _totalClinicFootfall =>
      _rows.fold(0, (sum, r) => sum + r.clinicFootfall);

  double get _totalLabAmount =>
      _rows.fold(0, (sum, r) => sum + r.labAmountLakhs);
  int get _totalLabFootfall => _rows.fold(0, (sum, r) => sum + r.labFootfall);

  double get _totalClinicPharmAmount =>
      _rows.fold(0, (sum, r) => sum + r.clinicPharmAmountLakhs);
  int get _totalClinicPharmFootfall =>
      _rows.fold(0, (sum, r) => sum + r.clinicPharmFootfall);

  double get _totalIvPharmAmount =>
      _rows.fold(0, (sum, r) => sum + r.ivPharmAmountLakhs);
  int get _totalIvPharmFootfall =>
      _rows.fold(0, (sum, r) => sum + r.ivPharmFootfall);

  double get _totalPharmAmount =>
      _totalClinicPharmAmount + _totalIvPharmAmount;
  int get _totalPharmFootfall =>
      _totalClinicPharmFootfall + _totalIvPharmFootfall;

  double get _grandTotalAmount =>
      _totalClinicAmount + _totalLabAmount + _totalPharmAmount;
  int get _grandTotalFootfall =>
      _totalClinicFootfall + _totalLabFootfall + _totalPharmFootfall;

  String _formatAmount(double lakhs) {
    if (lakhs == 0) return '0';
    if (lakhs == lakhs.roundToDouble()) {
      return lakhs.toInt().toString();
    }
    return lakhs.toStringAsFixed(1);
  }

  String _formatGrandAmount(double lakhs) {
    final ruppes = (lakhs * 100000).toInt();
    if (ruppes == 0) return '0';
    // Format as 5,00,000
    return _formatIndianCurrency(ruppes);
  }

  String _formatIndianCurrency(int num) {
    final str = num.toString();
    if (str.length <= 3) return str;
    final last3 = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) {
        buffer.write(',');
      }
      buffer.write(rest[i]);
    }
    buffer.write(',');
    buffer.write(last3);
    return buffer.toString();
  }

  void _editCell({
    required int index,
    required String department,
    required double currentAmount,
    required int currentFootfall,
  }) {
    final amountController = TextEditingController(
      text: currentAmount > 0 ? currentAmount.toString() : '',
    );
    final footfallController = TextEditingController(
      text: currentFootfall > 0 ? currentFootfall.toString() : '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Edit Target - ${_rows[index].month} ($department)',
              style: portalText(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Target Amount (₹ Lakhs)',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                prefixText: '₹ ',
                suffixText: 'Lakhs',
                hintText: '0',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Target Footfall',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: footfallController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: '0',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PortalColors.brand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  final newAmt =
                      double.tryParse(amountController.text.trim()) ?? 0;
                  final newFf =
                      int.tryParse(footfallController.text.trim()) ?? 0;
                  final row = _rows[index];
                  OpTargetMatrixRowUi updated;

                  switch (department) {
                    case 'CLINIC':
                      updated = row.copyWith(
                        clinicAmountLakhs: newAmt,
                        clinicFootfall: newFf,
                      );
                      break;
                    case 'LAB':
                      updated = row.copyWith(
                        labAmountLakhs: newAmt,
                        labFootfall: newFf,
                      );
                      break;
                    case 'CLINIC PHARM':
                      updated = row.copyWith(
                        clinicPharmAmountLakhs: newAmt,
                        clinicPharmFootfall: newFf,
                      );
                      break;
                    case 'IV PHARM':
                      updated = row.copyWith(
                        ivPharmAmountLakhs: newAmt,
                        ivPharmFootfall: newFf,
                      );
                      break;
                    default:
                      updated = row;
                  }

                  setState(() {
                    _rows[index] = updated;
                  });
                  Navigator.of(ctx).pop();
                },
                child: Text(
                  'Update Target',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const double _monthColWidth = 84.0;
  static const double _deptColWidth = 96.0;
  static const double _pharmColWidth = 110.0;
  static const double _totalColWidth = 116.0;
  static const double _headerHeight = 36.0;
  static const double _rowHeight = 38.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Top Card / Header (Matching Image 1)
        _buildHeaderCard(),
        const SizedBox(height: 12),

        // 2. Financial Year & Auto Formula Bar (Matching Image 2)
        _buildSubHeaderInfoBar(),
        const SizedBox(height: 12),

        // 3. 12-Month Target Matrix Table Card (Image 1 + Image 2)
        _buildTargetMatrixCard(),
        const SizedBox(height: 16),

        // 4. Bottom Action Bar (Cancel & Save FY 2026-27 Targets)
        _buildBottomActionBar(),
      ],
    );
  }

  // ---------------------------------------------------------
  // 1. Top Header Card (Set Your Target - FY 2026-27)
  // ---------------------------------------------------------
  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B4B),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.track_changes_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set Your Target - $_selectedFyLabel',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Annual 12-Month Target Matrix (Apr $_selectedFyStartYear - Mar ${_selectedFyStartYear + 1})',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: widget.onCancel,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // 2. Financial Year & Auto Formula Bar (Image 2 exact)
  // ---------------------------------------------------------
  Widget _buildSubHeaderInfoBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'FINANCIAL YEAR:',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF64748B),
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _openFinancialYearPicker,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF8FAFC), Color(0xFFEDE9FE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        size: 14,
                        color: Color(0xFF6D28D9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _selectedFyLabel,
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF5B21B6),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF6D28D9),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '(Apr $_selectedFyStartYear → Mar ${_selectedFyStartYear + 1})',
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calculate_outlined,
                size: 14,
                color: Color(0xFF047857),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '= Total Pharmacy = IV Pharmacy + Clinic Pharmacy (auto)',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF065F46),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // 3. 12-Month Target Matrix Table Card
  // ---------------------------------------------------------
  Widget _buildTargetMatrixCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card Title & Subtitle with Scrollable badge
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '12-MONTH TARGET MATRIX',
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Scroll horizontally to view all departments (Apr $_selectedFyStartYear – Mar ${_selectedFyStartYear + 1})',
                          style: portalText(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Text(
                      'Scrollable →',
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Pinned Left MONTH Column + Horizontally Scrollable Dept Columns
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. PINNED MONTH COLUMN
                Container(
                  width: _monthColWidth,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: const Border(
                      right: BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMonthHeaderCell(),
                      for (int i = 0; i < _rows.length; i++)
                        _buildMonthDataCell(_rows[i]),
                      _buildMonthGrandTotalCell(),
                    ],
                  ),
                ),

                // 2. SCROLLABLE DEPARTMENT COLUMNS
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildScrollableHeaderRow(),
                        for (int i = 0; i < _rows.length; i++)
                          _buildScrollableDataRow(i, _rows[i]),
                        _buildScrollableGrandTotalRow(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Month Header Cell
  Widget _buildMonthHeaderCell() {
    return Container(
      width: _monthColWidth,
      height: _headerHeight,
      color: const Color(0xFF0F172A),
      alignment: Alignment.center,
      child: Text(
        'MONTH',
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  // Month Data Cell
  Widget _buildMonthDataCell(OpTargetMatrixRowUi row) {
    return Container(
      width: _monthColWidth,
      height: _rowHeight,
      decoration: BoxDecoration(
        color:
            row.isHighlighted ? const Color(0xFFFEF9C3) : Colors.transparent,
        border: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        row.month,
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF0F172A),
        ),
      ),
    );
  }

  // Month Grand Total Cell
  Widget _buildMonthGrandTotalCell() {
    return Container(
      width: _monthColWidth,
      height: 44,
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Text(
        'GRAND\nTOTAL',
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF0F172A),
          height: 1.1,
        ),
      ),
    );
  }

  // Scrollable Header Row
  Widget _buildScrollableHeaderRow() {
    return SizedBox(
      height: _headerHeight,
      child: Row(
        children: [
          _headerCell('CLINIC (LAKH / FF)', _deptColWidth, const Color(0xFF1D4ED8)),
          _headerCell('LAB (LAKH / FF)', _deptColWidth, const Color(0xFF7E22CE)),
          _headerCell(
            'CLINIC PHARM (LAKH / FF)',
            _pharmColWidth,
            const Color(0xFF047857),
          ),
          _headerCell('IV PHARM (LAKH / FF)', _pharmColWidth, const Color(0xFF0F766E)),
          _headerCell(
            'TOTAL PHARM (LAKH / FF)',
            _pharmColWidth,
            const Color(0xFFB45309),
          ),
          _headerCell('TOTAL (LAKH / FF)', _totalColWidth, const Color(0xFF3730A3)),
        ],
      ),
    );
  }

  Widget _headerCell(String title, double width, Color bg) {
    return Container(
      width: width,
      height: _headerHeight,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(
          right: BorderSide(color: Colors.white24, width: 0.5),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  // Scrollable Data Row
  Widget _buildScrollableDataRow(int index, OpTargetMatrixRowUi row) {
    final bg = row.isHighlighted ? const Color(0xFFFEF9C3) : Colors.white;

    return Container(
      height: _rowHeight,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          // Clinic (Clickable for May 2026 matching Image 1 exact blue text)
          _dataCell(
            text:
                '${_formatAmount(row.clinicAmountLakhs)} / ${row.clinicFootfall}',
            width: _deptColWidth,
            isInteractive: row.clinicAmountLakhs > 0,
            textColor: row.clinicAmountLakhs > 0
                ? const Color(0xFF1D4ED8)
                : const Color(0xFF0F172A),
            onTap: () => _editCell(
              index: index,
              department: 'CLINIC',
              currentAmount: row.clinicAmountLakhs,
              currentFootfall: row.clinicFootfall,
            ),
          ),

          // Lab
          _dataCell(
            text: '${_formatAmount(row.labAmountLakhs)} / ${row.labFootfall}',
            width: _deptColWidth,
            textColor: row.labAmountLakhs > 0
                ? const Color(0xFF7E22CE)
                : const Color(0xFF0F172A),
            onTap: () => _editCell(
              index: index,
              department: 'LAB',
              currentAmount: row.labAmountLakhs,
              currentFootfall: row.labFootfall,
            ),
          ),

          // Clinic Pharm
          _dataCell(
            text:
                '${_formatAmount(row.clinicPharmAmountLakhs)} / ${row.clinicPharmFootfall}',
            width: _pharmColWidth,
            textColor: row.clinicPharmAmountLakhs > 0
                ? const Color(0xFF047857)
                : const Color(0xFF0F172A),
            onTap: () => _editCell(
              index: index,
              department: 'CLINIC PHARM',
              currentAmount: row.clinicPharmAmountLakhs,
              currentFootfall: row.clinicPharmFootfall,
            ),
          ),

          // IV Pharm
          _dataCell(
            text:
                '${_formatAmount(row.ivPharmAmountLakhs)} / ${row.ivPharmFootfall}',
            width: _pharmColWidth,
            textColor: row.ivPharmAmountLakhs > 0
                ? const Color(0xFF0F766E)
                : const Color(0xFF0F172A),
            onTap: () => _editCell(
              index: index,
              department: 'IV PHARM',
              currentAmount: row.ivPharmAmountLakhs,
              currentFootfall: row.ivPharmFootfall,
            ),
          ),

          // Total Pharm (Auto computed)
          _dataCell(
            text:
                '${_formatAmount(row.totalPharmAmountLakhs)} / ${row.totalPharmFootfall}',
            width: _pharmColWidth,
            textColor: row.totalPharmAmountLakhs > 0
                ? const Color(0xFFB45309)
                : const Color(0xFF0F172A),
            isBold: row.totalPharmAmountLakhs > 0,
          ),

          // Total (Auto computed: Total Amount Lakhs / Total Footfall)
          _dataCell(
            text: row.totalAmountLakhs > 0
                ? '${_formatGrandAmount(row.totalAmountLakhs)} / ${row.totalFootfall}'
                : (row.totalFootfall > 0
                    ? '- / ${row.totalFootfall}'
                    : '0 / 0'),
            width: _totalColWidth,
            textColor: row.totalAmountLakhs > 0
                ? const Color(0xFF3730A3)
                : const Color(0xFF0F172A),
            isBold: row.totalAmountLakhs > 0,
          ),
        ],
      ),
    );
  }

  Widget _dataCell({
    required String text,
    required double width,
    Color? textColor,
    bool isBold = false,
    bool isInteractive = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: _rowHeight,
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: portalText(
            fontSize: 10.5,
            fontWeight: isBold || isInteractive
                ? FontWeight.w800
                : FontWeight.w600,
            color: textColor ?? const Color(0xFF0F172A),
          ).copyWith(
            decoration:
                isInteractive ? TextDecoration.underline : TextDecoration.none,
          ),
        ),
      ),
    );
  }

  // Scrollable Grand Total Row (With colored totals matching Image 1 & 2 exact)
  Widget _buildScrollableGrandTotalRow() {
    return Container(
      height: 44,
      color: const Color(0xFFF1F5F9),
      child: Row(
        children: [
          // Clinic
          _grandTotalCell(
            text:
                '${_formatGrandAmount(_totalClinicAmount)} /\n$_totalClinicFootfall',
            width: _deptColWidth,
            textColor: const Color(0xFF1D4ED8),
            bg: const Color(0xFFEEF2FF),
          ),
          // Lab
          _grandTotalCell(
            text: '${_formatGrandAmount(_totalLabAmount)} /\n$_totalLabFootfall',
            width: _deptColWidth,
            textColor: const Color(0xFF7E22CE),
            bg: const Color(0xFFFAF5FF),
          ),
          // Clinic Pharm
          _grandTotalCell(
            text:
                '${_formatGrandAmount(_totalClinicPharmAmount)} /\n$_totalClinicPharmFootfall',
            width: _pharmColWidth,
            textColor: const Color(0xFF047857),
            bg: const Color(0xFFF0FDF4),
          ),
          // IV Pharm
          _grandTotalCell(
            text:
                '${_formatGrandAmount(_totalIvPharmAmount)} /\n$_totalIvPharmFootfall',
            width: _pharmColWidth,
            textColor: const Color(0xFF0F766E),
            bg: const Color(0xFFF0FDFA),
          ),
          // Total Pharm
          _grandTotalCell(
            text:
                '${_formatGrandAmount(_totalPharmAmount)} /\n$_totalPharmFootfall',
            width: _pharmColWidth,
            textColor: const Color(0xFFB45309),
            bg: const Color(0xFFFFFBEB),
          ),
          // Grand Total
          _grandTotalCell(
            text:
                '${_formatGrandAmount(_grandTotalAmount)} /\n$_grandTotalFootfall',
            width: _totalColWidth,
            textColor: const Color(0xFF3730A3),
            bg: const Color(0xFFEEF2FF),
          ),
        ],
      ),
    );
  }

  Widget _grandTotalCell({
    required String text,
    required double width,
    required Color textColor,
    required Color bg,
  }) {
    return Container(
      width: width,
      height: 44,
      decoration: BoxDecoration(
        color: bg,
        border: const Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: textColor,
          height: 1.1,
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // 4. Bottom Action Bar (Cancel & Save FY 2026-27 Targets)
  // ---------------------------------------------------------
  Widget _buildBottomActionBar() {
    return Row(
      children: [
        // Cancel Button
        Expanded(
          flex: 1,
          child: SizedBox(
            height: 46,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: widget.onCancel,
              child: Text(
                'Cancel',
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Save FY 2026-27 Targets Button
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E1B4B),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                widget.onSave(_rows);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF047857),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    content: Text(
                      '$_selectedFyLabel Targets saved successfully!',
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.file_download_outlined,
                size: 17,
                color: Colors.white,
              ),
              label: Text(
                'Save $_selectedFyLabel Targets',
                style: portalText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
