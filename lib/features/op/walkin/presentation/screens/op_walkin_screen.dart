import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
// import 'package:timelay_health/features/op/walkin/presentation/screens/op_inactive_patients_screen.dart';
import 'package:timelay_health/features/op/walkin/presentation/screens/op_register_screen.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_ui.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';
import 'package:timelay_health/features/op/walkin/presentation/utils/op_walkin_export.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_amount_items_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_booking_status_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_invoice_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_patient_actions_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_prescription_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_vitals_sheet.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

class OpWalkinScreen extends StatefulWidget {
  const OpWalkinScreen({super.key, this.onMenuTap});

  final VoidCallback? onMenuTap;

  @override
  State<OpWalkinScreen> createState() => _OpWalkinScreenState();
}

class _CategoryRevenueUi {
  const _CategoryRevenueUi({
    this.total = 0,
    this.cash = 0,
    this.online = 0,
    this.discount = 0,
    this.due = 0,
    this.footFall = 0,
  });

  final int total;
  final int cash;
  final int online;
  final int discount;
  final int due;
  final int footFall;

  static _CategoryRevenueUi fromMap(dynamic raw) {
    if (raw is! Map) return const _CategoryRevenueUi();
    int n(dynamic v) {
      if (v is num) return v.round();
      return int.tryParse('$v') ?? double.tryParse('$v')?.round() ?? 0;
    }

    return _CategoryRevenueUi(
      total: n(raw['total']),
      cash: n(raw['cash']),
      online: n(raw['online']),
      discount: n(raw['discount'] ?? raw['disc'] ?? raw['totalDiscount']),
      due: n(raw['due']),
      footFall: n(raw['footFall'] ?? raw['footfall']),
    );
  }
}

class _CachedWalkinData {
  const _CachedWalkinData({
    required this.patients,
    required this.metrics,
    this.totalPatients,
    this.totalCollected,
    this.totalDiscount,
    this.clinicRevenue,
    this.labRevenue,
    this.pharmacyRevenue,
    this.clinicDetail,
    this.labDetail,
    this.pharmacyDetail,
  });

  final List<OpWalkinPatientUi> patients;
  final List<OpMetricUi> metrics;
  final int? totalPatients;
  final int? totalCollected;
  final int? totalDiscount;
  final int? clinicRevenue;
  final int? labRevenue;
  final int? pharmacyRevenue;
  final _CategoryRevenueUi? clinicDetail;
  final _CategoryRevenueUi? labDetail;
  final _CategoryRevenueUi? pharmacyDetail;
}

class _OpWalkinScreenState extends State<OpWalkinScreen> {
  final _search = TextEditingController();
  final OpWalkinRemoteDataSource _dataSource = OpWalkinRemoteDataSource();

  static const String _dateFilterKey = 'Date';
  static const String _monthFilterKey = 'Month';
  static const String _revenueFilterKey = 'Revenue';

  static const List<String> _revenueLabels = [
    'All Revenue Types',
    'Clinic Only',
    'Lab Only',
    'Pharmacy Only',
  ];

  bool get _isAdmin => AuthSession.currentEmployee?.isAdmin ?? false;

  bool get _isDoctorUser {
    final e = AuthSession.currentEmployee;
    if (e == null || e.isAdmin) return false;
    return e.role.toLowerCase().contains('doctor');
  }

  List<String> get _periodOptions {
    final all = OpWalkinUi.demo.periodFilters;
    if (_isAdmin) return all;
    return all
        .where((e) => e != 'All' && e != 'Last Month' && e != 'This Year')
        .toList();
  }

  List<String> get _extraFilterOptions {
    final all = OpWalkinUi.demo.extraFilters;
    if (_isAdmin) return all;
    return all.where((e) => e != _revenueFilterKey).toList();
  }

  static String _normalizeDoctorName(String n) {
    final cleaned = n
        .toLowerCase()
        .replaceAll(RegExp(r'\bdr\b\.?'), ' ')
        .replaceAll(RegExp(r'[^a-z\s]'), ' ');
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map(
          (w) => w.replaceAllMapped(
            RegExp(r'(.)\1+'),
            (m) => m.group(1)!,
          ).replaceAll('h', '').replaceAll('y', 'i'),
        )
        .toList()
      ..sort();
    return words.join(' ');
  }

  bool _isOwnDoctorBooking(String doctorName) {
    final emp = AuthSession.currentEmployee;
    if (emp == null) return false;
    final a = _normalizeDoctorName(doctorName);
    final b = _normalizeDoctorName(emp.name);
    return a.isNotEmpty && a == b;
  }

  late String _period;
  DateTime? _customFrom;
  DateTime? _customTo;
  String _revenueCategory = 'All';
  String _query = '';
  bool _isLoading = true;
  int _requestId = 0;
  final Map<String, _CachedWalkinData> _periodCache = {};

  List<OpWalkinPatientUi> _allPatients = const [];
  List<OpMetricUi> _metrics = List.of(OpWalkinUi.demo.metrics);
  bool _showOverviewStats = false;

  int? _apiTotalPatients;
  int? _apiTotalCollected;
  int? _apiTotalDiscount;
  int? _apiClinicRevenue;
  int? _apiLabRevenue;
  int? _apiPharmacyRevenue;
  _CategoryRevenueUi _clinicDetail = const _CategoryRevenueUi();
  _CategoryRevenueUi _labDetail = const _CategoryRevenueUi();
  _CategoryRevenueUi _pharmacyDetail = const _CategoryRevenueUi();

  @override
  void initState() {
    super.initState();
    _period = OpWalkinUi.demo.selectedPeriod;
    _search.addListener(() => setState(() => _query = _search.text.trim()));
    _loadBookings();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static int _categoryTotal(Map<String, dynamic>? source, String key) {
    final node = source?[key];
    if (node is Map && node['total'] is num) {
      return (node['total'] as num).round();
    }
    if (node is num) return node.round();
    return 0;
  }

  void _applySummaryData(Map<String, dynamic> res, String cacheKey) {
    if (res['stats'] is! Map<String, dynamic>) return;
    final s = res['stats'] as Map<String, dynamic>;
    final totalPatients = s['totalPatients'] is num
        ? (s['totalPatients'] as num).toInt()
        : _allPatients.length;
    final paid = s['paid'] is num ? (s['paid'] as num).toInt() : 0;
    final partial = s['partial'] is num ? (s['partial'] as num).toInt() : 0;
    final due = s['due'] is num ? (s['due'] as num).toInt() : 0;
    final rev = s['revenueBreakdown'] is Map<String, dynamic>
        ? s['revenueBreakdown'] as Map<String, dynamic>
        : null;
    final cat = res['categoryBreakdown'] is Map<String, dynamic>
        ? res['categoryBreakdown'] as Map<String, dynamic>
        : null;
    // Same source React OP Management uses for revenue cards
    final catRev = res['categoryRevenue'] is Map<String, dynamic>
        ? res['categoryRevenue'] as Map<String, dynamic>
        : null;

    late final int clinicRevenue;
    late final int labRevenue;
    late final int pharmacyRevenue;
    late final int revCollected;

    if (catRev != null) {
      clinicRevenue = _categoryTotal(catRev, 'clinic');
      labRevenue = _categoryTotal(catRev, 'lab');
      pharmacyRevenue = _categoryTotal(catRev, 'pharmacy');
      final grand = catRev['grandTotal'];
      revCollected = grand is num
          ? grand.round()
          : clinicRevenue + labRevenue + pharmacyRevenue;
      _clinicDetail = _CategoryRevenueUi.fromMap(catRev['clinic']);
      _labDetail = _CategoryRevenueUi.fromMap(catRev['lab']);
      _pharmacyDetail = _CategoryRevenueUi.fromMap(catRev['pharmacy']);
    } else {
      // Fallback: use explicit category totals (never derive clinic as residual)
      final clinicRaw = rev?['clinicRevenue'] ?? cat?['clinic']?['total'];
      final labNum = rev?['labRevenue'] ?? cat?['lab']?['total'];
      final pharmNum = rev?['pharmacyRevenue'] ?? cat?['pharmacy']?['total'];
      clinicRevenue = clinicRaw is num ? clinicRaw.round() : 0;
      labRevenue = labNum is num ? labNum.round() : 0;
      pharmacyRevenue = pharmNum is num ? pharmNum.round() : 0;
      final fromParts = clinicRevenue + labRevenue + pharmacyRevenue;
      final fromStats = rev?['totalCollected'] is num
          ? (rev!['totalCollected'] as num).round()
          : (s['totalRevenue'] is num ? (s['totalRevenue'] as num).round() : 0);
      // Prefer sum of categories so Clinic+Lab+Pharmacy always matches Total
      revCollected = fromParts > 0 ? fromParts : fromStats;
      _clinicDetail = _CategoryRevenueUi(
        total: clinicRevenue,
        footFall: totalPatients,
      );
      _labDetail = _CategoryRevenueUi(total: labRevenue);
      _pharmacyDetail = _CategoryRevenueUi(total: pharmacyRevenue);
    }

    _apiTotalCollected = revCollected;
    final statsDisc = s['totalDiscount'];
    _apiTotalDiscount = statsDisc is num
        ? statsDisc.round()
        : int.tryParse('$statsDisc');
    _apiClinicRevenue = clinicRevenue;
    _apiLabRevenue = labRevenue;
    _apiPharmacyRevenue = pharmacyRevenue;
    _apiTotalPatients = totalPatients;

    _metrics = [
      OpMetricUi(
        title: 'TOTAL CLINIC CUSTOMERS',
        value: '$totalPatients',
        accent: const Color(0xFF4F46E5),
        icon: Icons.people_outline_rounded,
        tint: const Color(0xFFEEF2FF),
      ),
      OpMetricUi(
        title: 'PAID',
        value: '$paid',
        subtitle: 'completed payments',
        accent: const Color(0xFF059669),
        icon: Icons.person_outline_rounded,
        tint: const Color(0xFFECFDF5),
      ),
      OpMetricUi(
        title: 'PARTIAL',
        value: '$partial',
        subtitle: 'partially paid',
        accent: const Color(0xFF2563EB),
        icon: Icons.access_time_rounded,
        tint: const Color(0xFFEFF6FF),
      ),
      OpMetricUi(
        title: 'DUE',
        value: '$due',
        subtitle: 'overdue payments',
        accent: const Color(0xFFEA580C),
        icon: Icons.cancel_outlined,
        tint: const Color(0xFFFFF7ED),
      ),
    ];

    _periodCache[cacheKey] = _CachedWalkinData(
      patients: _allPatients,
      metrics: _metrics,
      totalPatients: _apiTotalPatients,
      totalCollected: _apiTotalCollected,
      totalDiscount: _apiTotalDiscount,
      clinicRevenue: _apiClinicRevenue,
      labRevenue: _apiLabRevenue,
      pharmacyRevenue: _apiPharmacyRevenue,
      clinicDetail: _clinicDetail,
      labDetail: _labDetail,
      pharmacyDetail: _pharmacyDetail,
    );

    setState(() {});
  }

  void _applyBookingsData(
    Map<String, dynamic> bookingsResponse,
    String cacheKey,
  ) {
    List<OpWalkinPatientUi> parsedPatients = [];
    if (bookingsResponse['bookings'] is List) {
      final list = bookingsResponse['bookings'] as List;
      int idx = 1;
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          parsedPatients.add(OpWalkinPatientUi.fromJson(item, index: idx++));
        }
      }
    }

    _allPatients = parsedPatients;
    _isLoading = false;

    // Fill per-category Disc from bookings when summary API has no category discount.
    if (_clinicDetail.discount == 0 &&
        _labDetail.discount == 0 &&
        _pharmacyDetail.discount == 0) {
      var cDisc = 0.0, lDisc = 0.0, pDisc = 0.0;
      for (final p in parsedPatients) {
        final d = OpWalkinPatientUi.categoryDiscountAmounts(p.bookingData);
        cDisc += d.$1;
        lDisc += d.$2;
        pDisc += d.$3;
      }
      _clinicDetail = _CategoryRevenueUi(
        total: _clinicDetail.total,
        cash: _clinicDetail.cash,
        online: _clinicDetail.online,
        discount: cDisc.round(),
        due: _clinicDetail.due,
        footFall: _clinicDetail.footFall,
      );
      _labDetail = _CategoryRevenueUi(
        total: _labDetail.total,
        cash: _labDetail.cash,
        online: _labDetail.online,
        discount: lDisc.round(),
        due: _labDetail.due,
        footFall: _labDetail.footFall,
      );
      _pharmacyDetail = _CategoryRevenueUi(
        total: _pharmacyDetail.total,
        cash: _pharmacyDetail.cash,
        online: _pharmacyDetail.online,
        discount: pDisc.round(),
        due: _pharmacyDetail.due,
        footFall: _pharmacyDetail.footFall,
      );
      final sumDisc = (cDisc + lDisc + pDisc).round();
      if ((_apiTotalDiscount ?? 0) <= 0 && sumDisc > 0) {
        _apiTotalDiscount = sumDisc;
      }
    }

    _periodCache[cacheKey] = _CachedWalkinData(
      patients: _allPatients,
      metrics: _metrics,
      totalPatients: _apiTotalPatients,
      totalCollected: _apiTotalCollected,
      totalDiscount: _apiTotalDiscount,
      clinicRevenue: _apiClinicRevenue,
      labRevenue: _apiLabRevenue,
      pharmacyRevenue: _apiPharmacyRevenue,
      clinicDetail: _clinicDetail,
      labDetail: _labDetail,
      pharmacyDetail: _pharmacyDetail,
    );

    setState(() {});
  }

  bool get _hasCustomRange =>
      (_period == _dateFilterKey || _period == _monthFilterKey) &&
      _customFrom != null &&
      _customTo != null;

  (String?, String?) _resolveDateRange() {
    if (_hasCustomRange) {
      return (
        PortalFilterPickers.ymd(_customFrom!),
        PortalFilterPickers.ymd(_customTo!),
      );
    }
    return OpWalkinDateRange.forPeriod(_period);
  }

  Future<void> _pickCustomDateRange() async {
    final range = await PortalFilterPickers.showDateRange(
      context: context,
      initialStart: _period == _dateFilterKey ? _customFrom : null,
      initialEnd: _period == _dateFilterKey ? _customTo : null,
      lockToCurrentMonth: true,
    );
    if (!mounted || range == null) return;
    setState(() {
      _period = _dateFilterKey;
      _customFrom = range.start;
      _customTo = range.end;
    });
    await _loadBookings();
  }

  Future<void> _pickMonthFilter() async {
    final now = DateTime.now();
    final selectedName = _period == _monthFilterKey && _customFrom != null
        ? PortalFilterPickers.monthNames[_customFrom!.month - 1]
        : PortalFilterPickers.monthNames[now.month - 1];

    final picked = await PortalFilterPickers.showGrid(
      context: context,
      title: 'Select Month',
      subtitle: 'Pick a month to filter walk-in patients',
      icon: Icons.calendar_month_rounded,
      allLabel: 'All Months',
      items: PortalFilterPickers.monthNames,
      selected: selectedName,
      highlightItem: PortalFilterPickers.monthNames[now.month - 1],
    );
    if (!mounted || picked == null) return;

    if (picked == 'All Months') {
      setState(() {
        _period = 'All';
        _customFrom = null;
        _customTo = null;
      });
      await _loadBookings();
      return;
    }

    final monthIndex = PortalFilterPickers.monthNames.indexOf(picked);
    if (monthIndex < 0) return;
    final month = monthIndex + 1;
    final year = now.year;
    setState(() {
      _period = _monthFilterKey;
      _customFrom = DateTime(year, month, 1);
      _customTo = DateTime(year, month + 1, 0);
    });
    await _loadBookings();
  }

  void _clearCustomFilter() {
    setState(() {
      _period = 'Today';
      _customFrom = null;
      _customTo = null;
    });
    _loadBookings();
  }

  String _dateChipLabel() {
    if (_period != _dateFilterKey ||
        _customFrom == null ||
        _customTo == null) {
      return _dateFilterKey;
    }
    return '${PortalFilterPickers.chipDate(_customFrom!)}-${PortalFilterPickers.chipDate(_customTo!)}';
  }

  String _monthChipLabel() {
    if (_period != _monthFilterKey || _customFrom == null) {
      return _monthFilterKey;
    }
    return PortalFilterPickers.monthAbbr(_customFrom!.month);
  }

  String get _revenueApiValue {
    switch (_revenueCategory) {
      case 'Clinic Only':
        return 'clinic';
      case 'Lab Only':
        return 'lab';
      case 'Pharmacy Only':
        return 'pharmacy';
      default:
        return 'All';
    }
  }

  String _revenueChipLabel() {
    if (_revenueCategory == 'All' ||
        _revenueCategory == 'All Revenue Types') {
      return _revenueFilterKey;
    }
    return _revenueCategory;
  }

  bool get _hasRevenueFilter {
    final v = _revenueApiValue;
    return v != 'All';
  }

  Future<void> _pickPeriodFilter() async {
    final options = _periodOptions;
    final current = options.contains(_period) ? _period : 'Today';
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Time Period',
      subtitle: 'Filter walk-in bookings by period',
      icon: Icons.schedule_rounded,
      items: options,
      selected: current,
    );
    if (!mounted || picked == null) return;
    if (_period == picked && !_isLoading) return;
    setState(() {
      _period = picked;
      _customFrom = null;
      _customTo = null;
    });
    await _loadBookings();
  }

  Future<void> _pickRevenueFilter() async {
    final selectedLabel = _revenueCategory == 'All'
        ? 'All Revenue Types'
        : _revenueCategory;
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Revenue Type',
      subtitle: 'Filter bookings by revenue category',
      icon: Icons.account_balance_wallet_rounded,
      items: _revenueLabels,
      selected: selectedLabel,
      dotColorBuilder: (item) {
        switch (item) {
          case 'Clinic Only':
            return const Color(0xFF2563EB);
          case 'Lab Only':
            return const Color(0xFF7C3AED);
          case 'Pharmacy Only':
            return const Color(0xFF059669);
          default:
            return const Color(0xFF64748B);
        }
      },
    );
    if (!mounted || picked == null) return;
    setState(() {
      _revenueCategory =
          picked == 'All Revenue Types' ? 'All' : picked;
    });
    await _loadBookings();
  }

  void _clearRevenueFilter() {
    if (!_hasRevenueFilter) return;
    setState(() => _revenueCategory = 'All');
    _loadBookings();
  }

  Future<void> _loadBookings({bool isRefresh = false}) async {
    final currentPeriod = _period;
    final currentReqId = ++_requestId;
    final (from, to) = _resolveDateRange();
    final revenue = _revenueApiValue;
    final cacheKey =
        '$currentPeriod|${from ?? 'all'}|${to ?? 'all'}|$revenue';

    if (!isRefresh && _periodCache.containsKey(cacheKey)) {
      final cached = _periodCache[cacheKey]!;
      setState(() {
        _allPatients = cached.patients;
        _metrics = cached.metrics;
        _apiTotalPatients = cached.totalPatients;
        _apiTotalCollected = cached.totalCollected;
        _apiTotalDiscount = cached.totalDiscount;
        _apiClinicRevenue = cached.clinicRevenue;
        _apiLabRevenue = cached.labRevenue;
        _apiPharmacyRevenue = cached.pharmacyRevenue;
        _clinicDetail = cached.clinicDetail ?? const _CategoryRevenueUi();
        _labDetail = cached.labDetail ?? const _CategoryRevenueUi();
        _pharmacyDetail =
            cached.pharmacyDetail ?? const _CategoryRevenueUi();
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      final summaryRes = await _dataSource.getAllBookings(
        apptFrom: from,
        apptTo: to,
        revenueCategory: revenue,
        summary: true,
      );
      if (!mounted || currentReqId != _requestId) return;
      _applySummaryData(summaryRes, cacheKey);
    } catch (_) {}

    try {
      final bookingsRes = await _dataSource.getAllBookings(
        apptFrom: from,
        apptTo: to,
        revenueCategory: revenue,
        summary: false,
      );
      if (!mounted || currentReqId != _requestId) return;
      _applyBookingsData(bookingsRes, cacheKey);
    } catch (_) {
      if (mounted && currentReqId == _requestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  static String _formatCurrency(int val) {
    if (val == 0) return '0';
    final s = val.toString();
    final len = s.length;
    if (len <= 3) return s;
    final last3 = s.substring(len - 3);
    var rest = s.substring(0, len - 3);
    final buffer = StringBuffer();
    while (rest.length > 2) {
      buffer.write(',${rest.substring(rest.length - 2)}');
      rest = rest.substring(0, rest.length - 2);
    }
    return '$rest$buffer,$last3';
  }

  Future<void> _openRegister() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: const Color(0xFFF6F8FC),
          body: PortalSafeArea(
            bottom: false,
            statusBarColor: Colors.white,
            child: OpRegisterScreen(
              onMenuTap: () => Navigator.of(ctx).pop(false),
            ),
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      await _loadBookings(isRefresh: true);
    }
  }

  // void _openInactivePatients() {
  //   Navigator.of(context).push(
  //     MaterialPageRoute<void>(
  //       builder: (ctx) => OpInactivePatientsScreen(onMenuTap: widget.onMenuTap),
  //     ),
  //   );
  // }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: portalText(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportCsv() async {
    final rows = _filtered();
    if (rows.isEmpty) {
      _snack('No records to export');
      return;
    }
    final action = await OpWalkinExport.showActionSheet(context);
    if (action == null || !mounted) return;
    try {
      final path = await OpWalkinExport.export(
        patients: rows,
        action: action,
      );
      if (!mounted) return;
      if (action == OpCsvAction.share) {
        _snack('OP Patient Records CSV shared');
      } else {
        _snack(
          path == null || path.isEmpty
              ? 'OP Patient Records CSV downloaded'
              : 'Saved: ${path.split('/').last}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to export: $e');
    }
  }

  List<OpWalkinPatientUi> _filtered() {
    var list = _allPatients;
    if (_isDoctorUser) {
      list = list.where((p) => _isOwnDoctorBooking(p.doctor)).toList();
    }
    if (_query.isEmpty) return list;
    final q = _query.toLowerCase();
    return list
        .where(
          (p) =>
              p.name.toLowerCase().contains(q) ||
              p.pid.toLowerCase().contains(q) ||
              p.phone.contains(q) ||
              p.doctor.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final patients = _filtered();
    final isDoctor = _isDoctorUser;

    return ColoredBox(
      color: const Color(0xFFF6F8FC),
      child: Column(
        children: [
          _WalkinTopBar(onMenuTap: widget.onMenuTap),
          Expanded(
            child: RefreshIndicator(
              color: OpColors.primary,
              onRefresh: () => _loadBookings(isRefresh: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 14),
                        _WalkinSearchFiltersBar(
                          controller: _search,
                          periodOptions: _periodOptions,
                          extraFilters: _extraFilterOptions,
                          selected: _period,
                          dateLabel: _dateChipLabel(),
                          monthLabel: _monthChipLabel(),
                          revenueLabel: _revenueChipLabel(),
                          hasCustomRange: _hasCustomRange,
                          hasRevenueFilter: _hasRevenueFilter,
                          showOverviewStats: _showOverviewStats,
                          onToggleOverviewStats: () {
                            setState(
                              () => _showOverviewStats = !_showOverviewStats,
                            );
                          },
                          onClearCustom: _clearCustomFilter,
                          onClearRevenue: _clearRevenueFilter,
                          // onInactiveTap: _openInactivePatients,
                          onAddPatientTap: _openRegister,
                          onExportTap: _exportCsv,
                          onPickPeriod: _pickPeriodFilter,
                          onSelected: (value) async {
                            if (value == _revenueFilterKey) {
                              if (!_isAdmin) return;
                              await _pickRevenueFilter();
                              return;
                            }
                            if (value == _dateFilterKey) {
                              await _pickCustomDateRange();
                              return;
                            }
                            if (value == _monthFilterKey) {
                              await _pickMonthFilter();
                              return;
                            }
                          },
                        ),
                        if (_isLoading) ...[
                          const SizedBox(height: 14),
                          const OpWalkinShimmer(),
                        ] else ...[
                          const SizedBox(height: 14),
                          _RevenueSummary(
                            totalPatientsOverride: _apiTotalPatients,
                            totalOverride: isDoctor
                                ? _clinicDetail.total
                                : _apiTotalCollected,
                            totalDiscountOverride:
                                isDoctor ? null : _apiTotalDiscount,
                            clinic: _clinicDetail,
                            lab: _labDetail,
                            pharmacy: _pharmacyDetail,
                            clinicOnly: isDoctor,
                          ),
                          if (_showOverviewStats) ...[
                            const SizedBox(height: 16),
                            _WalkinStatsGrid(metrics: _metrics),
                          ],
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.list_alt_rounded,
                                  size: 18,
                                  color: OpColors.primary,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'Customer Queue',
                                  style: portalText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: OpColors.heading,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            '${patients.length}',
                                            maxLines: 1,
                                            softWrap: false,
                                            style: portalText(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF64748B),
                                              height: 1.2,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        ' patients',
                                        style: portalText(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF64748B),
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!_isLoading)
                    if (patients.isEmpty)
                      SliverToBoxAdapter(
                        child: _EmptyWalkinState(
                          hasSearch: _query.isNotEmpty,
                          onClearSearch: () => _search.clear(),
                          onAddPatient: _openRegister,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
                        sliver: SliverList.separated(
                          itemCount: patients.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => _WalkinPatientCard(
                            patient: patients[i],
                            clinicOnly: isDoctor,
                            onPatientUpdated: (updated) {
                              final idx = _allPatients.indexWhere(
                                (x) =>
                                    (updated.bookingId.isNotEmpty &&
                                        x.bookingId == updated.bookingId) ||
                                    (updated.bookingId.isEmpty &&
                                        x.index == updated.index),
                              );
                              if (idx < 0) return;
                              setState(() {
                                if (!updated.isActive) {
                                  _allPatients = List.of(_allPatients)
                                    ..removeAt(idx);
                                } else {
                                  _allPatients = List.of(_allPatients)
                                    ..[idx] = updated;
                                }
                              });
                            },
                          ),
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
}

class _WalkinTopBar extends StatelessWidget {
  const _WalkinTopBar({this.onMenuTap});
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
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OpColors.primaryTint,
                borderRadius: BorderRadius.circular(11),
              ),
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
                  'Walk-in OP',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  'Patient walk-in registrations',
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

class _WalkinSearchFiltersBar extends StatelessWidget {
  const _WalkinSearchFiltersBar({
    required this.controller,
    required this.periodOptions,
    required this.extraFilters,
    required this.selected,
    required this.dateLabel,
    required this.monthLabel,
    required this.revenueLabel,
    required this.hasCustomRange,
    required this.hasRevenueFilter,
    required this.showOverviewStats,
    required this.onToggleOverviewStats,
    required this.onClearCustom,
    required this.onClearRevenue,
    required this.onPickPeriod,
    required this.onSelected,
    // this.onInactiveTap,
    this.onAddPatientTap,
    this.onExportTap,
  });

  final TextEditingController controller;
  final List<String> periodOptions;
  final List<String> extraFilters;
  final String selected;
  final String dateLabel;
  final String monthLabel;
  final String revenueLabel;
  final bool hasCustomRange;
  final bool hasRevenueFilter;
  final bool showOverviewStats;
  final VoidCallback onToggleOverviewStats;
  final VoidCallback onClearCustom;
  final VoidCallback onClearRevenue;
  final VoidCallback onPickPeriod;
  final ValueChanged<String> onSelected;
  // final VoidCallback? onInactiveTap;
  final VoidCallback? onAddPatientTap;
  final VoidCallback? onExportTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Inactive Customers (commented)
          // Row(
          //   children: [
          //     Expanded(
          //       child: _WalkinHeaderAction(
          //         onTap: onInactiveTap,
          //         label: 'Inactive Customers',
          //         icon: Icons.person_off_rounded,
          //         filled: false,
          //       ),
          //     ),
          //     const SizedBox(width: 10),
          //     Expanded(
          //       child: _WalkinHeaderAction(
          //         onTap: onAddPatientTap,
          //         label: 'Add Customer',
          //         icon: Icons.person_add_alt_1_rounded,
          //         filled: true,
          //       ),
          //     ),
          //   ],
          // ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: OpColors.primary.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onAddPatientTap,
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: OpColors.primary,
                    borderRadius: BorderRadius.circular(16),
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
                              'Add Customer',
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
                                color: OpColors.primary,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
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
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          style:
                              portalText(fontSize: 12, color: OpColors.heading),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            hintText: 'Search Name, Phone, PID...',
                            hintStyle: portalText(
                              fontSize: 12,
                              color: const Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Export CSV',
                waitDuration: const Duration(milliseconds: 250),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onExportTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF0F766E).withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Icon(
                        Icons.download_rounded,
                        size: 20,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - (3 * 6)) / 4;
              final periodSelected = periodOptions.contains(selected);
              final periodLabel = periodSelected ? selected : 'Period';
              return SizedBox(
                height: 32,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onPickPeriod,
                        child: Container(
                          constraints: BoxConstraints(minWidth: itemWidth),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: periodSelected
                                ? const Color(0xFF26204A)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: periodSelected
                                  ? const Color(0xFF26204A)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: periodSelected
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                periodLabel,
                                style: portalText(
                                  fontSize: 11.5,
                                  fontWeight: periodSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: periodSelected
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: periodSelected
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final option in extraFilters) ...[
                        const SizedBox(width: 6),
                        Builder(
                          builder: (_) {
                            final isDate = option == 'Date';
                            final isMonth = option == 'Month';
                            final isRevenue = option == 'Revenue';
                            final isSelected = isRevenue
                                ? hasRevenueFilter
                                : selected == option;
                            final showClear = isRevenue
                                ? hasRevenueFilter
                                : (isSelected &&
                                    (isDate || isMonth) &&
                                    hasCustomRange);
                            final label = isDate
                                ? dateLabel
                                : (isMonth
                                    ? monthLabel
                                    : (isRevenue ? revenueLabel : option));
                            return GestureDetector(
                              onTap: () => onSelected(option),
                              child: Container(
                                constraints:
                                    BoxConstraints(minWidth: itemWidth),
                                padding: EdgeInsets.only(
                                  left: 12,
                                  right: showClear ? 8 : 12,
                                ),
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF26204A)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF26204A)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isDate
                                          ? Icons.date_range_rounded
                                          : (isMonth
                                              ? Icons.calendar_month_rounded
                                              : Icons
                                                  .account_balance_wallet_outlined),
                                      size: 13,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      label,
                                      style: portalText(
                                        fontSize: 11.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    if (showClear) ...[
                                      const SizedBox(width: 4),
                                      GestureDetector(
                                        onTap: isRevenue
                                            ? onClearRevenue
                                            : onClearCustom,
                                        behavior: HitTestBehavior.opaque,
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ] else ...[
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF64748B),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: onToggleOverviewStats,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: showOverviewStats
                                ? const Color(0xFF26204A)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: showOverviewStats
                                  ? const Color(0xFF26204A)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                showOverviewStats
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 13,
                                color: showOverviewStats
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                showOverviewStats ? 'Hide' : 'Show',
                                style: portalText(
                                  fontSize: 11.5,
                                  fontWeight: showOverviewStats
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: showOverviewStats
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RevenueSummary extends StatelessWidget {
  const _RevenueSummary({
    required this.clinic,
    required this.lab,
    required this.pharmacy,
    this.totalPatientsOverride,
    this.totalOverride,
    this.totalDiscountOverride,
    this.clinicOnly = false,
  });

  final _CategoryRevenueUi clinic;
  final _CategoryRevenueUi lab;
  final _CategoryRevenueUi pharmacy;
  final int? totalPatientsOverride;
  final int? totalOverride;
  final int? totalDiscountOverride;
  final bool clinicOnly;

  static const _ink = Color(0xFFF8FAFC);
  static const _muted = Color(0xFFC7C5DA);
  static const _cash = Color(0xFF86EFAC);
  static const _online = Color(0xFF38BDF8);
  static const _disc = Color(0xFFFBBF24);
  static const _due = Color(0xFFF87171);
  static const _clinic = Color(0xFF60A5FA);
  static const _lab = Color(0xFFA78BFA);
  static const _pharmacy = Color(0xFF6EE7B7);
  static const _border = Color(0x1AFFFFFF);
  static const _borderStrong = Color(0x26FFFFFF);

  String _rupee(int v) => '₹${_OpWalkinScreenState._formatCurrency(v)}';

  Color _amt(Color base, int value) =>
      value == 0 ? base.withValues(alpha: 0.55) : base;

  @override
  Widget build(BuildContext context) {
    final total = totalOverride ??
        (clinicOnly
            ? clinic.total
            : (clinic.total + lab.total + pharmacy.total));
    final totalCash =
        clinicOnly ? clinic.cash : (clinic.cash + lab.cash + pharmacy.cash);
    final totalOnline = clinicOnly
        ? clinic.online
        : (clinic.online + lab.online + pharmacy.online);
    final fromCats = clinicOnly
        ? clinic.discount
        : (clinic.discount + lab.discount + pharmacy.discount);
    final totalDiscount = (totalDiscountOverride != null &&
            totalDiscountOverride! > 0)
        ? totalDiscountOverride!
        : fromCats;
    final totalDue =
        clinicOnly ? clinic.due : (clinic.due + lab.due + pharmacy.due);
    final grandFootFall = clinicOnly
        ? clinic.footFall
        : (clinic.footFall + lab.footFall + pharmacy.footFall);
    final footfall =
        grandFootFall > 0 ? grandFootFall : (totalPatientsOverride ?? 0);

    final rows = <({
      String label,
      Color accent,
      _CategoryRevenueUi data,
      bool alt,
    })>[
      (label: 'Clinic', accent: _clinic, data: clinic, alt: false),
      if (!clinicOnly) ...[
        (label: 'Lab', accent: _lab, data: lab, alt: true),
        (label: 'Pharmacy', accent: _pharmacy, data: pharmacy, alt: false),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF26204A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x26FFFFFF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x73000000),
              blurRadius: 32,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'TOTAL COLLECTED',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _rupee(total),
                  style: portalText(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                    height: 1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: _pharmacy,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Footfall: $footfall',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _ink.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(height: 1, color: _border),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _tableHeader(),
                  for (final r in rows)
                    _tableRow(
                      label: r.label,
                      accent: r.accent,
                      data: r.data,
                      alt: r.alt,
                    ),
                  _tableFooter(
                    footfall: footfall,
                    cash: totalCash,
                    online: totalOnline,
                    discount: totalDiscount,
                    due: totalDue,
                    total: total,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vSep() =>
      Container(width: 1, color: _border, margin: const EdgeInsets.symmetric(vertical: 1));

  Widget _cell(
    String text, {
    required Color color,
    FontWeight weight = FontWeight.w600,
    TextAlign align = TextAlign.right,
    int flex = 3,
    double fontSize = 13,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 4),
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: padding,
        alignment: align == TextAlign.left
            ? Alignment.centerLeft
            : align == TextAlign.center
                ? Alignment.center
                : Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align == TextAlign.left
              ? Alignment.centerLeft
              : align == TextAlign.center
                  ? Alignment.center
                  : Alignment.centerRight,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            textAlign: align,
            style: portalText(
              fontSize: fontSize,
              fontWeight: weight,
              color: color,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _tableHeader() {
    Widget h(
      String t, {
      Color color = _muted,
      TextAlign align = TextAlign.right,
      int flex = 3,
      EdgeInsetsGeometry? padding,
    }) =>
        _cell(
          t,
          color: color,
          weight: FontWeight.w600,
          align: align,
          flex: flex,
          fontSize: 12,
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 4),
        );

    return Container(
      color: Colors.white.withValues(alpha: 0.05),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            h('DEPT',
                align: TextAlign.left,
                flex: 5,
                padding: const EdgeInsets.only(left: 8, right: 4)),
            _vSep(),
            h('FF', align: TextAlign.center, flex: 2),
            _vSep(),
            h('CASH', color: _cash, flex: 4),
            _vSep(),
            h('ONLINE', color: _online, flex: 5),
            _vSep(),
            h('DISC', color: _disc, flex: 4),
            _vSep(),
            h('DUE', color: _due, flex: 4),
            _vSep(),
            h('TOTAL',
                color: _ink,
                flex: 5,
                padding: const EdgeInsets.only(left: 4, right: 8)),
          ],
        ),
      ),
    );
  }

  Widget _tableRow({
    required String label,
    required Color accent,
    required _CategoryRevenueUi data,
    required bool alt,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: alt ? Colors.white.withValues(alpha: 0.02) : null,
        border: const Border(top: BorderSide(color: _border)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: portalText(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: accent,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _vSep(),
            _cell('${data.footFall}',
                color: _muted, align: TextAlign.center, flex: 2),
            _vSep(),
            _cell(_rupee(data.cash),
                color: _amt(_cash, data.cash),
                weight: data.cash == 0 ? FontWeight.w600 : FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(data.online),
                color: _amt(_online, data.online),
                weight: data.online == 0 ? FontWeight.w600 : FontWeight.w700,
                flex: 5),
            _vSep(),
            _cell(_rupee(data.discount),
                color: _amt(_disc, data.discount),
                weight: data.discount == 0 ? FontWeight.w600 : FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(data.due),
                color: _amt(_due, data.due),
                weight: data.due == 0 ? FontWeight.w600 : FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(data.total),
                color: _ink,
                weight: FontWeight.w700,
                flex: 5,
                padding: const EdgeInsets.only(left: 4, right: 8)),
          ],
        ),
      ),
    );
  }

  Widget _tableFooter({
    required int footfall,
    required int cash,
    required int online,
    required int discount,
    required int due,
    required int total,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        color: Color(0x0FFFFFFF),
        border: Border(top: BorderSide(color: _borderStrong, width: 1)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cell('Total',
                color: _ink,
                weight: FontWeight.w700,
                align: TextAlign.left,
                flex: 5,
                padding: const EdgeInsets.only(left: 8, right: 4)),
            _vSep(),
            _cell('$footfall',
                color: _ink.withValues(alpha: 0.9),
                weight: FontWeight.w700,
                align: TextAlign.center,
                flex: 2),
            _vSep(),
            _cell(_rupee(cash),
                color: cash == 0
                    ? _cash.withValues(alpha: 0.65)
                    : _cash,
                weight: FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(online),
                color: _online,
                weight: FontWeight.w700,
                flex: 5),
            _vSep(),
            _cell(_rupee(discount),
                color: discount == 0
                    ? _disc.withValues(alpha: 0.65)
                    : _disc,
                weight: FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(due),
                color: due == 0 ? _due.withValues(alpha: 0.65) : _due,
                weight: FontWeight.w700,
                flex: 4),
            _vSep(),
            _cell(_rupee(total),
                color: _ink,
                weight: FontWeight.w700,
                flex: 5,
                padding: const EdgeInsets.only(left: 4, right: 8)),
          ],
        ),
      ),
    );
  }
}

// class _WalkinHeaderAction extends StatelessWidget {
//   const _WalkinHeaderAction({
//     required this.onTap,
//     required this.label,
//     required this.icon,
//     required this.filled,
//   });
//
//   final VoidCallback? onTap;
//   final String label;
//   final IconData icon;
//   final bool filled;
//
//   @override
//   Widget build(BuildContext context) {
//     final fg = filled ? Colors.white : OpColors.primary;
//     return Material(
//       color: filled ? OpColors.primary : Colors.white,
//       elevation: 0,
//       shadowColor: Colors.transparent,
//       borderRadius: BorderRadius.circular(14),
//       clipBehavior: Clip.antiAlias,
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(14),
//         child: Container(
//           height: 46,
//           alignment: Alignment.center,
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(14),
//             border: filled
//                 ? null
//                 : Border.all(color: const Color(0xFFE2E8F0)),
//           ),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(icon, size: 17, color: fg),
//               const SizedBox(width: 8),
//               Flexible(
//                 child: Text(
//                   label,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: portalText(
//                     fontSize: 13,
//                     fontWeight: FontWeight.w800,
//                     color: fg,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

class _WalkinStatsGrid extends StatelessWidget {
  const _WalkinStatsGrid({required this.metrics});

  final List<OpMetricUi> metrics;

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) return const SizedBox.shrink();
    final cards = metrics.take(4).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.trending_up_rounded,
                size: 15,
                color: OpColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'OVERVIEW STATS',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(child: _CompactStatCard(data: cards[i])),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactStatCard extends StatelessWidget {
  const _CompactStatCard({required this.data});

  final OpMetricUi data;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            data.tint.withValues(alpha: 0.4),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: data.accent.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: data.accent.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: data.tint,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: data.accent.withValues(alpha: 0.14),
                ),
              ),
              child: Icon(data.icon, size: 9, color: data.accent),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            data.title,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.visible,
            style: portalText(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              height: 1.15,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              maxLines: 1,
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
                height: 1.05,
                color: data.accent,
              ),
            ),
          ),
          const Spacer(),
          if (data.activeLabel != null) ...[
            Text(
              data.activeLabel!,
              softWrap: true,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 7,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: const Color(0xFF059669),
              ),
            ),
            if (data.inactiveLabel != null)
              Text(
                data.inactiveLabel!,
                softWrap: true,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: const Color(0xFFDC2626),
                ),
              ),
          ] else if (data.subtitle.isNotEmpty)
            Text(
              data.subtitle,
              softWrap: true,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 7,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: const Color(0xFF94A3B8),
              ),
            )
          else
            const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _EmptyWalkinState extends StatelessWidget {
  const _EmptyWalkinState({
    required this.hasSearch,
    required this.onClearSearch,
    required this.onAddPatient,
  });

  final bool hasSearch;
  final VoidCallback onClearSearch;
  final VoidCallback onAddPatient;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 28),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: OpColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080F172A),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: OpColors.primaryTint,
                shape: BoxShape.circle,
                border: Border.all(
                  color: OpColors.primary.withValues(alpha: 0.14),
                ),
              ),
              child: Icon(
                hasSearch
                    ? Icons.search_off_rounded
                    : Icons.people_outline_rounded,
                size: 26,
                color: OpColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hasSearch
                  ? 'No matching patients found'
                  : 'No walk-in patients yet',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: OpColors.heading,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              hasSearch
                  ? 'Try searching with a different name, phone number, or PID.'
                  : 'Walk-in customer registrations for this period will appear here.',
              textAlign: TextAlign.center,
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: OpColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            if (hasSearch)
              OutlinedButton.icon(
                onPressed: onClearSearch,
                icon: const Icon(Icons.close_rounded, size: 16),
                label: Text(
                  'Clear Search',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: OpColors.primary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: OpColors.primary,
                  side: const BorderSide(color: OpColors.primary),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: onAddPatient,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                label: Text(
                  'Add Customer',
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OpColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WalkinPatientCard extends StatelessWidget {
  const _WalkinPatientCard({
    required this.patient,
    this.onPatientUpdated,
    this.clinicOnly = false,
  });

  final OpWalkinPatientUi patient;
  final ValueChanged<OpWalkinPatientUi>? onPatientUpdated;
  final bool clinicOnly;

  void _copyPhone(BuildContext context) {
    Clipboard.setData(ClipboardData(text: patient.phone));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Phone copied',
          style: portalText(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = patient;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: OpColors.border),
        boxShadow: [
          BoxShadow(
            color: OpColors.primary.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: OpColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  p.initial,
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: OpColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: OpColors.heading,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.age}y · ${p.gender.isNotEmpty ? p.gender[0].toUpperCase() : ''}',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: OpColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_rounded,
                          size: 12,
                          color: OpColors.muted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          p.phone,
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: OpColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () => _copyPhone(context),
                          child: const Icon(
                            Icons.copy_rounded,
                            size: 12,
                            color: OpColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _BookingStatusPill(
                    status: p.status,
                    compact: true,
                    onTap: () async {
                      final updated = await showOpBookingStatusSheet(
                        context: context,
                        patient: p,
                      );
                      if (updated != null) onPatientUpdated?.call(updated);
                    },
                  ),
                  const SizedBox(height: 3),
                  _WalkinTypePill(rType: p.rType, compact: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(height: 1, color: Color(0xFFEEF0F7)),
          const SizedBox(height: 7),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  size: 13,
                  color: OpColors.muted,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CONSULTING DOCTOR',
                      style: portalText(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: OpColors.muted,
                        letterSpacing: 0.4,
                      ),
                    ),
                    Text(
                      p.doctor.isEmpty ||
                              p.doctor == 'N/A' ||
                              p.doctor.contains('Direct Lab')
                          ? 'N/A'
                          : p.doctor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: OpColors.heading,
                      ),
                    ),
                  ],
                ),
              ),
              if (p.visitDate.isNotEmpty && p.visitDate != 'N/A') ...[
                const SizedBox(width: 6),
                Text(
                  p.visitDate,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          const Divider(height: 1, color: Color(0xFFEEF0F7)),
          const SizedBox(height: 7),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F6FC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ServiceChip(
                        prefix: 'Clinic',
                        value: p.clinic,
                        color: OpColors.blue,
                        onAdd: () async {
                          final updated = await showOpAmountItemsSheet(
                            context: context,
                            patient: p,
                            kind: OpAmountItemKind.clinic,
                          );
                          if (updated != null) onPatientUpdated?.call(updated);
                        },
                      ),
                    ),
                    if (!clinicOnly) ...[
                      const SizedBox(width: 5),
                      Expanded(
                        child: _ServiceChip(
                          prefix: 'Lab',
                          value: p.lab,
                          color: OpColors.purple,
                          onAdd: () async {
                            final updated = await showOpAmountItemsSheet(
                              context: context,
                              patient: p,
                              kind: OpAmountItemKind.lab,
                            );
                            if (updated != null) {
                              onPatientUpdated?.call(updated);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: _ServiceChip(
                          prefix: 'Pharmacy',
                          value: p.pharmacy,
                          color: OpColors.green,
                          onAdd: () async {
                            final updated = await showOpAmountItemsSheet(
                              context: context,
                              patient: p,
                              kind: OpAmountItemKind.pharmacy,
                            );
                            if (updated != null) {
                              onPatientUpdated?.call(updated);
                            }
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: _CategoryPayStatusChip(
                        label: 'Clinic',
                        status: p.categoryStatuses.$1,
                      ),
                    ),
                    if (!clinicOnly) ...[
                      const SizedBox(width: 5),
                      Expanded(
                        child: _CategoryPayStatusChip(
                          label: 'Lab',
                          status: p.categoryStatuses.$2,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: _CategoryPayStatusChip(
                          label: 'Pharmacy',
                          status: p.categoryStatuses.$3,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                const Divider(height: 1, color: Color(0xFFE8E5F5)),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: _BillCell(
                        label: 'TOTAL BILL',
                        value: p.total,
                        valueColor: OpColors.heading,
                      ),
                    ),
                    _VerticalDivider(),
                    Expanded(
                      child: _CategoryDiscountCell(
                        clinic: p.categoryDiscounts.$1,
                        lab: p.categoryDiscounts.$2,
                        pharmacy: p.categoryDiscounts.$3,
                        clinicOnly: clinicOnly,
                      ),
                    ),
                    _VerticalDivider(),
                    Expanded(
                      child: _BillCell(
                        label: 'DUE AMOUNT',
                        value: p.due,
                        valueColor: p.due == '₹0'
                            ? OpColors.muted
                            : OpColors.orange,
                      ),
                    ),
                    _VerticalDivider(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'PAID AMOUNT',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: OpColors.muted,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              p.paid,
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: OpColors.green,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: OpColors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              p.payType,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: portalText(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: OpColors.green,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          const Divider(height: 1, color: Color(0xFFEEF0F7)),
          const SizedBox(height: 7),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.bookmark_outline_rounded,
                          size: 12,
                          color: OpColors.muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            p.bookedByCode.isNotEmpty
                                ? 'Booked: ${p.bookedBy} (${p.bookedByCode})'
                                : 'Booked: ${p.bookedBy}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: OpColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (p.createdDate.isNotEmpty ||
                        p.createdTime.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 11,
                            color: OpColors.blue,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: p.createdTime.isNotEmpty
                                        ? '${p.createdDate} • ${p.createdTime}'
                                        : p.createdDate,
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: OpColors.blue,
                                    ),
                                  ),
                                  if (p.referredCustomer.isNotEmpty)
                                    TextSpan(
                                      text: ' | ${p.referredCustomer}',
                                      style: portalText(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                        color: OpColors.muted,
                                      ),
                                    ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _ActionIcon(
                icon: Icons.favorite_border_rounded,
                color: const Color(0xFFEC4899),
                onTap: () async {
                  final updated = await showOpVitalsSheet(
                    context: context,
                    patient: p,
                  );
                  if (updated != null) onPatientUpdated?.call(updated);
                },
              ),
              if (!p.isLabBilling) ...[
                const SizedBox(width: 3),
                _RxActionIcon(
                  onTap: () => showOpPrescriptionSheet(
                    context: context,
                    patient: p,
                  ),
                ),
              ],
              if (!clinicOnly) ...[
                const SizedBox(width: 3),
                _PrintBillActionIcon(
                  hasInvoice: p.hasInvoice,
                  onTap: () async {
                    final updated = await showOpInvoiceSheet(
                      context: context,
                      patient: p,
                    );
                    if (updated != null) onPatientUpdated?.call(updated);
                  },
                ),
              ],
              const SizedBox(width: 3),
              _ActionIcon(
                icon: Icons.more_vert_rounded,
                color: const Color(0xFF64748B),
                onTap: () async {
                  final updated = await showOpPatientActionsSheet(
                    context: context,
                    patient: p,
                  );
                  if (updated != null) onPatientUpdated?.call(updated);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalkinTypePill extends StatelessWidget {
  const _WalkinTypePill({required this.rType, this.compact = false});

  final String rType;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isNew = rType.trim().toUpperCase().startsWith('N');
    final color = isNew ? const Color(0xFF047857) : OpColors.orange;
    final bg = isNew ? const Color(0xFFECFDF5) : OpColors.orangeTint;
    final border =
        isNew ? const Color(0xFFBBF7D0) : OpColors.orange.withValues(alpha: 0.28);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.directions_walk_rounded,
            size: compact ? 11 : 13,
            color: color,
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            rType,
            style: portalText(
              fontSize: compact ? 9 : 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingStatusPill extends StatelessWidget {
  const _BookingStatusPill({
    required this.status,
    required this.onTap,
    this.compact = false,
  });

  final String status;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toUpperCase();
    final Color color;
    final Color bg;
    final Color border;
    final IconData icon;

    switch (normalized) {
      case 'PENDING':
        color = const Color(0xFFD97706);
        bg = const Color(0xFFFEF3C7);
        border = const Color(0xFFFDE68A);
        icon = Icons.schedule_rounded;
        break;
      case 'CONSULTING':
        color = const Color(0xFF7C3AED);
        bg = const Color(0xFFF5F3FF);
        border = const Color(0xFFDDD6FE);
        icon = Icons.medical_services_rounded;
        break;
      case 'COMPLETED':
        color = const Color(0xFF059669);
        bg = const Color(0xFFECFDF5);
        border = const Color(0xFFBBF7D0);
        icon = Icons.task_alt_rounded;
        break;
      case 'CANCELLED':
        color = const Color(0xFFDC2626);
        bg = const Color(0xFFFEF2F2);
        border = const Color(0xFFFECACA);
        icon = Icons.cancel_rounded;
        break;
      default:
        color = const Color(0xFF1D4ED8);
        bg = const Color(0xFFEFF6FF);
        border = const Color(0xFFBFDBFE);
        icon = Icons.check_circle_rounded;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 10,
            vertical: compact ? 3 : 5,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 11 : 13, color: color),
              SizedBox(width: compact ? 3 : 4),
              Text(
                normalized.isEmpty ? 'CONFIRMED' : normalized,
                style: portalText(
                  fontSize: compact ? 9 : 10.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: compact ? 13 : 15,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPayStatusChip extends StatelessWidget {
  const _CategoryPayStatusChip({
    required this.label,
    required this.status,
  });

  final String label;
  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim();
    final Color textColor;
    final Color bg;
    final Color border;
    final display = normalized == 'Empty' || normalized.isEmpty
        ? 'N/A'
        : normalized;

    switch (normalized.toLowerCase()) {
      case 'paid':
        textColor = const Color(0xFF047857);
        bg = const Color(0xFFECFDF5);
        border = const Color(0xFFBBF7D0);
        break;
      case 'partial':
        textColor = const Color(0xFFD97706);
        bg = const Color(0xFFFEF3C7);
        border = const Color(0xFFFDE68A);
        break;
      case 'due':
        textColor = const Color(0xFFDC2626);
        bg = const Color(0xFFFEF2F2);
        border = const Color(0xFFFECACA);
        break;
      default:
        textColor = const Color(0xFF94A3B8);
        bg = const Color(0xFFF8FAFC);
        border = const Color(0xFFE2E8F0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 7,
              fontWeight: FontWeight.w700,
              color: OpColors.muted,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            display.toUpperCase(),
            style: portalText(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayStatusChip extends StatelessWidget {
  const _PayStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toUpperCase();
    final Color textColor;
    final Color dotColor;
    final Color bg;
    final Color border;

    if (normalized == 'PAID') {
      textColor = const Color(0xFF047857);
      dotColor = const Color(0xFF22C55E);
      bg = const Color(0xFFECFDF5);
      border = const Color(0xFFBBF7D0);
    } else if (normalized == 'PARTIAL') {
      textColor = OpColors.blue;
      dotColor = OpColors.blue;
      bg = OpColors.blueTint;
      border = OpColors.blue.withValues(alpha: 0.25);
    } else if (normalized == 'DUE') {
      textColor = OpColors.orange;
      dotColor = OpColors.orange;
      bg = OpColors.orangeTint;
      border = OpColors.orange.withValues(alpha: 0.25);
    } else {
      textColor = OpColors.muted;
      dotColor = OpColors.muted;
      bg = const Color(0xFFF1F5F9);
      border = const Color(0xFFE2E8F0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            normalized.isEmpty ? 'N/A' : normalized,
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({
    required this.prefix,
    required this.value,
    required this.color,
    required this.onAdd,
  });

  final String prefix;
  final String value;
  final Color color;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.075),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onAdd,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.17)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  prefix,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.add_rounded, size: 13, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryDiscountCell extends StatelessWidget {
  const _CategoryDiscountCell({
    required this.clinic,
    required this.lab,
    required this.pharmacy,
    this.clinicOnly = false,
  });

  final String clinic;
  final String lab;
  final String pharmacy;
  final bool clinicOnly;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'DISCOUNT',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: portalText(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: OpColors.muted,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        _discLine(clinic, OpColors.blue),
        if (!clinicOnly) ...[
          _discLine(lab, OpColors.purple),
          _discLine(pharmacy, OpColors.green),
        ],
      ],
    );
  }

  Widget _discLine(String value, Color color) {
    final empty = value.endsWith('—');
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: Text(
        value,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: portalText(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          height: 1.15,
          color: empty ? OpColors.muted : color,
        ),
      ),
    );
  }
}

class _BillCell extends StatelessWidget {
  const _BillCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: portalText(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: OpColors.muted,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: portalText(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      color: const Color(0xFFE8E5F5),
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}

class _RxActionIcon extends StatelessWidget {
  const _RxActionIcon({required this.onTap});

  final VoidCallback onTap;

  static const _teal = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDFA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF99F6E4)),
        ),
        child: Text(
          'Rx',
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: _teal,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _PrintBillActionIcon extends StatelessWidget {
  const _PrintBillActionIcon({
    required this.onTap,
    required this.hasInvoice,
  });

  final VoidCallback onTap;
  final bool hasInvoice;

  @override
  Widget build(BuildContext context) {
    final color =
        hasInvoice ? const Color(0xFF1D4ED8) : const Color(0xFF059669);
    final bg =
        hasInvoice ? const Color(0xFFDBEAFE) : const Color(0xFFECFDF5);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.print_rounded, size: 16, color: color),
      ),
    );
  }
}
