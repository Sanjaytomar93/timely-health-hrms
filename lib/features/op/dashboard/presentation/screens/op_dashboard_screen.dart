import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/op/dashboard/data/datasources/op_dashboard_remote_datasource.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_mapper.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_ui.dart';
import 'package:timelay_health/features/op/walkin/presentation/screens/op_register_screen.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/dashboard/presentation/widgets/op_dashboard_analytics.dart';
import 'package:timelay_health/features/op/dashboard/presentation/widgets/op_dashboard_sections.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';

class OpDashboardScreen extends StatefulWidget {
  const OpDashboardScreen({
    super.key,
    this.onOpenTab,
    this.onMenuTap,
  });

  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onMenuTap;

  @override
  State<OpDashboardScreen> createState() => _OpDashboardScreenState();
}

class _OpDashboardScreenState extends State<OpDashboardScreen> {
  final _search = TextEditingController();
  final _remote = OpDashboardRemoteDataSource();

  late String _period;
  late int _trendYear;
  OpDashboardUi? _data;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _period = 'All';
    _trendYear = OpDashboardMapper.currentTrendYear();
    _loadStats();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadStats({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final range = OpWalkinDateRange.forPeriod(_period);
      final res = await _remote.fetchOpDashboardStats(
        trendYear: _trendYear,
        apptFrom: range.$1,
        apptTo: range.$2,
      );
      if (!mounted) return;
      setState(() {
        _data = OpDashboardMapper.fromApi(
          res,
          selectedPeriod: _period,
          trendYear: _trendYear,
        );
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _onPeriodSelected(String period) {
    if (period == _period) return;
    setState(() => _period = period);
    _loadStats();
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: const Color(0xFFF6F8FC),
          body: PortalSafeArea(
            bottom: false,
            statusBarColor: Colors.white,
            child: OpRegisterScreen(
              onMenuTap: () => Navigator.of(ctx).pop(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final filters = data?.periodFilters ?? OpDashboardMapper.periodFilters;
    final actions = data?.quickActions ?? OpDashboardMapper.quickActions;

    return ColoredBox(
      color: const Color(0xFFF6F8FC),
      child: Column(
        children: [
          OpStickyHeader(onMenuTap: widget.onMenuTap),
          Expanded(
            child: RefreshIndicator(
              color: OpColors.primary,
              onRefresh: () => _loadStats(silent: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                children: [
                  OpSearchFiltersBar(
                    searchController: _search,
                    filters: filters,
                    selectedPeriod: _period,
                    onPeriodSelected: _onPeriodSelected,
                  ),
                  const SizedBox(height: 14),
                  OpRegisterBanner(onTap: _openRegister),
                  const SizedBox(height: 14),
                  OpQuickActionsRow(
                    actions: actions,
                    onTap: (action) {
                      if (action.label == 'Slots') {
                        widget.onOpenTab?.call(7);
                        return;
                      }
                      if (action.label == 'Customer Management') {
                        widget.onOpenTab?.call(5);
                        return;
                      }
                      if (action.label == 'Customer Booking') {
                        widget.onOpenTab?.call(6);
                        return;
                      }
                      if (action.label == 'Revenue Analytics') {
                        widget.onOpenTab?.call(8);
                        return;
                      }
                      final tab = action.tabIndex;
                      if (tab != null) widget.onOpenTab?.call(tab);
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_isLoading && data == null)
                    const OpCardListShimmer(
                      itemCount: 5,
                      padding: EdgeInsets.zero,
                    )
                  else if (_errorMessage != null && data == null)
                    _ErrorCard(
                      message: _errorMessage!,
                      onRetry: _loadStats,
                    )
                  else if (data != null) ...[
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ErrorCard(
                          message: _errorMessage!,
                          onRetry: _loadStats,
                        ),
                      ),
                    OpTotalCollectedCard(data: data.collected),
                    const SizedBox(height: 14),
                    OpMetricsGrid(metrics: data.metrics),
                    const SizedBox(height: 14),
                    OpRevenueBreakdownHeader(
                      patientsLabel: data.metrics.isNotEmpty
                          ? '${data.metrics.first.value} patients'
                          : '0 patients',
                      channels: data.revenueChannels,
                      onPatientsTap: () => widget.onOpenTab?.call(1),
                    ),
                    const SizedBox(height: 14),
                    OpTrendWithFooterCard(
                      trend: data.trend,
                      title: 'Revenue Trend',
                      showModeToggles: true,
                      showHeaderDivider: true,
                      showFyDropdown: true,
                      selectedTrendYear: _trendYear,
                      onTrendYearChanged: (y) {
                        setState(() => _trendYear = y);
                        _loadStats();
                      },
                    ),
                    const SizedBox(height: 14),
                    OpSummaryCard(
                      customers: data.metrics.isNotEmpty
                          ? data.metrics.first.value
                          : '0',
                      collected: data.collected.amount,
                      totalDue: data.dueInvoices.amount,
                    ),
                    const SizedBox(height: 14),
                    OpPaymentStatusCard(slices: data.paymentStatus),
                    const SizedBox(height: 14),
                    OpPaymentModeCard(slices: data.paymentModes),
                    const SizedBox(height: 14),
                    OpGenderCard(
                      slices: data.gender,
                      total: data.genderTotal,
                    ),
                    const SizedBox(height: 14),
                    OpTrendWithFooterCard(
                      trend: data.trend,
                      title: 'Financial Year Trend',
                      subtitle: 'Apr - Mar · Clinic · Lab · Pharmacy',
                      showModeToggles: false,
                      footer: data.fyFooter,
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

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: OpColors.primary,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
