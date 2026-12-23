import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/features/admin/comp_off_requests/presentation/bloc/admin_comp_off_cubit.dart';
import 'package:timelay_health/features/admin/comp_off_requests/presentation/bloc/admin_comp_off_state.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/comp_off_requests/data/models/admin_comp_off_request_model.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class _CompOffPalette {
  const _CompOffPalette._();

  static const Color primary = Color(0xFF26204A);
  static const Color primaryContainer = Color(0xFF3B3270);
  static const Color onPrimaryContainer = Color(0xFFECE9FF);
  static const Color inversePrimary = Color(0xFFC4B8FF);

  static const Color secondary = Color(0xFF006A63);
  static const Color secondaryContainer = Color(0xFF99EFE5);
  static const Color onSecondaryContainer = Color(0xFF004D47);

  static const Color warning = Color(0xFFB45309);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color onWarningContainer = Color(0xFF78350F);

  static const Color success = Color(0xFF15803D);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color onSuccessContainer = Color(0xFF14532D);

  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF5F3F0);
  static const Color surfaceContainer = Color(0xFFEFEEEB);
  static const Color surfaceVariant = Color(0xFFEAE8F4);
  static const Color onSurface = Color(0xFF1B1C1A);
  static const Color onSurfaceVariant = Color(0xFF433E61);
  static const Color outlineVariant = Color(0xFFE4E2DF);
}

class AdminCompOffRequestsScreen extends StatefulWidget {
  const AdminCompOffRequestsScreen({super.key});

  @override
  State<AdminCompOffRequestsScreen> createState() =>
      _AdminCompOffRequestsScreenState();
}

class _AdminCompOffRequestsScreenState
    extends State<AdminCompOffRequestsScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  late final AdminCompOffCubit _cubit;

  String _statusFilter = 'all';
  DateTime? _activeMonth;
  bool _searchFocused = false;

  DateTime get _currentMonth {
    final now = DateTime.now();
    return _activeMonth ?? DateTime(now.year, now.month);
  }

  String get _monthParam {
    final month = _currentMonth;
    return '${month.year}-${month.month.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _cubit = AdminCompOffCubit();
    _loadRequests();
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _searchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _loadRequests() =>
      _cubit.load(status: _statusFilter, month: _monthParam);

  List<AdminCompOffRequestModel> _filteredRequests(
    List<AdminCompOffRequestModel> requests,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return requests.where((item) {
      final matchesStatus =
          _statusFilter == 'all' || item.status.toLowerCase() == _statusFilter;
      final matchesSearch =
          query.isEmpty ||
          item.employeeName.toLowerCase().contains(query) ||
          item.employeeId.toLowerCase().contains(query) ||
          item.approverText.toLowerCase().contains(query) ||
          item.extraDayFull.toLowerCase().contains(query) ||
          item.leaveDate.toLowerCase().contains(query);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  Future<void> _refreshRequests() async {
    await _loadRequests();
    if (!mounted) return;
    if (_cubit.state is AdminCompOffLoaded) {
      _showToast('Comp-off list refreshed');
    }
  }

  void _resetFilters() {
    setState(() {
      _statusFilter = 'all';
      _activeMonth = null;
      _searchController.clear();
    });
    _loadRequests();
    _showToast('Filters reset');
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF30312F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(milliseconds: 2500),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: _CompOffPalette.inversePrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: portalText(
                    fontSize: 14,
                    color: const Color(0xFFF2F0ED),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _openMonthSheet() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _CompOffPalette.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _CompOffMonthPickerSheet(selectedMonth: _currentMonth),
    );
    if (picked != null && mounted) {
      setState(() => _activeMonth = picked);
      _loadRequests();
    }
  }

  void _openDetailSheet(AdminCompOffRequestModel record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _CompOffPalette.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CompOffDetailSheet(record: record),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PortalSystemUi.darkStatusBar,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: _CompOffPalette.surface,
        drawer: const HomeSideDrawer(),
        drawerScrimColor: PortalColors.brand.withValues(alpha: .28),
        body: PortalSafeArea(
          bottom: false,
          statusBarColor: PortalColors.brand,
          child: BlocBuilder<AdminCompOffCubit, AdminCompOffState>(
            bloc: _cubit,
            builder: (context, state) {
              final filtered = _filteredRequests(state.data.requests);
              final summary = state.data.summary;
              final isLoading = state is AdminCompOffLoading;
              final isFailure = state is AdminCompOffFailureState;
              return Column(
                children: [
                  _CompOffTopBar(
                    onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: PortalColors.brand,
                      onRefresh: _refreshRequests,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          if (isLoading)
                            const _CompOffRequestsShimmer()
                          else if (isFailure)
                            _CompOffErrorState(
                              message:
                                  (state as AdminCompOffFailureState).message,
                              onRetry: _loadRequests,
                            )
                          else ...[
                            _CompOffSummaryBanner(summary: summary),
                            const SizedBox(height: 16),
                            _CompOffSearchBar(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              focused: _searchFocused,
                              onChanged: () => setState(() {}),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatusDropdownControl(
                                    value: _statusFilter,
                                    onChanged: (value) {
                                      if (value != null &&
                                          value != _statusFilter) {
                                        setState(() => _statusFilter = value);
                                        _loadRequests();
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _MonthChipControl(
                                    label: _monthChipLabel(_currentMonth),
                                    onTap: _openMonthSheet,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: _CompOffPalette.surfaceVariant,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.event_available_rounded,
                                    size: 16,
                                    color: _CompOffPalette.primary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Comp-off Request List',
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: _CompOffPalette.onSurface,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (filtered.isEmpty)
                              _CompOffEmptyState(onReset: _resetFilters)
                            else
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0) const SizedBox(height: 8),
                                _CompOffRecordCard(
                                  record: filtered[i],
                                  onView: () => _openDetailSheet(filtered[i]),
                                ),
                              ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar: EmployeeBottomNav(
          currentIndex: 0,
          onTap: (index) => EmployeeHomeShell.goToTab(context, index),
        ),
      ),
    );
  }
}

class _CompOffTopBar extends StatelessWidget {
  const _CompOffTopBar({required this.onMenuTap});
  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) => Container(
    color: PortalColors.brand,
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
    child: Row(
      children: [
        InkWell(
          onTap: onMenuTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PortalColors.brandTint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: SvgPicture.asset(
              'assets/icons/top_bar/ic_top_menu.svg',
              width: 18,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Comp-off Requests',
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Review & manage comp-off records',
                style: portalText(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: .75),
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

class _CompOffSummaryBanner extends StatelessWidget {
  const _CompOffSummaryBanner({required this.summary});
  final AdminCompOffSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: _CompOffPalette.primary.withValues(alpha: 0.22),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _CompOffPalette.primary,
              _CompOffPalette.primary,
              _CompOffPalette.primaryContainer,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _CompOffPalette.primaryContainer),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _CompOffPalette.inversePrimary.withValues(alpha: 0.20),
                      _CompOffPalette.inversePrimary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -48,
              left: -40,
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _CompOffPalette.secondary.withValues(alpha: 0.26),
                      _CompOffPalette.secondary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Comp-off Requests',
                              style: portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                                color: _CompOffPalette.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${summary.totalRequests}',
                                  style:
                                      portalText(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w700,
                                        height: 1.0,
                                        letterSpacing: -0.4,
                                        color: Colors.white,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'records',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: portalText(
                                      fontSize: 12,
                                      color: _CompOffPalette.onPrimaryContainer
                                          .withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.fact_check_outlined,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BannerMiniStat(
                          label: 'Pending',
                          value: summary.pendingCount,
                          icon: Icons.schedule_rounded,
                          iconBg: _CompOffPalette.warningContainer,
                          iconColor: _CompOffPalette.onWarningContainer,
                          dotColor: _CompOffPalette.warningContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BannerMiniStat(
                          label: 'Approved',
                          value: summary.approvedCount,
                          icon: Icons.check_circle_outline_rounded,
                          iconBg: _CompOffPalette.successContainer,
                          iconColor: _CompOffPalette.onSuccessContainer,
                          dotColor: _CompOffPalette.successContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BannerMiniStat(
                          label: 'Rejected',
                          value: summary.rejectedCount,
                          icon: Icons.cancel_outlined,
                          iconBg: _CompOffPalette.errorContainer,
                          iconColor: _CompOffPalette.onErrorContainer,
                          dotColor: _CompOffPalette.errorContainer,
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
    ),
  );
}

class _BannerMiniStat extends StatelessWidget {
  const _BannerMiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.dotColor,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color dotColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _CompOffPalette.primary.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 16, color: iconColor),
            ),
            Text(
              '$value',
              style: portalText(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.0,
                letterSpacing: -0.2,
                color: Colors.white,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _CompOffPalette.onPrimaryContainer,
                ),
              ),
            ),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CompOffSearchBar extends StatelessWidget {
  const _CompOffSearchBar({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: _CompOffPalette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: focused
            ? _CompOffPalette.primary
            : _CompOffPalette.outlineVariant,
      ),
      boxShadow: [
        if (focused)
          BoxShadow(
            color: _CompOffPalette.primary.withValues(alpha: 0.15),
            blurRadius: 0,
            spreadRadius: 2,
          )
        else
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _CompOffPalette.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.search_rounded,
            size: 18,
            color: _CompOffPalette.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: (_) => onChanged(),
            style: portalText(fontSize: 14, color: _CompOffPalette.onSurface),
            decoration: InputDecoration(
              hintText: 'Search name, ID, or approver...',
              hintStyle: portalText(
                fontSize: 14,
                color: _CompOffPalette.onSurfaceVariant,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatusDropdownControl extends StatelessWidget {
  const _StatusDropdownControl({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.only(left: 12, right: 8),
    decoration: BoxDecoration(
      color: _CompOffPalette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _CompOffPalette.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    child: Row(
      children: [
        const Icon(
          Icons.filter_list_rounded,
          size: 16,
          color: _CompOffPalette.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              icon: const Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: _CompOffPalette.onSurfaceVariant,
              ),
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _CompOffPalette.onSurface,
              ),
              dropdownColor: _CompOffPalette.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Status')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
                DropdownMenuItem(value: 'approved', child: Text('Approved')),
                DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MonthChipControl extends StatelessWidget {
  const _MonthChipControl({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _CompOffPalette.surfaceContainerLowest,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _CompOffPalette.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 16,
                    color: _CompOffPalette.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _CompOffPalette.onSurface,
                          ).copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: _CompOffPalette.onSurfaceVariant,
            ),
          ],
        ),
      ),
    ),
  );
}

class _CompOffRecordCard extends StatelessWidget {
  const _CompOffRecordCard({required this.record, required this.onView});

  final AdminCompOffRequestModel record;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final badge = _StatusStyle.forValue(record.status);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: BoxDecoration(
        color: _CompOffPalette.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _CompOffPalette.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: _CompOffPalette.outlineVariant),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: _CompOffPalette.secondaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          record.initials,
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _CompOffPalette.onSecondaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              record.employeeName,
                              style: portalText(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _CompOffPalette.onSurface,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _CompOffPalette.surfaceContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                record.employeeId,
                                style: portalText(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                  color: _CompOffPalette.onSurfaceVariant,
                                ).copyWith(fontFamily: 'monospace'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badge.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: badge.dot,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        record.status,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: badge.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _CompOffPalette.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _CompOffPalette.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EXTRA DAY',
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: _CompOffPalette.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          record.extraDayShort,
                          style:
                              portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _CompOffPalette.onSurface,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          record.extraHours,
                          style:
                              portalText(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _CompOffPalette.success,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _CompOffPalette.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _CompOffPalette.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEAVE DETAILS',
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: _CompOffPalette.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          record.leaveLabel,
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _CompOffPalette.primary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          record.leaveDate,
                          style:
                              portalText(
                                fontSize: 11.5,
                                color: _CompOffPalette.onSurfaceVariant,
                              ).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: _CompOffPalette.outlineVariant),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.actionTime,
                        style:
                            portalText(
                              fontSize: 11.5,
                              color: _CompOffPalette.onSurface,
                            ).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      Text(
                        record.approverText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: badge.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Material(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      onTap: onView,
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: _CompOffPalette.outlineVariant,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.visibility_outlined,
                          size: 17,
                          color: Color(0xFF475569),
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
    );
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.background,
    required this.foreground,
    required this.dot,
    required this.accentText,
  });

  final Color background;
  final Color foreground;
  final Color dot;
  final Color accentText;

  static _StatusStyle forValue(String status) =>
      switch (status.trim().toLowerCase()) {
        'approved' => const _StatusStyle(
          background: _CompOffPalette.successContainer,
          foreground: _CompOffPalette.onSuccessContainer,
          dot: _CompOffPalette.success,
          accentText: _CompOffPalette.success,
        ),
        'rejected' => const _StatusStyle(
          background: _CompOffPalette.errorContainer,
          foreground: _CompOffPalette.onErrorContainer,
          dot: _CompOffPalette.error,
          accentText: _CompOffPalette.error,
        ),
        _ => const _StatusStyle(
          background: _CompOffPalette.warningContainer,
          foreground: _CompOffPalette.onWarningContainer,
          dot: _CompOffPalette.warning,
          accentText: _CompOffPalette.warning,
        ),
      };
}

class _CompOffEmptyState extends StatelessWidget {
  const _CompOffEmptyState({required this.onReset});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: _CompOffPalette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _CompOffPalette.outlineVariant),
    ),
    child: Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: _CompOffPalette.surfaceContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.inbox_outlined,
            size: 24,
            color: _CompOffPalette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'No matching comp-off records',
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _CompOffPalette.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Try clearing your search or switching status tabs.',
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 12,
            color: _CompOffPalette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: onReset,
          style: OutlinedButton.styleFrom(
            backgroundColor: _CompOffPalette.surfaceContainerLow,
            foregroundColor: _CompOffPalette.onSurface,
            side: const BorderSide(color: _CompOffPalette.outlineVariant),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            'Reset Filters',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _CompOffPalette.onSurface,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CompOffErrorState extends StatelessWidget {
  const _CompOffErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: _CompOffPalette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _CompOffPalette.outlineVariant),
    ),
    child: Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: _CompOffPalette.errorContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.wifi_off_rounded,
            size: 24,
            color: _CompOffPalette.error,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Failed to Load Comp-off Requests',
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _CompOffPalette.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 12,
            color: _CompOffPalette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: onRetry,
          style: OutlinedButton.styleFrom(
            backgroundColor: _CompOffPalette.surfaceContainerLow,
            foregroundColor: _CompOffPalette.onSurface,
            side: const BorderSide(color: _CompOffPalette.outlineVariant),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Retry',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _CompOffPalette.onSurface,
            ),
          ),
        ),
      ],
    ),
  );
}

String _monthChipLabel(DateTime month) {
  const abbr = [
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
  return '${abbr[month.month - 1]} ${month.year}';
}

class _CompOffMonthPickerSheet extends StatefulWidget {
  const _CompOffMonthPickerSheet({required this.selectedMonth});

  final DateTime selectedMonth;

  @override
  State<_CompOffMonthPickerSheet> createState() =>
      _CompOffMonthPickerSheetState();
}

class _CompOffMonthPickerSheetState extends State<_CompOffMonthPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.selectedMonth.year;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const months = [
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: PortalColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: PortalColors.brandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    size: 19,
                    color: PortalColors.brand,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Month',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      Text(
                        'Current month or an earlier month',
                        style: portalText(
                          fontSize: 11.5,
                          color: PortalColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: PortalColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: PortalColors.brand,
                ),
                Text(
                  '$_year',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
                IconButton(
                  onPressed: _year < now.year
                      ? () => setState(() => _year++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: _year < now.year
                      ? PortalColors.brand
                      : PortalColors.border,
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: months.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.35,
              ),
              itemBuilder: (_, index) {
                final month = index + 1;
                final unavailable =
                    _year > now.year ||
                    (_year == now.year && month > now.month);
                final selected =
                    _year == widget.selectedMonth.year &&
                    month == widget.selectedMonth.month;
                return Material(
                  color: selected
                      ? PortalColors.brand
                      : unavailable
                      ? const Color(0xFFF1F3F7)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: unavailable
                        ? null
                        : () => Navigator.pop(context, DateTime(_year, month)),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? PortalColors.brand
                              : unavailable
                              ? const Color(0xFFE5E7EB)
                              : PortalColors.border,
                        ),
                      ),
                      child: Text(
                        months[index],
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : unavailable
                              ? const Color(0xFFB6BFCC)
                              : PortalColors.heading,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CompOffDetailSheet extends StatelessWidget {
  const _CompOffDetailSheet({required this.record});
  final AdminCompOffRequestModel record;

  @override
  Widget build(BuildContext context) {
    final badge = _StatusStyle.forValue(record.status);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        'Comp-off Record',
                        style: portalText(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: _CompOffPalette.onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _CompOffPalette.surfaceContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#${record.id}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _CompOffPalette.onSurfaceVariant,
                            ).copyWith(fontFamily: 'monospace'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: _CompOffPalette.surfaceContainer,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: _CompOffPalette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DetailInfoRow(
              label: 'Employee',
              value: '${record.employeeName} (${record.employeeId})',
              valueWeight: FontWeight.w600,
              valueSize: 15,
            ),
            const SizedBox(height: 12),
            _DetailInfoRow(
              label: 'Extra Day Worked',
              value: record.extraDayFull,
              tabular: true,
            ),
            const SizedBox(height: 12),
            _DetailInfoRow(
              label: 'Logged Hours',
              value: record.extraHours,
              valueColor: _CompOffPalette.success,
              valueWeight: FontWeight.w600,
              valueSize: 12,
              tabular: true,
            ),
            const SizedBox(height: 12),
            _DetailInfoRow(
              label: 'Leave Date',
              value: record.leaveDate,
              tabular: true,
            ),
            const SizedBox(height: 12),
            _DetailInfoRow(
              label: 'Approval',
              value: record.approverText,
              valueColor: badge.accentText,
              valueWeight: FontWeight.w600,
              valueSize: 12,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: _CompOffPalette.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Close',
                style: portalText(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.valueWeight = FontWeight.w400,
    this.valueSize = 14,
    this.tabular = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final FontWeight valueWeight;
  final double valueSize;
  final bool tabular;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _CompOffPalette.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _CompOffPalette.outlineVariant),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _CompOffPalette.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style:
                portalText(
                  fontSize: valueSize,
                  fontWeight: valueWeight,
                  color: valueColor ?? _CompOffPalette.onSurface,
                ).copyWith(
                  fontFeatures: tabular
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
          ),
        ),
      ],
    ),
  );
}

class _CompOffRequestsShimmer extends StatelessWidget {
  const _CompOffRequestsShimmer();

  @override
  Widget build(BuildContext context) => const Shimmer(
    baseColor: Color(0xFFE4E1EF),
    highlightColor: Color(0xFFF8F7FC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShimmerBox(width: double.infinity, height: 186, radius: 20),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 48, radius: 16),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 44, radius: 16)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 44, radius: 16)),
          ],
        ),
        SizedBox(height: 16),
        Row(
          children: [
            ShimmerBox(width: 28, height: 28, radius: 12),
            SizedBox(width: 8),
            ShimmerBox(width: 160, height: 16, radius: 6),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(width: double.infinity, height: 136, radius: 14),
        SizedBox(height: 8),
        ShimmerBox(width: double.infinity, height: 136, radius: 14),
      ],
    ),
  );
}
