import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/revenue/data/datasources/op_revenue_remote_datasource.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';
import 'package:timelay_health/features/op/revenue/data/repositories/op_revenue_targets_repository.dart';
import 'package:timelay_health/features/op/revenue/presentation/models/op_revenue_analytics_ui.dart';
import 'package:timelay_health/features/op/revenue/presentation/widgets/op_revenue_widgets.dart';
import 'package:timelay_health/features/op/revenue/presentation/widgets/op_target_matrix_widget.dart';
import 'package:timelay_health/features/op/shared/widgets/op_top_bar.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

class OpRevenueAnalyticsScreen extends StatefulWidget {
  const OpRevenueAnalyticsScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  State<OpRevenueAnalyticsScreen> createState() =>
      _OpRevenueAnalyticsScreenState();
}

enum _AnalyticsTab { segAndTarget, revenueAnalytics, showGraph }

class _OpRevenueAnalyticsScreenState extends State<OpRevenueAnalyticsScreen> {
  _AnalyticsTab _currentTab = _AnalyticsTab.revenueAnalytics;

  // Filter chips (All first, then the rest)
  static const List<String> _periods = [
    'All',
    'Today',
    'Yesterday',
    'This Week',
    'Last 7 Days',
    'This Month',
    'Last Month',
    'This Year',
  ];

  String _selectedPeriod = 'Today';
  late DateTime _fromDate;
  late DateTime _toDate;

  // Reconciliation state
  double? _enteredCash;
  double? _bankCredit;

  // Remote data source & state
  final OpRevenueRemoteDataSource _remoteDataSource =
      OpRevenueRemoteDataSource();
  OpRevenueAnalyticsApiResponse? _apiResponse;
  bool _isLoading = true;
  String? _errorMessage;
  final Map<String, _RetailPharmacyDraft> _retailDrafts = {};
  final Set<String> _savingRetailKeys = {};
  int _auditCacheToken = 0;
  int _auditRowsCacheToken = -1;
  List<OpAuditTableRowUi>? _auditRowsCache;
  final ScrollController _pageScroll = ScrollController();
  final ScrollController _filterScroll = ScrollController();
  late final List<GlobalKey> _periodChipKeys =
      List.generate(_periods.length, (_) => GlobalKey());

  void _invalidateAuditRowsCache() {
    _auditCacheToken++;
    _auditRowsCache = null;
  }

  void _keepFilterVisible(String period) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_pageScroll.hasClients) {
        _pageScroll.jumpTo(0);
      }
      final idx = _periods.indexOf(period);
      if (idx < 0) return;
      final ctx = _periodChipKeys[idx].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, now.day);
    _toDate = DateTime(now.year, now.month, now.day);
    _loadAllData();
  }

  @override
  void dispose() {
    _pageScroll.dispose();
    _filterScroll.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    await Future.wait([
      _loadRevenueAnalytics(),
      _loadRevenueTargets(),
    ]);
  }

  Future<void> _loadRevenueTargets() async {
    try {
      final res = await _remoteDataSource.fetchRevenueTargets();
      if (res.success && res.targets.isNotEmpty) {
        OpRevenueTargetsRepository.instance.updateFromApi(res.targets);
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint('Error loading revenue targets: $e');
    }
  }

  String _formatApiDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _loadRevenueAnalytics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (OpRevenueTargetsRepository.instance.rawTargets.isEmpty) {
        _loadRevenueTargets();
      }
      final res = await _remoteDataSource.fetchRevenueAnalytics(
        from: _formatApiDate(_fromDate),
        to: _formatApiDate(_toDate),
      );
      if (mounted) {
        setState(() {
          _apiResponse = res;
          _isLoading = false;
          _enteredCash = res.cashReceived?.toDouble();
          _bankCredit = res.bankCredit?.toDouble();
          _retailDrafts.clear();
          _savingRetailKeys.clear();
          _invalidateAuditRowsCache();
        });
        _keepFilterVisible(_selectedPeriod);
      }
    } catch (e, st) {
      debugPrint('Error loading revenue analytics: $e\n$st');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  String _formatK(num amount, {bool isSurplus = false}) {
    final prefix = isSurplus ? '+' : '';
    final rounded = amount.round();
    if (rounded >= 10000000) {
      final inCr = rounded / 10000000.0;
      final s = inCr.toStringAsFixed(2);
      final clean = s.endsWith('.00') ? s.substring(0, s.length - 3) : s;
      return '$prefix₹$clean Cr';
    } else if (rounded >= 100000) {
      final inLakhs = rounded / 100000.0;
      final s = inLakhs.toStringAsFixed(2);
      final clean = s.endsWith('.00')
          ? s.substring(0, s.length - 3)
          : (s.endsWith('0') ? s.substring(0, s.length - 1) : s);
      return '$prefix₹$clean L';
    } else if (rounded >= 1000) {
      final k = rounded / 1000.0;
      final s = k.toStringAsFixed(1);
      final clean = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      return '$prefix₹${clean}K';
    }
    return '$prefix₹$rounded';
  }

  String _formatTarget(num target) {
    final rounded = target.round();
    if (rounded >= 10000000) {
      final inCr = rounded / 10000000.0;
      final s = inCr.toStringAsFixed(inCr % 1 == 0 ? 0 : 1);
      return '₹$s Cr';
    } else if (rounded >= 100000) {
      final inLakhs = rounded / 100000.0;
      final s = inLakhs.toStringAsFixed(inLakhs % 1 == 0 ? 0 : 1);
      return '₹$s L';
    } else if (rounded >= 1000) {
      final k = rounded / 1000.0;
      final s = k.toStringAsFixed(1);
      final clean = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      return '₹${clean}K';
    }
    return '₹$rounded';
  }

  String _formatShortfallK(num shortfall) {
    if (shortfall < 0) {
      final surplus = -shortfall;
      if (surplus >= 100000) {
        return '+₹${(surplus / 100000).toStringAsFixed(1)}L surplus';
      } else if (surplus >= 1000) {
        return '+₹${(surplus / 1000).toStringAsFixed(1)}K surplus';
      }
      return '+₹${surplus.toInt()} surplus';
    } else if (shortfall == 0) {
      return 'Target Met';
    }
    if (shortfall >= 100000) {
      return '₹${(shortfall / 100000).toStringAsFixed(1)}L short';
    } else if (shortfall >= 1000) {
      final k = shortfall / 1000;
      final s = k.toStringAsFixed(1);
      final clean = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
      return '₹${clean}K short';
    }
    return '₹${shortfall.toInt()} short';
  }

  String _formatNumberWithCommas(num n) {
    final isNegative = n < 0;
    final absVal = n.abs();
    final diffFromInt = (absVal - absVal.roundToDouble()).abs();
    final hasDecimal = diffFromInt > 0.005;

    final String intStr;
    final String decStr;
    if (hasDecimal) {
      final fixed = absVal.toStringAsFixed(2);
      final parts = fixed.split('.');
      intStr = parts[0];
      decStr = parts[1];
    } else {
      intStr = absVal.round().toString();
      decStr = '';
    }

    final String formattedInt;
    if (intStr.length <= 3) {
      formattedInt = intStr;
    } else {
      final lastThree = intStr.substring(intStr.length - 3);
      final rest = intStr.substring(0, intStr.length - 3);
      final formattedRest = rest.replaceAllMapped(
        RegExp(r'\B(?=(\d{2})+(?!\d))'),
        (Match m) => ',',
      );
      formattedInt = '$formattedRest,$lastThree';
    }

    final sign = isNegative ? '-' : '';
    if (hasDecimal && decStr != '00') {
      return '$sign$formattedInt.$decStr';
    }
    return '$sign$formattedInt';
  }

  // Exact data fallback
  static const OpRevenueGrandTotalUi _grandTotalData = OpRevenueGrandTotalUi(
    totalRevenue: '₹7.1K',
    revenueTarget: '₹26.7K',
    shortfallText: '-19,538 short (-73%)',
    footfallTotal: '4',
    footfallTarget: '67 Footfall',
    conversionRate: '6% conversion',
    targetProgressPercent: 27,
    shortfallPercent: 'Shortfall -73%',
    cash: '₹0',
    online: '₹6.8K',
    due: '₹300',
    clinicRevenue: '₹600',
    clinicTarget: '₹0',
    clinicFootfall: '2',
    clinicFootfallTarget: '0',
    labRevenue: '₹6.5K',
    labTarget: '₹0',
    labFootfall: '2',
    labFootfallTarget: '0',
    clinicPharmRevenue: '₹0',
    clinicPharmTarget: '₹0',
    clinicPharmFootfall: '0',
    clinicPharmFootfallTarget: '0',
    totalPharmRevenue: '₹0',
    totalPharmTarget: '₹0',
    totalPharmFootfall: '0',
    totalPharmFootfallTarget: '0',
  );

  OpRevenueDepartmentData _effectiveRowRetail(OpRevenueAnalyticsRow r) {
    final draft = _retailDrafts[r.rowKey];
    if (draft != null) {
      return OpRevenueDepartmentData(
        cash: draft.cash,
        online: draft.online,
        total: draft.total,
        footFall: draft.footFall,
      );
    }
    return r.retailPharmacy;
  }

  OpRevenueDepartmentData get _effectiveTotalPharmacy {
    if (_apiResponse == null) return const OpRevenueDepartmentData();
    if (_retailDrafts.isEmpty) {
      return _apiResponse!.totalPharmacy;
    }
    num tot = 0, c = 0, o = 0, crd = 0, ins = 0, d = 0, ff = 0;
    for (final r in _apiResponse!.rows) {
      final tp = _effectiveRowRetail(r);
      tot += tp.total;
      c += tp.cash;
      o += tp.online;
      crd += tp.card;
      ins += tp.insurance;
      d += tp.due;
      ff += tp.footFall;
    }
    return OpRevenueDepartmentData(
      total: tot,
      cash: c,
      online: o,
      card: crd,
      insurance: ins,
      due: d,
      footFall: ff,
    );
  }

  bool get _isEffectiveRetailZero {
    final tp = _effectiveTotalPharmacy;
    return tp.cash == 0 && tp.online == 0 && tp.total == 0 && tp.footFall == 0;
  }

  OpRevenueDepartmentData get _effectiveWPharmacy {
    if (_apiResponse == null || _isEffectiveRetailZero) {
      return const OpRevenueDepartmentData();
    }
    final tp = _effectiveTotalPharmacy;
    final cp = _apiResponse!.categoryBreakdown.pharmacy;
    final cpOnline = cp.online + cp.card;
    final tpOnline = tp.online + tp.card;
    return OpRevenueDepartmentData(
      cash: tp.cash - cp.cash,
      online: tpOnline - cpOnline,
      total: tp.total - (cp.cash + cpOnline),
      footFall: tp.footFall - cp.footFall,
    );
  }

  num get _effectiveGrandCash {
    if (_apiResponse == null) return 0;
    final cb = _apiResponse!.categoryBreakdown;
    return cb.clinic.cash +
        cb.lab.cash +
        cb.pharmacy.cash +
        (_isEffectiveRetailZero ? 0 : _effectiveWPharmacy.cash);
  }

  num get _effectiveGrandOnline {
    if (_apiResponse == null) return 0;
    final cb = _apiResponse!.categoryBreakdown;
    final baseOnline = cb.clinic.online +
        cb.clinic.card +
        cb.lab.online +
        cb.lab.card +
        cb.pharmacy.online +
        cb.pharmacy.card;
    return baseOnline +
        (_isEffectiveRetailZero ? 0 : _effectiveWPharmacy.online);
  }

  num get _effectiveGrandDue {
    if (_apiResponse == null) return 0;
    return _apiResponse!.grandDue;
  }

  num get _effectiveGrandTotalAmount {
    if (_apiResponse == null) return 0;
    final cb = _apiResponse!.categoryBreakdown;
    final baseTotal = cb.clinic.total + cb.lab.total + cb.pharmacy.total;
    return baseTotal +
        (_isEffectiveRetailZero ? 0 : _effectiveWPharmacy.total);
  }

  num get _effectiveGrandFootfall {
    if (_apiResponse == null) return 0;
    final cb = _apiResponse!.categoryBreakdown;
    return cb.clinic.footFall +
        cb.lab.footFall +
        cb.pharmacy.footFall +
        (_isEffectiveRetailZero ? 0 : _effectiveWPharmacy.footFall);
  }

  OpRevenueGrandTotalUi get _effectiveGrandTotal {
    final tg = OpRevenueTargetsRepository.instance.getTargetsForRange(
      _fromDate,
      _toDate,
    );

    if (_apiResponse == null) return _grandTotalData;

    final total = _effectiveGrandTotalAmount;
    final cash = _effectiveGrandCash;
    final online = _effectiveGrandOnline;
    final due = _effectiveGrandDue;
    final footfall = _effectiveGrandFootfall;

    final days = (_toDate.difference(_fromDate).inDays + 1).clamp(1, 366);
    final targetRevenueNum = tg.grandTarget;
    final targetFootfallNum = tg.grandFootfall;
    final hasTarget = targetRevenueNum > 0;

    final diff = total - targetRevenueNum;
    final diffAbs = diff.abs();
    final pct = hasTarget ? (total / targetRevenueNum) * 100 : 0.0;
    final shortPct = 100.0 - pct;
    final isSurplus = hasTarget && diff > 0;
    final percentVal = (isSurplus ? (pct - 100) : shortPct).round();
    final progressPercent = hasTarget ? pct.round().clamp(0, 100) : 0;

    final String shortfallText;
    final String shortfallPercentBadge;
    if (!hasTarget) {
      shortfallText = 'No target set';
      shortfallPercentBadge = 'No target';
    } else if (diffAbs < 0.5) {
      shortfallText = 'Target Met';
      shortfallPercentBadge = 'MATCHED';
    } else if (isSurplus) {
      shortfallText =
          '+₹${_formatNumberWithCommas(diffAbs.round())} surplus (+$percentVal%)';
      shortfallPercentBadge = 'Exceeded +$percentVal%';
    } else {
      shortfallText =
          '-₹${_formatNumberWithCommas(diffAbs.round())} short (-$percentVal%)';
      shortfallPercentBadge = 'Shortfall -$percentVal%';
    }

    final footfallStr = hasTarget && footfall > targetFootfallNum
        ? '+${footfall.round()}'
        : footfall.round().toString();

    final targetDaysHeader = days == 1
        ? "TODAY'S TARGET"
        : '$days ${days == 1 ? 'DAY' : 'DAYS'} TARGET';

    final cb = _apiResponse!.categoryBreakdown;
    final tp = _effectiveTotalPharmacy;

    ({String text, bool isSurplus}) deptShortfall(num actual, num target) {
      if (target <= 0) return (text: 'No target set', isSurplus: false);
      final diff = target - actual;
      if (diff.abs() < 0.5) return (text: '0%', isSurplus: false);
      final pct = (actual / target) * 100;
      final isAbove = diff < 0;
      final percentVal =
          (isAbove ? (pct - 100) : (100 - pct)).round().abs();
      return (
        text: isAbove ? '+$percentVal%' : '-$percentVal%',
        isSurplus: isAbove,
      );
    }

    final clinicSf = deptShortfall(cb.clinic.total, tg.clinicTarget);
    final labSf = deptShortfall(cb.lab.total, tg.labTarget);
    final cpSf = deptShortfall(cb.pharmacy.total, tg.cpTarget);
    final tpSf = deptShortfall(tp.total, tg.tpTarget);

    return OpRevenueGrandTotalUi(
      totalRevenue: _formatK(total),
      revenueTarget: _formatTarget(targetRevenueNum),
      shortfallText: shortfallText,
      footfallTotal: footfallStr,
      footfallTarget: '$targetFootfallNum',
      conversionRate: footfall > 0
          ? '${((total / (footfall * 1000)) * 10).clamp(1, 100).toInt()}% conversion'
          : '0% conversion',
      targetProgressPercent: progressPercent,
      shortfallPercent: shortfallPercentBadge,
      cash: _formatK(cash),
      online: _formatK(online),
      due: _formatK(due),
      clinicRevenue: _formatK(cb.clinic.total),
      clinicTarget: _formatTarget(tg.clinicTarget),
      clinicFootfall: '${cb.clinic.footFall.round()}',
      clinicFootfallTarget: '${tg.clinicFootfall}',
      clinicShortfall: clinicSf.text,
      clinicIsSurplus: clinicSf.isSurplus,
      labRevenue: _formatK(cb.lab.total),
      labTarget: _formatTarget(tg.labTarget),
      labFootfall: '${cb.lab.footFall.round()}',
      labFootfallTarget: '${tg.labFootfall}',
      labShortfall: labSf.text,
      labIsSurplus: labSf.isSurplus,
      clinicPharmRevenue: _formatK(cb.pharmacy.total),
      clinicPharmTarget: _formatTarget(tg.cpTarget),
      clinicPharmFootfall: '${cb.pharmacy.footFall.round()}',
      clinicPharmFootfallTarget: '${tg.cpFootfall}',
      clinicPharmShortfall: cpSf.text,
      clinicPharmIsSurplus: cpSf.isSurplus,
      totalPharmRevenue: _formatK(tp.total),
      totalPharmTarget: _formatTarget(tg.tpTarget),
      totalPharmFootfall: '${tp.footFall.round()}',
      totalPharmFootfallTarget: '${tg.tpFootfall}',
      totalPharmShortfall: tpSf.text,
      totalPharmIsSurplus: tpSf.isSurplus,
      targetDaysHeader: targetDaysHeader,
      isSurplus: isSurplus,
    );
  }

  // All 5 Departments matching table exact names and values
  static const List<OpDepartmentPerformanceItemUi> _deptItems = [
    OpDepartmentPerformanceItemUi(
      name: 'CLINIC',
      accentColor: Color(0xFF2563EB),
      icon: Icons.home_outlined,
      shortfallBadge: 'Shortfall -91%',
      totalRevenue: '₹600',
      revenueTarget: '₹6.7K',
      footfall: '2',
      footfallTarget: '23',
      cash: '₹0',
      online: '₹300',
      onlineColor: Color(0xFF2563EB),
      due: '₹300',
      dueColor: Color(0xFFEF4444),
      targetText: 'Target: ₹600 / ₹6,667',
      shortfallText: '-6,067 short (-91%)',
      targetProgress: 0.09,
    ),
    OpDepartmentPerformanceItemUi(
      name: 'LAB',
      accentColor: Color(0xFF9333EA),
      icon: Icons.science_outlined,
      shortfallBadge: 'Shortfall -51%',
      totalRevenue: '₹6.5K',
      revenueTarget: '₹13.3K',
      footfall: '2',
      footfallTarget: '33',
      cash: '₹0',
      online: '₹6.5K',
      onlineColor: Color(0xFF9333EA),
      due: '₹0',
      targetText: 'Target: ₹6,529 / ₹13,333',
      shortfallText: '-6,804 short (-51%)',
      targetProgress: 0.49,
    ),
    OpDepartmentPerformanceItemUi(
      name: 'CLINIC PHARMACY',
      accentColor: Color(0xFF10B981),
      icon: Icons.medication_outlined,
      shortfallBadge: 'Shortfall -100%',
      totalRevenue: '₹0',
      revenueTarget: '₹3.3K',
      footfall: '0',
      footfallTarget: '7',
      cash: '₹0',
      online: '₹0',
      due: '₹0',
      targetText: 'Target: ₹0 / ₹3,333',
      shortfallText: '-3,333 short (-100%)',
      targetProgress: 0.0,
    ),
    OpDepartmentPerformanceItemUi(
      name: 'TOTAL PHARMACY',
      accentColor: Color(0xFFF59E0B),
      icon: Icons.shopping_bag_outlined,
      shortfallBadge: 'Shortfall -100%',
      totalRevenue: '₹0',
      revenueTarget: '₹6.7K',
      footfall: '0',
      footfallTarget: '10',
      cash: '₹0',
      online: '₹0',
      due: '₹0',
      targetText: 'Target: ₹0 / ₹6,667',
      shortfallText: '-6,667 short (-100%)',
      targetProgress: 0.0,
    ),
  ];

  List<OpDepartmentPerformanceItemUi> get _effectiveDeptItems {
    final tg = OpRevenueTargetsRepository.instance.getTargetsForRange(
      _fromDate,
      _toDate,
    );

    if (_apiResponse == null) return _deptItems;

    final cb = _apiResponse!.categoryBreakdown;
    final days = (_toDate.difference(_fromDate).inDays + 1).clamp(1, 366);
    final targetDaysHeader = days == 1
        ? "TODAY'S TARGET"
        : '$days ${days == 1 ? 'DAY' : 'DAYS'} TARGET';

    OpDepartmentPerformanceItemUi buildDeptItem({
      required String name,
      required Color accentColor,
      required IconData icon,
      required num total,
      required num target,
      required num footfall,
      required int footfallTarget,
      required num cash,
      required num online,
      required num due,
      Color? onlineColor,
      Color? dueColor,
    }) {
      final hasTarget = target > 0;
      final diff = total - target;
      final diffAbs = diff.abs();
      final pct = hasTarget ? (total / target) * 100 : 0.0;
      final shortPct = 100.0 - pct;
      final isSurplus = hasTarget && diff > 0;
      final percentVal = (isSurplus ? (pct - 100) : shortPct).round();
      final prog = hasTarget ? (total / target).clamp(0.0, 1.0) : 0.0;

      final String badge;
      final String sfText;
      if (!hasTarget) {
        badge = 'No target';
        sfText = 'No target set';
      } else if (diffAbs < 0.5) {
        badge = 'MATCHED';
        sfText = 'Target Met';
      } else if (isSurplus) {
        badge = 'Exceeded +$percentVal%';
        sfText =
            '+₹${_formatNumberWithCommas(diffAbs.round())} surplus (+$percentVal%)';
      } else {
        badge = 'Shortfall -$percentVal%';
        sfText =
            '-₹${_formatNumberWithCommas(diffAbs.round())} short (-$percentVal%)';
      }

      final ffStr = hasTarget && footfall > footfallTarget
          ? '+${footfall.round()}'
          : footfall.round().toString();

      final isAmountShort = hasTarget && total < target;
      final isFootfallShort =
          footfallTarget > 0 && footfall < footfallTarget;

      return OpDepartmentPerformanceItemUi(
        name: name,
        accentColor: accentColor,
        icon: icon,
        shortfallBadge: badge,
        totalRevenue: _formatK(total, isSurplus: isSurplus),
        revenueTarget: _formatTarget(target),
        footfall: ffStr,
        footfallTarget: '$footfallTarget',
        cash: _formatK(cash),
        online: _formatK(online),
        onlineColor: onlineColor,
        due: _formatK(due),
        dueColor: dueColor,
        targetText:
            '₹${_formatNumberWithCommas(total.round())} / ₹${_formatNumberWithCommas(target.round())}',
        shortfallText: sfText,
        targetProgress: prog,
        targetDaysHeader: targetDaysHeader,
        isSurplus: isSurplus,
        isAmountShort: isAmountShort,
        isFootfallShort: isFootfallShort,
      );
    }

    // Clinic
    final clinicItem = buildDeptItem(
      name: 'CLINIC',
      accentColor: const Color(0xFF2563EB),
      icon: Icons.home_outlined,
      total: cb.clinic.total,
      target: tg.clinicTarget,
      footfall: cb.clinic.footFall,
      footfallTarget: tg.clinicFootfall,
      cash: cb.clinic.cash,
      online: cb.clinic.online + cb.clinic.card,
      due: cb.clinic.due,
      onlineColor: const Color(0xFF2563EB),
      dueColor: const Color(0xFFEF4444),
    );

    // Lab
    final labItem = buildDeptItem(
      name: 'LAB',
      accentColor: const Color(0xFF9333EA),
      icon: Icons.science_outlined,
      total: cb.lab.total,
      target: tg.labTarget,
      footfall: cb.lab.footFall,
      footfallTarget: tg.labFootfall,
      cash: cb.lab.cash,
      online: cb.lab.online + cb.lab.card,
      due: cb.lab.due,
      onlineColor: const Color(0xFF9333EA),
    );

    // Clinic Pharmacy
    final cpItem = buildDeptItem(
      name: 'CLINIC PHARMACY',
      accentColor: const Color(0xFF10B981),
      icon: Icons.medication_outlined,
      total: cb.pharmacy.total,
      target: tg.cpTarget,
      footfall: cb.pharmacy.footFall,
      footfallTarget: tg.cpFootfall,
      cash: cb.pharmacy.cash,
      online: cb.pharmacy.online + cb.pharmacy.card,
      due: cb.pharmacy.due,
      onlineColor: const Color(0xFF10B981),
    );

    // Total Pharmacy (from retailPharmacy in API + any live table edits)
    final tp = _effectiveTotalPharmacy;
    final tpItem = buildDeptItem(
      name: 'TOTAL PHARMACY',
      accentColor: const Color(0xFFF59E0B),
      icon: Icons.shopping_bag_outlined,
      total: tp.total,
      target: tg.tpTarget,
      footfall: tp.footFall,
      footfallTarget: tg.tpFootfall,
      cash: tp.cash,
      online: tp.online + tp.card,
      due: tp.due,
      onlineColor: const Color(0xFFF59E0B),
    );

    return [clinicItem, labItem, cpItem, tpItem];
  }

  String _formatInt(num val) {
    return _formatNumberWithCommas(val);
  }

  List<OpAuditTableRowUi> get _effectiveAuditTableRows {
    if (_auditRowsCache != null && _auditRowsCacheToken == _auditCacheToken) {
      return _auditRowsCache!;
    }
    final rows = _computeAuditTableRows();
    _auditRowsCache = rows;
    _auditRowsCacheToken = _auditCacheToken;
    return rows;
  }

  List<OpAuditTableRowUi> _computeAuditTableRows() {
    if (_apiResponse == null) {
      return _auditTableRows;
    }
    if (_apiResponse!.rows.isEmpty) {
      return const [
        OpAuditTableRowUi(
          dateLabel: 'NO DATA',
          clinicCash: '0',
          clinicOnline: '0',
          clinicDue: '0',
          clinicTotal: '0',
          clinicFootfall: '0',
          labCash: '0',
          labOnline: '0',
          labDue: '0',
          labTotal: '0',
          labFootfall: '0',
          clinicPharmCash: '0',
          clinicPharmOnline: '0',
          clinicPharmDue: '0',
          clinicPharmTotal: '0',
          clinicPharmFootfall: '0',
          ivPharmCash: '0',
          ivPharmOnline: '0',
          ivPharmDue: '0',
          ivPharmTotal: '0',
          ivPharmFootfall: '0',
          totalPharmCash: '0',
          totalPharmOnline: '0',
          totalPharmTotal: '0',
          totalPharmFootfall: '0',
          grandCash: '0',
          grandOnline: '0',
          grandDue: '0',
          grandTotal: '0',
          grandFootfall: '0',
          cashRcvd: '-',
          cashDw: '-',
          cashStatus: '-',
          bankCredit: '-',
          creditedDw: '-',
          bankStatus: '-',
        ),
      ];
    }

    final rows = <OpAuditTableRowUi>[];
    num sumClinicCash = 0,
        sumClinicOnline = 0,
        sumClinicDue = 0,
        sumClinicTotal = 0,
        sumClinicFf = 0;
    num sumLabCash = 0,
        sumLabOnline = 0,
        sumLabDue = 0,
        sumLabTotal = 0,
        sumLabFf = 0;
    num sumCpCash = 0,
        sumCpOnline = 0,
        sumCpDue = 0,
        sumCpTotal = 0,
        sumCpFf = 0;
    num sumWpCash = 0,
        sumWpOnline = 0,
        sumWpDue = 0,
        sumWpTotal = 0,
        sumWpFf = 0;
    num sumTpCash = 0,
        sumTpOnline = 0,
        sumTpTotal = 0,
        sumTpFf = 0;
    num sumGrandCash = 0,
        sumGrandOnline = 0,
        sumGrandDue = 0,
        sumGrandTotal = 0,
        sumGrandFf = 0;
    num sumBankCredit = 0;
    num sumCashReceived = 0;

    for (final r in _apiResponse!.rows) {
      final cb = r.categoryBreakdown;
      final cOnline = cb.clinic.online + cb.clinic.card;
      final lOnline = cb.lab.online + cb.lab.card;
      final pOnline = cb.pharmacy.online + cb.pharmacy.card;

      final tp = _effectiveRowRetail(r);
      final tpOnline = tp.online + tp.card;
      final tpTotal = tp.cash + tpOnline;
      final tpCash = tp.cash;
      final tpFf = tp.footFall;

      final savedTp = r.retailPharmacy;
      final savedTpOnline = savedTp.online + savedTp.card;
      final hasUnsavedRetail = tpCash != savedTp.cash ||
          tpOnline != savedTpOnline ||
          tpFf != savedTp.footFall;

      final isRetailZero = tpCash == 0 && tpOnline == 0 && tpTotal == 0 && tpFf == 0;

      // W Pharmacy = Total Pharmacy - Clinic Pharmacy
      final num wCash = isRetailZero ? 0 : (tpCash - cb.pharmacy.cash);
      final num wOnline = isRetailZero ? 0 : (tpOnline - pOnline);
      const num wDue = 0;
      final num wTotal = isRetailZero ? 0 : (tpTotal - (cb.pharmacy.cash + pOnline));
      final num wFf = isRetailZero ? 0 : (tpFf - cb.pharmacy.footFall);

      // Grand Total for this row (matching React renderTableRow)
      final num gCash = cb.clinic.cash + cb.lab.cash + cb.pharmacy.cash + (isRetailZero ? 0 : wCash);
      final num gOnline = cOnline + lOnline + pOnline + (isRetailZero ? 0 : wOnline);
      final num gDue = cb.clinic.due + cb.lab.due + cb.pharmacy.due;
      final num gTotal = gCash + gOnline + gDue;
      final num gFf = cb.clinic.footFall + cb.lab.footFall + cb.pharmacy.footFall + (isRetailZero ? 0 : wFf);

      sumClinicCash += cb.clinic.cash;
      sumClinicOnline += cOnline;
      sumClinicDue += cb.clinic.due;
      sumClinicTotal += cb.clinic.total;
      sumClinicFf += cb.clinic.footFall;

      sumLabCash += cb.lab.cash;
      sumLabOnline += lOnline;
      sumLabDue += cb.lab.due;
      sumLabTotal += cb.lab.total;
      sumLabFf += cb.lab.footFall;

      sumCpCash += cb.pharmacy.cash;
      sumCpOnline += pOnline;
      sumCpDue += cb.pharmacy.due;
      sumCpTotal += cb.pharmacy.total;
      sumCpFf += cb.pharmacy.footFall;

      sumWpCash += wCash;
      sumWpOnline += wOnline;
      sumWpDue += wDue;
      sumWpTotal += wTotal;
      sumWpFf += wFf;

      sumTpCash += tpCash;
      sumTpOnline += tpOnline;
      sumTpTotal += tpTotal;
      sumTpFf += tpFf;

      sumGrandCash += gCash;
      sumGrandOnline += gOnline;
      sumGrandDue += gDue;
      sumGrandTotal += gTotal;
      sumGrandFf += gFf;

      // Format date (e.g. 2026-11-26 -> 26/11/26, 2026-01 -> Jan 2026)
      final dLabel = r.formattedDateLabel;

      // Cash Audit
      final cRcvd = r.cashReceived ??
          (_apiResponse!.rows.length == 1
              ? (_enteredCash ?? _apiResponse!.cashReceived)
              : null);
      if (cRcvd != null && cRcvd > 0) {
        sumCashReceived += cRcvd;
      }
      final String cashRcvdStr;
      final String cashDwStr;
      final String cashStatusStr;
      if (cRcvd != null) {
        cashRcvdStr = '₹${_formatInt(cRcvd)}';
        final diff = cRcvd - gCash;
        final diffAbs = diff.abs();
        cashDwStr = diffAbs < 0.5 ? '0' : _formatInt(diffAbs);
        cashStatusStr = diffAbs < 0.5 ? 'MATCHED' : (diff > 0 ? 'RCVD MORE' : 'RCVD LESS');
      } else {
        cashRcvdStr = '-';
        cashDwStr = '-';
        cashStatusStr = '-';
      }

      final num? bCredRaw = r.bankCredit ??
          (_apiResponse!.rows.length == 1
              ? (_bankCredit ?? _apiResponse!.bankCredit)
              : null);
      final num? bCred =
          (bCredRaw != null && bCredRaw > 0) ? bCredRaw : null;
      if (bCred != null) {
        sumBankCredit += bCred;
      }
      final String bankCredStr;
      final String creditedDwStr;
      final String bankStatusStr;
      if (bCred != null) {
        bankCredStr = '₹${_formatInt(bCred)}';
        final diff = bCred - gOnline;
        final diffAbs = diff.abs();
        creditedDwStr = diffAbs < 0.5 ? '0' : _formatInt(diffAbs);
        bankStatusStr = diffAbs < 0.5
            ? 'MATCHED'
            : (diff > 0 ? 'CREDIT MORE' : 'CREDIT LESS');
      } else {
        bankCredStr = '-';
        creditedDwStr = '-';
        bankStatusStr = '-';
      }

      final rawSavedBy = r.savedBy?.trim() ?? '';
      final empSubmittedBy = rawSavedBy.isNotEmpty ? rawSavedBy : '—';
      final rawReconciledBy = r.reconciledBy?.trim() ?? '';
      final reconciledBy =
          rawReconciledBy.isNotEmpty ? rawReconciledBy : '—';

      rows.add(
        OpAuditTableRowUi(
          rowKey: r.rowKey,
          dateLabel: dLabel,
          clinicCash: _formatInt(cb.clinic.cash),
          clinicOnline: _formatInt(cOnline),
          clinicDue: _formatInt(cb.clinic.due),
          clinicTotal: _formatInt(cb.clinic.total),
          clinicFootfall: _formatInt(cb.clinic.footFall),
          labCash: _formatInt(cb.lab.cash),
          labOnline: _formatInt(lOnline),
          labDue: _formatInt(cb.lab.due),
          labTotal: _formatInt(cb.lab.total),
          labFootfall: _formatInt(cb.lab.footFall),
          clinicPharmCash: _formatInt(cb.pharmacy.cash),
          clinicPharmOnline: _formatInt(pOnline),
          clinicPharmDue: _formatInt(cb.pharmacy.due),
          clinicPharmTotal: _formatInt(cb.pharmacy.total),
          clinicPharmFootfall: _formatInt(cb.pharmacy.footFall),
          ivPharmCash: _formatInt(wCash),
          ivPharmOnline: _formatInt(wOnline),
          ivPharmDue: _formatInt(wDue),
          ivPharmTotal: _formatInt(wTotal),
          ivPharmFootfall: _formatInt(wFf),
          totalPharmCash: _formatInt(tpCash),
          totalPharmOnline: _formatInt(tpOnline),
          totalPharmTotal: _formatInt(tpTotal),
          totalPharmFootfall: _formatInt(tpFf),
          rawTotalPharmCash: tpCash,
          rawTotalPharmOnline: tpOnline,
          rawTotalPharmFootfall: tpFf,
          isRetailEditable: true,
          hasUnsavedRetailChange: hasUnsavedRetail,
          isSavingRetail: _savingRetailKeys.contains(r.rowKey),
          grandCash: _formatInt(gCash),
          grandOnline: _formatInt(gOnline),
          grandDue: _formatInt(gDue),
          grandTotal: _formatInt(gTotal),
          grandFootfall: _formatInt(gFf),
          cashRcvd: cashRcvdStr,
          cashDw: cashDwStr,
          cashStatus: cashStatusStr,
          bankCredit: bankCredStr,
          creditedDw: creditedDwStr,
          bankStatus: bankStatusStr,
          employeeSubmittedBy: empSubmittedBy,
          reconciledBy: reconciledBy,
        ),
      );
    }

    // Summary Row (matching React tableTotal)
    final effectiveBankCredit = sumBankCredit > 0
        ? sumBankCredit
        : (_bankCredit ?? _apiResponse!.bankCredit ?? 0);
    final effectiveCashReceived = sumCashReceived > 0
        ? sumCashReceived
        : (_enteredCash ?? _apiResponse!.cashReceived ?? 0);

    final cashDwVal = effectiveCashReceived - sumGrandCash;
    final cashDwAbs = cashDwVal.abs();
    final String sumCashRcvdStr = effectiveCashReceived > 0
        ? '₹${_formatNumberWithCommas(effectiveCashReceived)}'
        : '-';
    final String sumCashDwStr = effectiveCashReceived > 0
        ? (cashDwAbs < 0.005 ? '0' : _formatNumberWithCommas(cashDwAbs))
        : '-';
    final String sumCashStatusStr = effectiveCashReceived > 0
        ? (cashDwAbs < 0.005 ? 'MATCHED' : (cashDwVal > 0 ? 'RCVD MORE' : 'RCVD LESS'))
        : '-';

    final bankDwVal = effectiveBankCredit - sumGrandOnline;
    final bankDwAbs = bankDwVal.abs();
    final String sumBankCredStr = effectiveBankCredit > 0
        ? '₹${_formatNumberWithCommas(effectiveBankCredit)}'
        : '-';
    final String sumBankDwStr = effectiveBankCredit > 0
        ? (bankDwAbs < 0.005 ? '0' : _formatNumberWithCommas(bankDwAbs))
        : '-';
    final String sumBankStatusStr = effectiveBankCredit > 0
        ? (bankDwAbs < 0.005 ? 'MATCHED' : (bankDwVal > 0 ? 'CREDIT MORE' : 'CREDIT LESS'))
        : '-';

    rows.add(
      OpAuditTableRowUi(
        dateLabel:
            'TOTAL\n(${rows.length} ${rows.length == 1 ? 'row' : 'rows'})',
        isSummaryRow: true,
        clinicCash: _formatNumberWithCommas(sumClinicCash),
        clinicOnline: _formatNumberWithCommas(sumClinicOnline),
        clinicDue: _formatNumberWithCommas(sumClinicDue),
        clinicTotal: _formatNumberWithCommas(sumClinicTotal),
        clinicFootfall: _formatInt(sumClinicFf),
        labCash: _formatNumberWithCommas(sumLabCash),
        labOnline: _formatNumberWithCommas(sumLabOnline),
        labDue: _formatNumberWithCommas(sumLabDue),
        labTotal: _formatNumberWithCommas(sumLabTotal),
        labFootfall: _formatInt(sumLabFf),
        clinicPharmCash: _formatNumberWithCommas(sumCpCash),
        clinicPharmOnline: _formatNumberWithCommas(sumCpOnline),
        clinicPharmDue: _formatNumberWithCommas(sumCpDue),
        clinicPharmTotal: _formatNumberWithCommas(sumCpTotal),
        clinicPharmFootfall: _formatInt(sumCpFf),
        ivPharmCash: _formatNumberWithCommas(sumWpCash),
        ivPharmOnline: _formatNumberWithCommas(sumWpOnline),
        ivPharmDue: _formatNumberWithCommas(sumWpDue),
        ivPharmTotal: _formatNumberWithCommas(sumWpTotal),
        ivPharmFootfall: _formatInt(sumWpFf),
        totalPharmCash: _formatNumberWithCommas(sumTpCash),
        totalPharmOnline: _formatNumberWithCommas(sumTpOnline),
        totalPharmTotal: _formatNumberWithCommas(sumTpTotal),
        totalPharmFootfall: _formatInt(sumTpFf),
        grandCash: _formatNumberWithCommas(sumGrandCash),
        grandOnline: _formatNumberWithCommas(sumGrandOnline),
        grandDue: _formatNumberWithCommas(sumGrandDue),
        grandTotal: _formatNumberWithCommas(sumGrandTotal),
        grandFootfall: _formatInt(sumGrandFf),
        cashRcvd: sumCashRcvdStr,
        cashDw: sumCashDwStr,
        cashStatus: sumCashStatusStr,
        bankCredit: sumBankCredStr,
        creditedDw: sumBankDwStr,
        bankStatus: sumBankStatusStr,
      ),
    );

    return rows;
  }

  List<OpAuditTableRowUi> get _auditTableRows => [
    OpAuditTableRowUi(
      dateLabel: '26/11/26',
      // Clinic
      clinicCash: '0',
      clinicOnline: '300',
      clinicDue: '300',
      clinicTotal: '600',
      clinicFootfall: '2',
      // Lab
      labCash: '0',
      labOnline: '6,529',
      labDue: '0',
      labTotal: '6,529',
      labFootfall: '2',
      // Clinic Pharm
      clinicPharmCash: '0',
      clinicPharmOnline: '0',
      clinicPharmDue: '0',
      clinicPharmTotal: '0',
      clinicPharmFootfall: '0',
      // IV Pharm
      ivPharmCash: '0',
      ivPharmOnline: '0',
      ivPharmDue: '0',
      ivPharmTotal: '0',
      ivPharmFootfall: '0',
      // Total Pharm
      totalPharmCash: '0',
      totalPharmOnline: '0',
      totalPharmTotal: '0',
      totalPharmFootfall: '0',
      // Grand Total
      grandCash: '0',
      grandOnline: '6,829',
      grandDue: '300',
      grandTotal: '7,129',
      grandFootfall: '4',
      // Cash Audit
      cashRcvd: '-',
      cashDw: '-',
      cashStatus: '-',
      // Bank Audit
      bankCredit: '-',
      creditedDw: '-',
      bankStatus: '-',
    ),
    const OpAuditTableRowUi(
      dateLabel: 'TOTAL\n(1 row)',
      isSummaryRow: true,
      // Clinic
      clinicCash: '0',
      clinicOnline: '300',
      clinicDue: '300',
      clinicTotal: '600',
      clinicFootfall: '2',
      // Lab
      labCash: '0',
      labOnline: '6,529',
      labDue: '0',
      labTotal: '6,529',
      labFootfall: '2',
      // Clinic Pharm
      clinicPharmCash: '0',
      clinicPharmOnline: '0',
      clinicPharmDue: '0',
      clinicPharmTotal: '0',
      clinicPharmFootfall: '0',
      // IV Pharm
      ivPharmCash: '0',
      ivPharmOnline: '0',
      ivPharmDue: '0',
      ivPharmTotal: '0',
      ivPharmFootfall: '0',
      // Total Pharm
      totalPharmCash: '0',
      totalPharmOnline: '0',
      totalPharmTotal: '0',
      totalPharmFootfall: '0',
      // Grand Total
      grandCash: '0',
      grandOnline: '6,829',
      grandDue: '300',
      grandTotal: '7,129',
      grandFootfall: '4',
      // Cash Audit
      cashRcvd: '-',
      cashDw: '-',
      cashStatus: '-',
      // Bank Audit
      bankCredit: '-',
      creditedDw: '-',
      bankStatus: '-',
    ),
  ];

  void _onPeriodSelected(String period) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime start;
    DateTime end;

    switch (period) {
      case 'All':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year, 12, 31);
        break;
      case 'Today':
        start = today;
        end = today;
        break;
      case 'Yesterday':
        start = today.subtract(const Duration(days: 1));
        end = start;
        break;
      case 'This Week':
        final weekday = today.weekday;
        start = today.subtract(Duration(days: weekday - 1));
        end = today;
        break;
      case 'Last 7 Days':
        start = today.subtract(const Duration(days: 6));
        end = today;
        break;
      case 'This Month':
        start = DateTime(today.year, today.month, 1);
        end = DateTime(today.year, today.month + 1, 0);
        break;
      case 'Last Month':
        start = DateTime(today.year, today.month - 1, 1);
        end = DateTime(today.year, today.month, 0);
        break;
      case 'This Year':
        start = DateTime(today.year, 1, 1);
        end = DateTime(today.year, 12, 31);
        break;
      default:
        start = today;
        end = today;
    }

    setState(() {
      _selectedPeriod = period;
      _fromDate = start;
      _toDate = end;
    });
    _keepFilterVisible(period);
    _loadRevenueAnalytics();
  }

  // Opens the exact "Select Date Range" bottom sheet
  Future<void> _pickDateRange() async {
    final range = await PortalFilterPickers.showDateRange(
      context: context,
      initialStart: _fromDate,
      initialEnd: _toDate,
    );

    if (range != null && mounted) {
      setState(() {
        _fromDate = range.start;
        _toDate = range.end;
        _selectedPeriod = 'All';
      });
      _loadRevenueAnalytics();
    }
  }

  // Opens Month-only picker sheet (showing only months)
  Future<void> _pickMonthOnly() async {
    final currentMonthName = PortalFilterPickers.monthNames[_toDate.month - 1];

    final picked = await PortalFilterPickers.showGrid(
      context: context,
      title: 'Select Month',
      subtitle: 'Pick a month to filter revenue analytics',
      icon: Icons.calendar_month_rounded,
      allLabel: 'All Months',
      items: PortalFilterPickers.monthNames,
      selected: currentMonthName,
      highlightItem: currentMonthName,
    );

    if (picked != null && mounted) {
      if (picked == 'All Months') {
        setState(() {
          _selectedPeriod = 'All';
          _fromDate = DateTime(_toDate.year, 1, 1);
          _toDate = DateTime(_toDate.year, 12, 31);
        });
        _loadRevenueAnalytics();
        return;
      }

      final monthIdx = PortalFilterPickers.monthNames.indexOf(picked);
      if (monthIdx != -1) {
        final monthNum = monthIdx + 1;
        final start = DateTime(_toDate.year, monthNum, 1);
        final lastDay = DateTime(_toDate.year, monthNum + 1, 0).day;
        final end = DateTime(_toDate.year, monthNum, lastDay);
        setState(() {
          _fromDate = start;
          _toDate = end;
          _selectedPeriod = 'This Month';
        });
        _loadRevenueAnalytics();
      }
    }
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day/$month/$year';
  }

  String _formatMonthYear(DateTime d) {
    return '${PortalFilterPickers.monthNames[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isGraph = _currentTab == _AnalyticsTab.showGraph;
    final isSegTarget = _currentTab == _AnalyticsTab.segAndTarget;

    String topTitle = 'Revenue Analytics';
    String topSubtitle = 'OP revenue insights & reports';
    if (isSegTarget) {
      topTitle = 'Set Your Target - FY 2026-27';
      topSubtitle = 'Define monthly revenue targets';
    } else if (isGraph) {
      topTitle = 'Graphical Representation';
      topSubtitle = 'Visual revenue trends';
    }

    return ColoredBox(
      color: OpColors.background,
      child: Column(
        children: [
          OpTopBar(
            title: topTitle,
            subtitle: topSubtitle,
            showBack: _currentTab != _AnalyticsTab.revenueAnalytics,
            onMenuTap: _currentTab != _AnalyticsTab.revenueAnalytics
                ? () => setState(
                    () => _currentTab = _AnalyticsTab.revenueAnalytics)
                : widget.onMenuTap,
          ),
          Expanded(
            child: RefreshIndicator(
              color: PortalColors.brand,
              onRefresh: () async {
                await _loadRevenueAnalytics();
              },
              child: ListView(
                controller: _pageScroll,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                cacheExtent: 180,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                children: [
                  _buildTopTabSwitcher(),
                  const SizedBox(height: 12),
                  if (isSegTarget) ...[
                    OpTargetMatrixWidget(
                      onCancel: () => setState(
                        () => _currentTab = _AnalyticsTab.revenueAnalytics,
                      ),
                      onSave: (savedRows) {
                        OpRevenueTargetsRepository.instance.rows = savedRows;
                        setState(() {
                          _currentTab = _AnalyticsTab.revenueAnalytics;
                        });
                      },
                    ),
                  ] else if (_isLoading) ...[
                    const OpRevenueShimmer(),
                  ] else ...[
                    _buildPeriodFiltersRow(),
                    const SizedBox(height: 10),
                    _buildDateAndMonthRow(),
                    if (_errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFF87171)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: Color(0xFFDC2626), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Error: $_errorMessage',
                                style: portalText(
                                    fontSize: 12,
                                    color: const Color(0xFFDC2626)),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadRevenueAnalytics,
                              child: Text(
                                'Retry',
                                style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFDC2626)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (isGraph) ...[
                      _buildGraphView(),
                    ] else ...[
                      OpRevenueGrandTotalCard(data: _effectiveGrandTotal),
                      const SizedBox(height: 16),
                      _buildDepartmentPerformanceSection(),
                      const SizedBox(height: 16),
                      _buildAuditBreakdownSection(),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // 1. Top Tab Switcher ("Seg & Target" & "Show Graph / Hide Graph")
  // ---------------------------------------------------------
  Widget _buildTopTabSwitcher() {
    final isGraph = _currentTab == _AnalyticsTab.showGraph;
    final isSegTarget = _currentTab == _AnalyticsTab.segAndTarget;

    return Row(
      children: [
        Expanded(
          child: OpRevenueTabButton(
            title: 'Seg & Target',
            icon: Icons.track_changes_rounded,
            isSelected: isSegTarget,
            activeColor: PortalColors.brand,
            inactiveColor: const Color(0xFFF1F5F9),
            activeTextColor: Colors.white,
            inactiveTextColor: const Color(0xFF64748B),
            onTap: () {
              setState(() {
                if (_currentTab == _AnalyticsTab.segAndTarget) {
                  _currentTab = _AnalyticsTab.revenueAnalytics;
                } else {
                  _currentTab = _AnalyticsTab.segAndTarget;
                }
              });
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OpRevenueTabButton(
            title: isGraph ? 'Hide Graph' : 'Show Graph',
            icon: isGraph ? Icons.visibility_off_outlined : Icons.bar_chart_rounded,
            isSelected: isGraph,
            activeColor: PortalColors.brand,
            inactiveColor: const Color(0xFFEEF2FF),
            activeTextColor: Colors.white,
            inactiveTextColor: const Color(0xFF6366F1),
            onTap: () {
              setState(() {
                if (_currentTab == _AnalyticsTab.showGraph) {
                  _currentTab = _AnalyticsTab.revenueAnalytics;
                } else {
                  _currentTab = _AnalyticsTab.showGraph;
                }
              });
            },
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // 2. Period Filter Pills (Exact OP Dashboard Size & Style)
  // ---------------------------------------------------------
  Widget _buildPeriodFiltersRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - (3 * 6)) / 4;

        return SizedBox(
          height: 32,
          child: SingleChildScrollView(
            controller: _filterScroll,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < _periods.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  GestureDetector(
                    key: _periodChipKeys[i],
                    onTap: () => _onPeriodSelected(_periods[i]),
                    child: Container(
                      width: itemWidth,
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _periods[i] == _selectedPeriod
                            ? const Color(0xFF26204A)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _periods[i] == _selectedPeriod
                              ? const Color(0xFF26204A)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _periods[i],
                          maxLines: 1,
                          style: portalText(
                            fontSize: 12,
                            fontWeight: _periods[i] == _selectedPeriod
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: _periods[i] == _selectedPeriod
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

  // ---------------------------------------------------------
  // 3. FROM [ Date ] TO [ Date ] & [ Month ] Bar (Image Exact UI)
  // ---------------------------------------------------------
  Widget _buildDateAndMonthRow() {
    return Row(
      children: [
        // FROM [ 26/11/2026 ] TO [ 26/11/2026 ] Box
        Expanded(
          child: GestureDetector(
            onTap: _pickDateRange,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Text(
                    'FROM',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatDate(_fromDate),
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'TO',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _formatDate(_toDate),
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // [ 🗓️ Nov, 2026 ] Box
        GestureDetector(
          onTap: _pickMonthOnly,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 15,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Text(
                  _formatMonthYear(_toDate),
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // 4. DEPARTMENT PERFORMANCE Section (All cards shown directly)
  // ---------------------------------------------------------
  Widget _buildDepartmentPerformanceSection() {
    final depts = _effectiveDeptItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Single line header with simple icon (4 Departments removed)
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B4B).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.analytics_outlined,
                size: 14,
                color: Color(0xFF1E1B4B),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'DEPARTMENT PERFORMANCE',
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1E293B),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Display all department cards directly
        for (var i = 0; i < depts.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          OpDepartmentPerformanceCard(item: depts[i]),
        ],
      ],
    );
  }

  void _handleRetailPharmacyChanged(
    String rowKey, {
    num? cash,
    num? online,
    num? footfall,
  }) {
    if (_apiResponse == null) return;
    final row = _apiResponse!.rows.cast<OpRevenueAnalyticsRow?>().firstWhere(
          (r) => r?.rowKey == rowKey,
          orElse: () => null,
        );
    if (row == null) return;

    final current = _effectiveRowRetail(row);
    final nextCash = cash ?? current.cash;
    final nextOnline = online ?? (current.online + current.card);
    final nextFf = footfall ?? current.footFall;

    setState(() {
      _retailDrafts[rowKey] = _RetailPharmacyDraft(
        cash: nextCash,
        online: nextOnline,
        footFall: nextFf,
      );
      _invalidateAuditRowsCache();
    });
  }

  Future<void> _handleSaveRetailPharmacy(String rowKey) async {
    if (_apiResponse == null || _savingRetailKeys.contains(rowKey)) return;
    final idx = _apiResponse!.rows.indexWhere((r) => r.rowKey == rowKey);
    if (idx == -1) return;

    final row = _apiResponse!.rows[idx];
    final tp = _effectiveRowRetail(row);
    final tpOnline = tp.online + tp.card;
    final tpTotal = tp.cash + tpOnline;

    final cb = row.categoryBreakdown;
    final cOnline = cb.clinic.online + cb.clinic.card;
    final lOnline = cb.lab.online + cb.lab.card;
    final pOnline = cb.pharmacy.online + cb.pharmacy.card;

    final isRetailZero =
        tp.cash == 0 && tpOnline == 0 && tpTotal == 0 && tp.footFall == 0;
    final wCash = isRetailZero ? 0 : (tp.cash - cb.pharmacy.cash);
    final wOnline = isRetailZero ? 0 : (tpOnline - pOnline);
    final gCash = cb.clinic.cash + cb.lab.cash + cb.pharmacy.cash + wCash;
    final gOnline = cOnline + lOnline + pOnline + wOnline;
    final gDue = cb.clinic.due + cb.lab.due + cb.pharmacy.due;
    final gTotal = gCash + gOnline + gDue;

    final existingBC = row.bankCredit ?? 0;
    final existingCR = row.cashReceived ?? 0;

    final diff = existingBC - gOnline;
    final absDiff = diff.abs();
    String diffStatus = '—';
    if (existingBC > 0 && gTotal > 0) {
      if (absDiff < 0.5) {
        diffStatus = 'MATCHED';
      } else if (diff > 0) {
        diffStatus = 'CREDIT MORE';
      } else {
        diffStatus = 'CREDIT LESS';
      }
    }

    String rowFrom;
    String rowTo;
    if (row.year != null && row.month != null) {
      final y = row.year!.toInt();
      final m = row.month!.toInt();
      rowFrom = _formatApiDate(DateTime(y, m, 1));
      rowTo = _formatApiDate(DateTime(y, m + 1, 0));
    } else {
      rowFrom = row.date;
      rowTo = row.date;
    }

    final empName = AuthSession.currentEmployee?.name.trim();
    final savedBy = (empName != null && empName.isNotEmpty) ? empName : 'Admin';

    setState(() {
      _savingRetailKeys.add(rowKey);
      _invalidateAuditRowsCache();
    });

    try {
      await _remoteDataSource.saveBankCredit(
        fromDate: rowFrom,
        toDate: rowTo,
        rowKey: rowKey,
        bankCredit: existingBC,
        cashReceived: existingCR,
        grandTotal: gTotal,
        creditedDiff: diff,
        diffStatus: diffStatus,
        savedBy: savedBy,
        retailCash: tp.cash,
        retailOnline: tpOnline,
        retailFootFall: tp.footFall,
        retailTotal: tpTotal,
      );

      if (!mounted) return;
      final updatedRows = List<OpRevenueAnalyticsRow>.from(_apiResponse!.rows);
      updatedRows[idx] = row.copyWith(
        retailPharmacy: OpRevenueDepartmentData(
          cash: tp.cash,
          online: tpOnline,
          total: tpTotal,
          footFall: tp.footFall,
        ),
        savedBy: savedBy,
      );
      setState(() {
        _savingRetailKeys.remove(rowKey);
        _retailDrafts.remove(rowKey);
        _apiResponse = _apiResponse!.copyWith(
          rows: updatedRows,
          clearTopRetailPharmacy: true,
        );
        _invalidateAuditRowsCache();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Total Pharmacy saved!',
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savingRetailKeys.remove(rowKey);
        _invalidateAuditRowsCache();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to save: $e',
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ---------------------------------------------------------
  // 5. AUDIT & DEPT BREAKDOWN Section (Mobile Table View Only)
  // ---------------------------------------------------------
  Widget _buildAuditBreakdownSection() {
    final rows = _effectiveAuditTableRows;
    final rowCount = rows.where((r) => !r.isSummaryRow).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F172A),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'AUDIT & DEPT BREAKDOWN',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.table_chart_outlined,
                    size: 11,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$rowCount ${rowCount == 1 ? 'row' : 'rows'} · ${_formatDate(_toDate)}',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        RepaintBoundary(
          child: OpRevenueAuditTable(
            rows: rows,
            onRetailPharmacyChanged: _handleRetailPharmacyChanged,
            onSaveRetailPharmacy: _handleSaveRetailPharmacy,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // 7. Graph View (When "Show Graph" is toggled)
  // ---------------------------------------------------------
  Widget _buildGraphView() {
    final tg = OpRevenueTargetsRepository.instance.getTargetsForRange(
      _fromDate,
      _toDate,
    );
    final gt = _effectiveGrandTotal;
    final cb = _apiResponse?.categoryBreakdown;

    // Clinic: Target
    final cTotal = cb?.clinic.total ?? 0;
    final cTarget = tg.clinicTarget;
    final cProg = cTarget > 0 ? (cTotal / cTarget).clamp(0.0, 1.0) : 0.0;
    final cShortfall = cTarget > 0 ? (cTarget - cTotal) : 0;
    final cPercent = cTarget > 0 ? (cTotal / cTarget * 100).round() : 0;

    // Lab: Target
    final lTotal = cb?.lab.total ?? 0;
    final lTarget = tg.labTarget;
    final lProg = lTarget > 0 ? (lTotal / lTarget).clamp(0.0, 1.0) : 0.0;
    final lShortfall = lTarget > 0 ? (lTarget - lTotal) : 0;
    final lPercent = lTarget > 0 ? (lTotal / lTarget * 100).round() : 0;

    // Clinic Pharmacy: Target
    final cpTotal = cb?.pharmacy.total ?? 0;
    final cpTarget = tg.cpTarget;
    final cpProg = cpTarget > 0 ? (cpTotal / cpTarget).clamp(0.0, 1.0) : 0.0;
    final cpShortfall = cpTarget > 0 ? (cpTarget - cpTotal) : 0;
    final cpPercent = cpTarget > 0 ? (cpTotal / cpTarget * 100).round() : 0;

    // Total Pharmacy: from retailPharmacy in API + live drafts
    final tp = _effectiveTotalPharmacy;
    final tpTotal = tp.total;
    final tpCash = tp.cash;
    final tpOnline = tp.online + tp.card;
    final tpFootfall = tp.footFall;
    final tpTarget = tg.tpTarget;
    final tpProg = tpTarget > 0 ? (tpTotal / tpTarget).clamp(0.0, 1.0) : 0.0;
    final tpShortfall = tpTarget > 0 ? (tpTarget - tpTotal) : 0;
    final tpPercent = tpTarget > 0 ? (tpTotal / tpTarget * 100).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RevenueRingGaugeCard(
          totalRevenue: gt.totalRevenue,
          targetRevenue: gt.revenueTarget,
          shortfallLabel: gt.shortfallPercent == 'No target'
              ? 'No target'
              : (gt.shortfallPercent == 'MATCHED'
                  ? 'Matched'
                  : gt.shortfallPercent),
          clinicProgress: cProg,
          labProgress: lProg,
          pharmProgress: cpProg,
          totalPharmProgress: tpProg,
          clinicPercent: '$cPercent%',
          labPercent: '$lPercent%',
          pharmPercent: '$cpPercent%',
          totalPharmPercent: '$tpPercent%',
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Text(
              'Department Performance',
              style: portalText(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 2.5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '4 units',
                style: portalText(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF4F46E5),
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Achieved vs Target',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        RevenueGraphDeptCard(
          name: 'CLINIC',
          amount: _formatK(cTotal),
          progress: cProg,
          targetLabel: cTarget > 0
              ? '$cPercent% of ${_formatTarget(cTarget)}'
              : 'No target set',
          shortfallLabel:
              cTarget > 0 ? _formatShortfallK(cShortfall) : 'No target set',
          color: const Color(0xFF2563EB),
          cash: _formatK(cb?.clinic.cash ?? 0),
          online: _formatK((cb?.clinic.online ?? 0) + (cb?.clinic.card ?? 0)),
          footfall: (cb?.clinic.footFall ?? 0).toInt().toString(),
        ),
        const SizedBox(height: 8),
        RevenueGraphDeptCard(
          name: 'LAB',
          amount: _formatK(lTotal),
          progress: lProg,
          targetLabel: lTarget > 0
              ? '$lPercent% of ${_formatTarget(lTarget)}'
              : 'No target set',
          shortfallLabel:
              lTarget > 0 ? _formatShortfallK(lShortfall) : 'No target set',
          color: const Color(0xFF9333EA),
          cash: _formatK(cb?.lab.cash ?? 0),
          online: _formatK((cb?.lab.online ?? 0) + (cb?.lab.card ?? 0)),
          footfall: (cb?.lab.footFall ?? 0).toInt().toString(),
        ),
        const SizedBox(height: 8),
        RevenueGraphDeptCard(
          name: 'CLINIC PHARMACY',
          amount: _formatK(cpTotal),
          progress: cpProg,
          targetLabel: cpTarget > 0
              ? '$cpPercent% of ${_formatTarget(cpTarget)}'
              : 'No target set',
          shortfallLabel:
              cpTarget > 0 ? _formatShortfallK(cpShortfall) : 'No target set',
          color: const Color(0xFF10B981),
          cash: _formatK(cb?.pharmacy.cash ?? 0),
          online: _formatK((cb?.pharmacy.online ?? 0) + (cb?.pharmacy.card ?? 0)),
          footfall: (cb?.pharmacy.footFall ?? 0).toInt().toString(),
        ),
        const SizedBox(height: 8),
        RevenueGraphDeptCard(
          name: 'TOTAL PHARMACY',
          amount: _formatK(tpTotal),
          progress: tpProg,
          targetLabel: tpTarget > 0
              ? '$tpPercent% of ${_formatTarget(tpTarget)}'
              : 'No target set',
          shortfallLabel:
              tpTarget > 0 ? _formatShortfallK(tpShortfall) : 'No target set',
          color: const Color(0xFFF59E0B),
          cash: _formatK(tpCash),
          online: _formatK(tpOnline),
          footfall: tpFootfall.toInt().toString(),
        ),
      ],
    );
  }
}

class _RetailPharmacyDraft {
  const _RetailPharmacyDraft({
    required this.cash,
    required this.online,
    required this.footFall,
  });

  final num cash;
  final num online;
  final num footFall;

  num get total => cash + online;
}
