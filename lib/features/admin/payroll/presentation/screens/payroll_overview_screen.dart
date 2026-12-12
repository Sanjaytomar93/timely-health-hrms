import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/payroll/data/datasources/bulk_payroll_remote_datasource.dart';
import 'package:timelay_health/features/admin/payroll/presentation/models/payroll_overview_ui.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class PayrollOverviewScreen extends StatefulWidget {
  const PayrollOverviewScreen({super.key});

  @override
  State<PayrollOverviewScreen> createState() => _PayrollOverviewScreenState();
}

class _PayrollOverviewScreenState extends State<PayrollOverviewScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final BulkPayrollRemoteDataSource _remote = BulkPayrollRemoteDataSource();

  late PayrollOverviewUi _ui;
  late List<EmployeePayrollRecord> _records;
  bool _ready = false;

  late String _monthFilter;
  String _deptFilter = 'All Depts';
  String _statusFilter = 'ACTIVE'; // ALL, ACTIVE, INACTIVE

  int _visibleCount = 15;
  bool _isLoadingMore = false;

  String get _statusFilterLabel {
    final allCount = _ui.allStats.totalEmployees > 0
        ? _ui.allStats.totalEmployees
        : _records.length;
    final activeCount = _ui.activeStats.totalEmployees > 0
        ? _ui.activeStats.totalEmployees
        : _records.where((r) => r.status != 'NA').length;
    final inactiveCount = _ui.inactiveStats.totalEmployees > 0
        ? _ui.inactiveStats.totalEmployees
        : _records.where((r) => r.status == 'NA').length;

    switch (_statusFilter) {
      case 'ACTIVE':
        return 'Active ($activeCount)';
      case 'INACTIVE':
        return 'Inactive ($inactiveCount)';
      case 'ALL':
      default:
        return 'All ($allCount)';
    }
  }

  static const departments = <String>[
    'All Depts',
    'Consultant',
    'Nursing',
    'Digital Marketing',
    'Medical',
    'Laboratory Medicine',
    'Marketing',
    'Developer',
    'Sales',
  ];

  List<String> get _departmentOptions {
    final set = <String>{...departments};
    if (_ui.departments.isNotEmpty) {
      set.addAll(_ui.departments);
    }
    for (final r in _records) {
      if (r.department.isNotEmpty && r.department != '-') {
        set.add(r.department);
      }
    }
    return set.toList();
  }

  static const _monthShortNames = <String>[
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
    'Dec',
  ];

  static String _formatMonthLabel(DateTime dt) =>
      '${_monthShortNames[dt.month - 1]} ${dt.year}';

  static List<String> get months {
    final now = DateTime.now();
    return List.generate(12, (i) {
      final d = DateTime(now.year, now.month - i, 1);
      return _formatMonthLabel(d);
    });
  }

  static String _labelToMonthKey(String label) {
    final parts = label.trim().split(RegExp(r'\s+'));
    if (parts.length != 2) {
      final now = DateTime.now();
      return '${now.year}-${now.month.toString().padLeft(2, '0')}';
    }
    const monthMap = {
      'jan': '01', 'january': '01',
      'feb': '02', 'february': '02',
      'mar': '03', 'march': '03',
      'apr': '04', 'april': '04',
      'may': '05',
      'jun': '06', 'june': '06',
      'jul': '07', 'july': '07',
      'aug': '08', 'august': '08',
      'sep': '09', 'september': '09',
      'oct': '10', 'october': '10',
      'nov': '11', 'november': '11',
      'dec': '12', 'december': '12',
    };
    final m = monthMap[parts[0].toLowerCase()] ??
        DateTime.now().month.toString().padLeft(2, '0');
    final y = parts[1];
    return '$y-$m';
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _monthFilter = _formatMonthLabel(DateTime.now());
    _ui = PayrollOverviewUi.sample();
    _records = List.from(_ui.records);
    _loadPayroll(_monthFilter);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= maxScroll - 250) {
      _loadMore();
    }
  }

  void _loadMore() {
    final total = _filteredRecords.length;
    if (_visibleCount >= total || _isLoadingMore) return;

    setState(() => _isLoadingMore = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _visibleCount += 15;
          _isLoadingMore = false;
        });
      }
    });
  }

  Future<void> _loadPayroll([String? monthLabel]) async {
    final mLabel = monthLabel ?? _monthFilter;
    final monthKey = _labelToMonthKey(mLabel);
    setState(() {
      _ready = false;
      _visibleCount = 15;
    });

    try {
      final json = await _remote.getBulkPayroll(month: monthKey);
      if (!mounted) return;
      final parsed = PayrollOverviewUi.fromBulkPayrollJson(json);
      setState(() {
        _ui = parsed;
        _records = parsed.records;
        _monthFilter = mLabel;
        _ready = true;
        _visibleCount = 15;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _monthFilter = mLabel;
        _ready = true;
        _visibleCount = 15;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmployeePayrollRecord> get _filteredRecords {
    final query = _searchCtrl.text.trim().toLowerCase();

    return _records.where((item) {
      if (_statusFilter == 'ACTIVE' && item.status == 'NA') return false;
      if (_statusFilter == 'INACTIVE' && item.status != 'NA') return false;

      if (_deptFilter != 'All Depts' &&
          item.department.toLowerCase() != _deptFilter.toLowerCase()) {
        return false;
      }

      if (query.isNotEmpty) {
        final matchName = item.name.toLowerCase().contains(query);
        final matchCode = item.code.toLowerCase().contains(query);
        final matchRole = item.role.toLowerCase().contains(query);
        final matchDept = item.department.toLowerCase().contains(query);
        if (!matchName && !matchCode && !matchRole && !matchDept) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Future<void> _pickMonthSheet() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Month',
                          style: portalText(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Payroll tracking period',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.6,
                  ),
                  itemCount: months.length,
                  itemBuilder: (ctx, i) {
                    final month = months[i];
                    final isSelected = month == _monthFilter;
                    return InkWell(
                      onTap: () => Navigator.pop(ctx, month),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? PortalColors.brandTint
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? PortalColors.brand
                                : const Color(0xFFE2E8F0),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 15,
                              color: isSelected
                                  ? PortalColors.brand
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                month,
                                style: portalText(
                                  fontSize: 13,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? PortalColors.brand
                                      : const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: PortalColors.brand,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null && picked != _monthFilter) {
      _loadPayroll(picked);
    }
  }

  Future<void> _pickDepartmentSheet() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        var query = '';
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final filtered = _departmentOptions
                .where((e) => e.toLowerCase().contains(query.toLowerCase()))
                .toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Department',
                              style: portalText(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Filter employees by unit',
                              style: portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              onChanged: (v) => setSheet(() => query = v),
                              style: portalText(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search department...',
                                hintStyle: portalText(
                                  fontSize: 13,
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
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final dept = filtered[i];
                          final isSelected = dept == _deptFilter;
                          final isAll = dept == 'All Depts';

                          return InkWell(
                            onTap: () => Navigator.pop(ctx, dept),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? PortalColors.brandTint
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? PortalColors.brand
                                      : const Color(0xFFE2E8F0),
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? PortalColors.brand
                                          : const Color(0xFFE2E8F0),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      isAll
                                          ? Icons.apps_rounded
                                          : Icons.apartment_rounded,
                                      size: 16,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      dept,
                                      style: portalText(
                                        fontSize: 13.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? PortalColors.brand
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: PortalColors.brand,
                                    )
                                else
                                  const Icon(
                                    Icons.radio_button_unchecked_rounded,
                                    size: 18,
                                    color: Color(0xFFCBD5E1),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  if (picked != null) {
    setState(() {
      _deptFilter = picked;
      _visibleCount = 15;
    });
  }
}

  Future<void> _pickStatusSheet() async {
    final allCount = _ui.allStats.totalEmployees > 0
        ? _ui.allStats.totalEmployees
        : _records.length;
    final activeCount = _ui.activeStats.totalEmployees > 0
        ? _ui.activeStats.totalEmployees
        : _records.where((r) => r.status != 'NA').length;
    final inactiveCount = _ui.inactiveStats.totalEmployees > 0
        ? _ui.inactiveStats.totalEmployees
        : _records.where((r) => r.status == 'NA').length;

    final options = [
      {
        'id': 'ALL',
        'label': 'All Employees',
        'count': '$allCount Staff Records',
        'icon': Icons.group_outlined,
        'color': const Color(0xFF6366F1),
        'tint': const Color(0xFFEEF2FF),
      },
      {
        'id': 'ACTIVE',
        'label': 'Active Employees',
        'count': '$activeCount Active Staff',
        'icon': Icons.check_circle_outline_rounded,
        'color': const Color(0xFF10B981),
        'tint': const Color(0xFFECFDF5),
      },
      {
        'id': 'INACTIVE',
        'label': 'Inactive / On-Hold',
        'count': '$inactiveCount Clearance Req.',
        'icon': Icons.pause_circle_outline_rounded,
        'color': const Color(0xFFEF4444),
        'tint': const Color(0xFFFEF2F2),
      },
    ];

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filter Status',
                          style: portalText(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Select status category to view',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final opt in options) ...[
                  Builder(
                    builder: (_) {
                      final id = opt['id'] as String;
                      final isSelected = _statusFilter == id;
                      final color = opt['color'] as Color;
                      final tint = opt['tint'] as Color;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => Navigator.pop(ctx, id),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? tint.withValues(alpha: 0.6)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? color
                                    : const Color(0xFFE2E8F0),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: tint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    opt['icon'] as IconData,
                                    size: 18,
                                    color: color,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opt['label'] as String,
                                        style: portalText(
                                          fontSize: 13.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        opt['count'] as String,
                                        style: portalText(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 20,
                                    color: color,
                                  )
                                else
                                  const Icon(
                                    Icons.radio_button_unchecked_rounded,
                                    size: 20,
                                    color: Color(0xFFCBD5E1),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) {
      setState(() {
        _statusFilter = picked;
        _visibleCount = 15;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredRecords;
    final displayedList = list.take(_visibleCount).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PortalSystemUi.darkStatusBar,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const HomeSideDrawer(),
        drawerScrimColor: PortalColors.brand.withValues(alpha: 0.28),
        backgroundColor: const Color(0xFFF8FAFC),
        body: PortalSafeArea(
          bottom: false,
          statusBarColor: PortalColors.brand,
          child: Column(
            children: [
              _TopBar(
                onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),

              Expanded(
                child: !_ready
                    ? const AdminListShimmer(statCount: 4, cardCount: 5)
                    : ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                  children: [
                    _PayrollSearchField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() => _visibleCount = 15),
                    ),
                    const SizedBox(height: 10),

                    _PayrollFilterRow(
                      monthLabel: _monthFilter,
                      deptLabel: _deptFilter,
                      statusLabel: _statusFilterLabel,
                      deptActive: _deptFilter != 'All Depts',
                      statusActive: _statusFilter != 'ALL',
                      onMonthTap: _pickMonthSheet,
                      onDeptTap: _pickDepartmentSheet,
                      onStatusTap: _pickStatusSheet,
                      onClearDept: () => setState(() {
                        _deptFilter = 'All Depts';
                        _visibleCount = 15;
                      }),
                      onClearStatus: () => setState(() {
                        _statusFilter = 'ALL';
                        _visibleCount = 15;
                      }),
                    ),
                    const SizedBox(height: 12),

                    _PayrollStatsGrid(
                      stats: _ui.statsForTab(_statusFilter),
                    ),
                    const SizedBox(height: 14),

                    _PayrollStatusCard(
                      stats: _ui.statsForTab(_statusFilter),
                      selectedMonth: _monthFilter,
                      onMonthTap: _pickMonthSheet,
                    ),
                    const SizedBox(height: 14),

                    _GrossVsNetCard(
                      deptBars: _ui.deptBarsForTab(_statusFilter),
                    ),
                    const SizedBox(height: 14),

                    _DepartmentDisbursementCard(
                      stats: _ui.statsForTab(_statusFilter),
                      progressItems: _ui.progressItemsForTab(_statusFilter),
                    ),
                    const SizedBox(height: 18),

                    _EmployeePayrollSection(
                      records: displayedList,
                      displayedCount: displayedList.length,
                      totalFilteredCount: list.length,
                      isLoadingMore: _isLoadingMore,
                      onLoadMore: _loadMore,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: EmployeeBottomNav(
          currentIndex: 3,
          onTap: (i) => EmployeeHomeShell.goToTab(context, i),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onMenuTap});

  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PortalColors.brand,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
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
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: SvgPicture.asset(
                'assets/icons/top_bar/ic_top_menu.svg',
                width: 18,
                height: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Payroll Overview',
                      style: portalText(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF34D399),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x6634D399),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Monthly Salary & Payout Tracking',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const TopNotificationButton(),
        ],
      ),
    );
  }
}

class _PayrollSearchField extends StatelessWidget {
  const _PayrollSearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PortalColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 20, color: PortalColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlign: TextAlign.start,
              style: portalText(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: PortalColors.heading,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search employee, ID, dept...',
                hintStyle: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: PortalColors.muted,
                ),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged('');
              },
              behavior: HitTestBehavior.opaque,
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: PortalColors.muted,
              ),
            ),
        ],
      ),
    );
  }
}

class _PayrollFilterRow extends StatelessWidget {
  const _PayrollFilterRow({
    required this.monthLabel,
    required this.deptLabel,
    required this.statusLabel,
    required this.deptActive,
    required this.statusActive,
    required this.onMonthTap,
    required this.onDeptTap,
    required this.onStatusTap,
    this.onClearDept,
    this.onClearStatus,
  });

  final String monthLabel;
  final String deptLabel;
  final String statusLabel;
  final bool deptActive;
  final bool statusActive;
  final VoidCallback onMonthTap;
  final VoidCallback onDeptTap;
  final VoidCallback onStatusTap;
  final VoidCallback? onClearDept;
  final VoidCallback? onClearStatus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Chip(
            icon: Icons.calendar_today_outlined,
            label: monthLabel,
            onTap: onMonthTap,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _Chip(
            icon: Icons.apartment_outlined,
            label: deptLabel,
            onTap: onDeptTap,
            onClear: deptActive ? onClearDept : null,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _Chip(
            icon: Icons.tune_rounded,
            label: statusLabel,
            onTap: onStatusTap,
            onClear: statusActive ? onClearStatus : null,
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  static const _iconBlue = Color(0xFF3B82F6);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: double.infinity,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 12, color: _iconBlue),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 1),
              if (onClear != null)
                GestureDetector(
                  onTap: onClear,
                  behavior: HitTestBehavior.opaque,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 12,
                    color: Color(0xFF64748B),
                  ),
                )
              else
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PayrollStatsGrid extends StatelessWidget {
  const _PayrollStatsGrid({
    required this.stats,
  });

  final PayrollDashboardStats stats;

  static const _labelMuted = Color(0xFFC7C2EA);
  static const _successContainer = Color(0xFFBEFFDB);
  static const _onSuccessContainer = Color(0xFF002113);
  static const _secondaryContainer = Color(0xFFD8E2FF);
  static const _onSecondaryContainer = Color(0xFF001A42);
  static const _tertiaryContainer = Color(0xFFBEFFDB);
  static const _outlineVariant = Color(0xFFC9C5CE);
  static const _onSurface = Color(0xFF0B1C30);
  static const _surfaceLow = Color(0xFFEFF4FF);
  static const _success = Color(0xFF006C49);
  static const _warning = Color(0xFF855300);
  static const _warningContainer = Color(0xFFFFEEDE);
  static const _onWarningContainer = Color(0xFF2A1700);
  static const _error = Color(0xFFB91A24);
  static const _errorContainer = Color(0xFFFFEDEB);
  static const _onErrorContainer = Color(0xFF930013);
  static const _secondary = Color(0xFF0058BE);

  @override
  Widget build(BuildContext context) {
    final disbursementPct = stats.budgetUtilization.clamp(0.0, 100.0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              color: PortalColors.brand,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _TopMetric(
                            icon: Icons.payments_outlined,
                            iconBg: _successContainer,
                            iconColor: _onSuccessContainer,
                            label: 'GROSS PAYROLL',
                            value: PayrollOverviewUi.formatInr(
                              stats.totalGrossPayroll,
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: _labelMuted.withValues(alpha: 0.25),
                        ),
                        Expanded(
                          child: _TopMetric(
                            icon: Icons.credit_card_rounded,
                            iconBg: _secondaryContainer,
                            iconColor: _onSecondaryContainer,
                            label: 'NET DISBURSED',
                            value: PayrollOverviewUi.formatInr(
                              stats.totalPaidAmount,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: _labelMuted.withValues(alpha: 0.2),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: _labelMuted.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.percent_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'DISBURSEMENT',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Clearance: ${disbursementPct.toStringAsFixed(1)}%',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _tertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: disbursementPct / 100,
                      minHeight: 6,
                      backgroundColor: _labelMuted.withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation(
                        _tertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.group_outlined,
                          size: 16,
                          color: _onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'TOTAL EMPLOYEES',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _onSurface,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      Text(
                        '${stats.totalEmployees}',
                        style: portalText(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: _onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: _outlineVariant.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatusTile(
                          title: 'SALARY PAID',
                          value: '${stats.paidCount}',
                          pct: '${stats.completedPct.toStringAsFixed(1)}%',
                          pctColor: _success,
                          subtitle: '${stats.paidCount} records cleared',
                          icon: Icons.check_rounded,
                          iconBg: _successContainer,
                          iconColor: _onSuccessContainer,
                          tileBg: _surfaceLow.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _StatusTile(
                          title: 'SALARY PENDING',
                          value: '${stats.pendingCount}',
                          pct: '${stats.inProgressPct.toStringAsFixed(1)}%',
                          pctColor: _warning,
                          subtitle: 'Awaiting release batch',
                          icon: Icons.schedule_rounded,
                          iconBg: _warningContainer,
                          iconColor: _onWarningContainer,
                          tileBg: _surfaceLow.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _StatusTile(
                          title: 'WITH DEDUCTIONS',
                          value: '${stats.withDeductionsCount}',
                          pct: '${stats.delayedPct.toStringAsFixed(1)}%',
                          pctColor: _error,
                          subtitle: 'LOP & deductions',
                          icon: Icons.warning_amber_rounded,
                          iconBg: _errorContainer,
                          iconColor: _onErrorContainer,
                          tileBg: _errorContainer.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _StatusTile(
                          title: 'ON HOLD / INACTIVE',
                          value: '${stats.onHoldCount}',
                          pct: '${stats.notStartedPct.toStringAsFixed(1)}%',
                          pctColor: _secondary,
                          subtitle: 'Clearance verification req.',
                          icon: Icons.pause_circle_outline_rounded,
                          iconBg: _secondaryContainer,
                          iconColor: _onSecondaryContainer,
                          tileBg: _secondaryContainer.withValues(alpha: 0.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopMetric extends StatelessWidget {
  const _TopMetric({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final amount = value.replaceFirst(RegExp(r'^₹\s*'), '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Icon(icon, size: 12, color: iconColor),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFC7C2EA),
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 22,
              child: Text(
                '₹',
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                amount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: -0.2,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.title,
    required this.value,
    required this.pct,
    required this.pctColor,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.tileBg,
  });

  final String title;
  final String value;
  final String pct;
  final Color pctColor;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color tileBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: tileBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF47464D),
                  ),
                ),
              ),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 13, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: portalText(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0B1C30),
                ),
              ),
              const Spacer(),
              Text(
                pct,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pctColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF47464D),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayrollStatusCard extends StatelessWidget {
  const _PayrollStatusCard({
    required this.stats,
    required this.selectedMonth,
    required this.onMonthTap,
  });

  final PayrollDashboardStats stats;
  final String selectedMonth;
  final VoidCallback onMonthTap;

  @override
  Widget build(BuildContext context) {
    final clearanceStr = '${stats.completedPct.toStringAsFixed(1)}%';

    final sections = <_ChartSection>[
      if (stats.completedPct > 0)
        _ChartSection(
          percentage: stats.completedPct,
          color: const Color(0xFF10B981),
        ),
      if (stats.delayedPct > 0)
        _ChartSection(
          percentage: stats.delayedPct,
          color: const Color(0xFFEF4444),
        ),
      if (stats.inProgressPct > 0)
        _ChartSection(
          percentage: stats.inProgressPct,
          color: const Color(0xFFF59E0B),
        ),
      if (stats.notStartedPct > 0)
        _ChartSection(
          percentage: stats.notStartedPct,
          color: const Color(0xFF3B82F6),
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.donut_large_rounded,
                      size: 17,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PAYROLL STATUS',
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      RichText(
                        text: TextSpan(
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                          ),
                          children: [
                            const TextSpan(text: 'Disbursed Clearance: '),
                            TextSpan(
                              text: clearanceStr,
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: onMonthTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        selectedMonth,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 16,
                        color: Color(0xFF475569),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(104, 104),
                      painter: _DonutChartPainter(
                        sections: sections.isEmpty
                            ? const [
                                _ChartSection(
                                  percentage: 100,
                                  color: Color(0xFFE2E8F0),
                                ),
                              ]
                            : sections,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          clearanceStr,
                          style: portalText(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'DISBURSED',
                          style: portalText(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF64748B),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  children: [
                    _LegendRow(
                      dotColor: const Color(0xFF10B981),
                      title: 'Salary Paid',
                      valueText:
                          '${stats.paidCount} (${stats.completedPct.toStringAsFixed(1)}%)',
                    ),
                    const SizedBox(height: 7),
                    _LegendRow(
                      dotColor: const Color(0xFFF59E0B),
                      title: 'Salary Pending',
                      valueText:
                          '${stats.pendingCount} (${stats.inProgressPct.toStringAsFixed(1)}%)',
                    ),
                    const SizedBox(height: 7),
                    _LegendRow(
                      dotColor: const Color(0xFFEF4444),
                      title: 'With Deductions',
                      valueText:
                          '${stats.withDeductionsCount} (${stats.delayedPct.toStringAsFixed(1)}%)',
                    ),
                    const SizedBox(height: 7),
                    _LegendRow(
                      dotColor: const Color(0xFF3B82F6),
                      title: 'On Hold / Inactive',
                      valueText:
                          '${stats.onHoldCount} (${stats.notStartedPct.toStringAsFixed(1)}%)',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GrossVsNetCard extends StatelessWidget {
  const _GrossVsNetCard({
    required this.deptBars,
  });

  final List<DepartmentPayrollBarData> deptBars;

  @override
  Widget build(BuildContext context) {
    final bars = deptBars;
    const chartAreaHeight = 115.0;

    double maxVal = 120000.0;
    for (final b in bars) {
      if (b.budget > maxVal) maxVal = b.budget;
      if (b.spent > maxVal) maxVal = b.spent;
    }
    final yMax = maxVal;
    final ySteps = [
      yMax,
      yMax * 0.75,
      yMax * 0.5,
      yMax * 0.25,
      0.0,
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      size: 17,
                      color: Color(0xFF3B82F6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'GROSS VS NET PAYROLL',
                    style: portalText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Gross Payroll (₹)',
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Net Disbursed (₹)',
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (bars.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No department payroll records available',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: chartAreaHeight + 26,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Y-axis labels aligned with chart area & 0 baseline
                  SizedBox(
                    width: 24,
                    height: chartAreaHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final step in ySteps)
                          Text(
                            PayrollOverviewUi.formatShort(step),
                            style: portalText(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Chart area with gridlines & dual bars
                  Expanded(
                    child: SizedBox(
                      height: chartAreaHeight + 26,
                      child: Stack(
                        children: [
                          // Gridlines & 0 Baseline line
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: chartAreaHeight,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                for (var i = 0; i < ySteps.length; i++)
                                  Container(
                                    height: i == ySteps.length - 1 ? 1.2 : 1.0,
                                    color: i == ySteps.length - 1
                                        ? const Color(0xFFCBD5E1)
                                        : const Color(0xFFF1F5F9),
                                  ),
                              ],
                            ),
                          ),

                          // Horizontal scrollable dual bars + department names
                          Positioned.fill(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < bars.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    _VerticalDeptBar(
                                      data: bars[i],
                                      maxAmount: yMax,
                                      chartAreaHeight: chartAreaHeight,
                                      width: 54,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Active Departments',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                '${bars.length} Units',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DepartmentDisbursementCard extends StatelessWidget {
  const _DepartmentDisbursementCard({
    required this.stats,
    required this.progressItems,
  });

  final PayrollDashboardStats stats;
  final List<DepartmentProgressItem> progressItems;

  static String _formatDisbursementPercent(double val) {
    final p = val <= 1.0 && val > 0 ? (val * 100).round() : val.round();
    return '$p%';
  }

  @override
  Widget build(BuildContext context) {
    final items = progressItems;
    final avgDisbursed = '${stats.budgetUtilization.toStringAsFixed(0)}%';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 17,
                      color: Color(0xFF8B5CF6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'DEPARTMENT DISBURSEMENT (%)',
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Avg $avgDisbursed',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No department disbursement data',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            )
          else ...[
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 7),
              _DeptDisbursementRow(
                item: items[i],
                percentStr: _formatDisbursementPercent(items[i].progress),
              ),
            ],

            const SizedBox(height: 8),
            // Bottom 0% - 100% scale
            Row(
              children: [
                const SizedBox(width: 96),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final tick in ['0%', '25%', '50%', '75%', '100%'])
                        Text(
                          tick,
                          style: portalText(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Disbursed Clearance',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
              Text(
                '${stats.budgetUtilization.toStringAsFixed(1)}%',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeptDisbursementRow extends StatelessWidget {
  const _DeptDisbursementRow({
    required this.item,
    required this.percentStr,
  });

  final DepartmentProgressItem item;
  final String percentStr;

  @override
  Widget build(BuildContext context) {
    final progress = (item.progress <= 1.0 && item.progress > 0)
        ? item.progress
        : (item.progress / 100.0).clamp(0.0, 1.0);
    final isFull = progress >= 0.999;

    return Row(
      children: [
        // Department Name
        SizedBox(
          width: 88,
          child: Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Horizontal Progress Bar
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final fillWidth =
                  (constraints.maxWidth * progress).clamp(4.0, constraints.maxWidth);

              return Container(
                height: 7,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                alignment: Alignment.centerLeft,
                child: Container(
                  height: 7,
                  width: fillWidth,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isFull
                          ? const [Color(0xFF10B981), Color(0xFF059669)]
                          : const [Color(0xFF10B981), Color(0xFF34D399)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.22),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),

        // Percentage Text
        SizedBox(
          width: 32,
          child: Text(
            percentStr,
            textAlign: TextAlign.end,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isFull
                  ? const Color(0xFF0F172A)
                  : const Color(0xFF059669),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.dotColor,
    required this.title,
    required this.valueText,
  });

  final Color dotColor;
  final String title;
  final String valueText;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7.5,
          height: 7.5,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF334155),
            ),
          ),
        ),
        Text(
          valueText,
          style: portalText(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}

class _VerticalDeptBar extends StatelessWidget {
  const _VerticalDeptBar({
    required this.data,
    required this.maxAmount,
    required this.chartAreaHeight,
    this.width = 54.0,
  });

  final DepartmentPayrollBarData data;
  final double maxAmount;
  final double chartAreaHeight;
  final double width;

  @override
  Widget build(BuildContext context) {
    const valueTextHeight = 13.0;
    const barGap = 3.0;
    final maxBarHeight = chartAreaHeight - valueTextHeight - barGap;

    final grossHeight = (maxAmount <= 0 || data.budget <= 0)
        ? 0.0
        : ((data.budget / maxAmount) * maxBarHeight).clamp(4.0, maxBarHeight);
    final netHeight = (maxAmount <= 0 || data.spent <= 0)
        ? 0.0
        : ((data.spent / maxAmount) * maxBarHeight).clamp(4.0, maxBarHeight);

    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Upper Area: Values + Bars (Exact height = chartAreaHeight, bars rest on baseline)
          SizedBox(
            height: chartAreaHeight,
            width: width,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top value labels
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 23,
                      child: Text(
                        PayrollOverviewUi.formatShort(data.budget),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    SizedBox(
                      width: 23,
                      child: Text(
                        PayrollOverviewUi.formatShort(data.spent),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: barGap),
                // Dual Bars (Sitting directly on the 0 baseline line)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 13,
                      height: grossHeight,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Container(
                      width: 13,
                      height: netHeight,
                      decoration: const BoxDecoration(
                        color: Color(0xFF3B82F6),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Department name strictly below the 0 baseline
          const SizedBox(height: 5),
          Text(
            data.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 9.0,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}



class _DonutChartPainter extends CustomPainter {
  const _DonutChartPainter({
    required this.sections,
  });

  final List<_ChartSection> sections;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 14) / 2;
    const strokeWidth = 12.0;

    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFFF1F5F9);

    canvas.drawCircle(center, radius, bgPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    var startAngle = -math.pi / 2; // Start from top (12 o'clock)

    for (final section in sections) {
      if (section.percentage <= 0) continue;
      final sweepAngle = (section.percentage / 100) * 2 * math.pi;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = section.color;

      const gap = 0.05;
      if (sweepAngle > gap) {
        canvas.drawArc(
          rect,
          startAngle + gap / 2,
          sweepAngle - gap,
          false,
          paint,
        );
      }
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) => true;
}

class _ChartSection {
  const _ChartSection({
    required this.percentage,
    required this.color,
  });

  final double percentage;
  final Color color;
}

class _EmployeePayrollSection extends StatelessWidget {
  const _EmployeePayrollSection({
    required this.records,
    required this.displayedCount,
    required this.totalFilteredCount,
    required this.isLoadingMore,
    required this.onLoadMore,
  });

  final List<EmployeePayrollRecord> records;
  final int displayedCount;
  final int totalFilteredCount;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final hasMore = displayedCount < totalFilteredCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 16,
              color: Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Text(
              'Employee Payroll List',
              style: portalText(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF334155),
                letterSpacing: 0.2,
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Showing $displayedCount of $totalFilteredCount',
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final item in records) ...[
          _EmployeePayrollCard(item: item),
          const SizedBox(height: 10),
        ],

        if (hasMore) ...[
          const SizedBox(height: 4),
          if (isLoadingMore)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: PortalColors.brand,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Loading next 15 employees...',
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            )
          else
            InkWell(
              onTap: onLoadMore,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: PortalColors.brand,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Scroll or Tap to load more (${totalFilteredCount - displayedCount} left)',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PortalColors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ] else if (totalFilteredCount > 15) ...[
          const SizedBox(height: 4),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: Color(0xFF10B981),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'All $totalFilteredCount employees loaded',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmployeePayrollCard extends StatelessWidget {
  const _EmployeePayrollCard({required this.item});

  final EmployeePayrollRecord item;

  @override
  Widget build(BuildContext context) {
    final isPending = item.status == 'PENDING';
    final isNA = item.status == 'NA';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPending
              ? const Color(0xFFFDE68A)
              : const Color(0xFFE2E8F0),
          width: isPending ? 1.0 : 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1B4B),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  item.initials,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.code,
                            style: portalText(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.role,
                      style: portalText(
                        fontSize: 11,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isPending
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.status,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isPending
                        ? const Color(0xFFB45309)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Present: ',
                      style: portalText(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      item.presentDays,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
                Container(width: 1, height: 12, color: const Color(0xFFE2E8F0)),
                Row(
                  children: [
                    Text(
                      'Half: ',
                      style: portalText(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      item.halfDays,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.heading,
                      ),
                    ),
                  ],
                ),
                Container(width: 1, height: 12, color: const Color(0xFFE2E8F0)),
                Row(
                  children: [
                    Text(
                      'OT: ',
                      style: portalText(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      item.otHours,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Basic / LOP Ded',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 1),
                  RichText(
                    text: TextSpan(
                      text: '${item.basicText} | ',
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: PortalColors.heading,
                      ),
                      children: [
                        TextSpan(
                          text: '(${item.lopDedText})',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'NET SALARY',
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF94A3B8),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.netSalary,
                    style: portalText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: isNA ? const Color(0xFF94A3B8) : PortalColors.heading,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
