import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/visits/presentation/bloc/visits_cubit.dart';
import 'package:timelay_health/features/visits/presentation/bloc/visits_state.dart';
import 'package:timelay_health/features/visits/presentation/models/visit_ui_model.dart';
import 'package:timelay_health/features/visits/presentation/widgets/add_visit_sheet.dart';
import 'package:timelay_health/features/visits/presentation/widgets/my_target_sheet.dart';
import 'package:timelay_health/features/visits/domain/failures/visit_failure.dart';
import 'package:timelay_health/features/holidays/presentation/widgets/top_calendar_button.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VisitsCubit()..load(),
      child: const _VisitsView(),
    );
  }
}

class _VisitsView extends StatefulWidget {
  const _VisitsView();

  @override
  State<_VisitsView> createState() => _VisitsViewState();
}

class _VisitsViewState extends State<_VisitsView> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _search = TextEditingController();
  bool _calendarView = false;
  _CalendarRange _calendarRange = _CalendarRange.month;
  late DateTime _calendarMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  DateTime _monthFromLabel(String label) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final parts = label.trim().split(' ');
    if (parts.length >= 2) {
      final month = months.indexOf(parts[0]);
      final year = int.tryParse(parts[1]);
      if (month >= 0 && year != null) return DateTime(year, month + 1);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void _shiftCalendar(int delta, String filterMonth) {
    DateTime nextDate;
    switch (_calendarRange) {
      case _CalendarRange.week:
        nextDate = _selectedDate.add(Duration(days: 7 * delta));
      case _CalendarRange.day:
        nextDate = _selectedDate.add(Duration(days: delta));
      case _CalendarRange.month:
        final base = (filterMonth.isNotEmpty && filterMonth != 'All Months')
            ? _monthFromLabel(filterMonth)
            : _calendarMonth;
        final nextMonth = DateTime(base.year, base.month + delta);
        final days = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        final day = _selectedDate.day > days ? days : _selectedDate.day;
        nextDate = DateTime(nextMonth.year, nextMonth.month, day);
    }
    setState(() {
      _selectedDate = nextDate;
      _calendarMonth = DateTime(nextDate.year, nextDate.month);
    });
    if (filterMonth.isNotEmpty && filterMonth != 'All Months') {
      final label = VisitUiMapper.monthLabel(nextDate);
      if (label != null && label != filterMonth) {
        context.read<VisitsCubit>().setMonth(label);
      }
    }
  }

  void _selectCalendarDay(DateTime date) {
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _calendarMonth = DateTime(date.year, date.month);
    });
  }

  Future<void> _confirmDelete(BuildContext context, VisitUiModel visit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<VisitsCubit>().deleteVisit(visit.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visit deleted successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is VisitFailure ? e.message : 'Failed to delete visit.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: PortalColors.background,
      drawer: const HomeSideDrawer(),
      drawerScrimColor: PortalColors.brand.withValues(alpha: 0.28),
      body: PortalSafeArea(
        bottom: false,
        child: Column(
          children: [
            _VisitsAppBar(
              onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Expanded(
              child: BlocBuilder<VisitsCubit, VisitsState>(
                builder: (context, state) {
                  final loading = (state is VisitsInitial ||
                          state is VisitsLoading) &&
                      state.visits.isEmpty;

                  if (loading) {
                    return const ColoredBox(
                      color: PortalColors.background,
                      child: VisitsShimmer(),
                    );
                  }

                  return RefreshIndicator(
                    color: PortalColors.purple,
                    onRefresh: () =>
                        context.read<VisitsCubit>().load(keepExisting: true),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        if (state is VisitsFailureState && state.visits.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                            child: Text(
                              state.message,
                              textAlign: TextAlign.center,
                              style: portalText(
                                fontSize: 12,
                                color: PortalColors.muted,
                              ),
                            ),
                          ),
                        const _VisitActionsRow(),
                        _StatCardsRow(stats: state.stats),
                        const _VisitInfoBox(),
                        _FiltersCard(
                          search: _search,
                          month: state.month.isEmpty
                              ? (VisitUiMapper.monthLabel(DateTime.now()) ??
                                    'All Months')
                              : state.month,
                          monthOptions: state.monthOptions,
                          status: state.status,
                          onSearch: (v) =>
                              context.read<VisitsCubit>().setSearch(v),
                          onMonth: (v) =>
                              context.read<VisitsCubit>().setMonth(v),
                          onStatus: (v) =>
                              context.read<VisitsCubit>().setStatus(v),
                        ),
                        _VisitRecordsSection(
                          visits: state.visits,
                          calendarView: _calendarView,
                          calendarRange: _calendarRange,
                          calendarMonth:
                              (state.month.isNotEmpty &&
                                  state.month != 'All Months')
                              ? _monthFromLabel(state.month)
                              : _calendarMonth,
                          selectedDate: _selectedDate,
                          onToggleView: (calendar) =>
                              setState(() => _calendarView = calendar),
                          onRangeChanged: (range) =>
                              setState(() => _calendarRange = range),
                          onPrev: () => _shiftCalendar(-1, state.month),
                          onNext: () => _shiftCalendar(1, state.month),
                          onSelectDate: _selectCalendarDay,
                          onEdit: (visit) =>
                              showAddVisitSheet(context, visit: visit),
                          onDelete: (visit) => _confirmDelete(context, visit),
                          onAddVisit: () => showAddVisitSheet(context),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: EmployeeBottomNav(
        currentIndex: 3,
        onTap: (i) => EmployeeHomeShell.goToTab(context, i),
      ),
    );
  }
}

class _VisitActionsRow extends StatelessWidget {
  const _VisitActionsRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 36,
              child: OutlinedButton.icon(
                onPressed: () => showMyTargetSheet(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF26204A),
                  backgroundColor: const Color(0xFFF3F2F8),
                  side: const BorderSide(color: Color(0xFFD9D6E8)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  padding: EdgeInsets.zero,
                ),
                icon: SvgPicture.asset(
                  'assets/icons/visits/target/ic_target_purple.svg',
                  width: 12,
                  height: 12,
                ),
                label: Text(
                  'View Targets',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF26204A),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF26204A), Color(0xFF4B4285)],
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => showAddVisitSheet(context),
                    borderRadius: BorderRadius.circular(11),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add, size: 14, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          'Add Visit',
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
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

class _VisitsAppBar extends StatelessWidget {
  const _VisitsAppBar({required this.onMenuTap});

  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PortalColors.surface,
        border: const Border(bottom: BorderSide(color: PortalColors.border)),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onMenuTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 36,
              height: 36,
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'My Visits',
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                    letterSpacing: 0.1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Field visits and location logs',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11.5,
                    color: PortalColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const TopNotificationButton(),
          const SizedBox(width: 12),
          const TopCalendarButton(),
        ],
      ),
    );
  }
}

class _StatCardsRow extends StatelessWidget {
  const _StatCardsRow({required this.stats});

  final VisitStatsUiModel stats;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final items = [
      _StatItem(
        label: 'PENDING',
        value: '${stats.pending}',
        subtitle: 'needs follow-up',
        iconBg: const Color(0xFFE7F7F0),
        iconAsset: 'assets/icons/visits/ic_stat_pending.svg',
        valueColor: PortalColors.green,
      ),
      _StatItem(
        label: 'LEADS',
        value: '${stats.leads}',
        subtitle: 'positive outcomes',
        iconBg: const Color(0xFFFDF3E3),
        iconAsset: 'assets/icons/visits/ic_stat_leads.svg',
        valueColor: PortalColors.orange,
      ),
      _StatItem(
        label: 'REJECTED',
        value: '${stats.rejected}',
        subtitle: 'not interested',
        iconBg: const Color(0xFFEAF1FD),
        iconAsset: 'assets/icons/visits/ic_stat_rejected.svg',
        valueColor: const Color(0xFF3B6FE0),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          _TotalVisitsHeroCard(total: stats.total),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Expanded(child: _StatCard(item: items[i])),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalVisitsHeroCard extends StatelessWidget {
  const _TotalVisitsHeroCard({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: PortalColors.brandGradient,
        ),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              'assets/icons/visits/ic_stat_visits.svg',
              width: 20,
              height: 20,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TOTAL VISITS',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.78),
                    letterSpacing: 0.8,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Field activity this month',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.92),
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 88),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$total',
                style: portalText(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem {
  const _StatItem({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.iconBg,
    required this.iconAsset,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color iconBg;
  final String iconAsset;
  final Color valueColor;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.item});

  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 7, 7),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x061C1B29),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: item.iconBg,
              borderRadius: BorderRadius.circular(7),
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(item.iconAsset, width: 10, height: 10),
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: PortalColors.muted,
              letterSpacing: 0.3,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: item.valueColor,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            item.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 8,
              fontWeight: FontWeight.w400,
              color: PortalColors.muted,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitInfoBox extends StatefulWidget {
  const _VisitInfoBox();

  @override
  State<_VisitInfoBox> createState() => _VisitInfoBoxState();
}

class _VisitInfoBoxState extends State<_VisitInfoBox> {
  static const _bg = Color(0xFFEFF4FE);
  static const _border = Color(0xFFD7E5FB);
  static const _labelBlue = Color(0xFF3B6FE0);

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/visits/ic_stat_visits.svg',
                          colorFilter: const ColorFilter.mode(
                            _labelBlue,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Visit Records',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _labelBlue,
                                height: 15 / 12.5,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Track visits, interactions, and follow-ups',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: portalText(
                                fontSize: 10.5,
                                color: PortalColors.muted,
                                height: 13 / 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: _labelBlue,
                        ),
                      ),
                    ],
                  ),
                  if (_expanded) ...[
                    const SizedBox(height: 10),
                    Container(height: 1, color: _border),
                    const SizedBox(height: 10),
                    const _VisitInfoRow(
                      label: 'Visit Records: ',
                      body:
                          'Track your business visits, client interactions, and call records with location tracking.',
                    ),
                    const SizedBox(height: 8),
                    const _VisitInfoRow(
                      label: '',
                      body:
                          'Add new visits to track your sales activities and follow-ups with targets.',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VisitInfoRow extends StatelessWidget {
  const _VisitInfoRow({required this.label, required this.body});

  final String label;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline_rounded,
            size: 15,
            color: _VisitInfoBoxState._labelBlue,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (label.isNotEmpty)
                  TextSpan(
                    text: label,
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _VisitInfoBoxState._labelBlue,
                      height: 16 / 11.5,
                    ),
                  ),
                TextSpan(
                  text: body,
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: PortalColors.secondaryText,
                    height: 16 / 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FiltersCard extends StatelessWidget {
  const _FiltersCard({
    required this.search,
    required this.month,
    required this.monthOptions,
    required this.status,
    required this.onSearch,
    required this.onMonth,
    required this.onStatus,
  });

  final TextEditingController search;
  final String month;
  final List<String> monthOptions;
  final String status;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onMonth;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.filter_alt_outlined,
                size: 16,
                color: PortalColors.heading,
              ),
              const SizedBox(width: 4),
              Text(
                'Filters',
                style: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.heading,
                  height: 16 / 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Filter by month, status, or search by center / client name.',
            style: portalText(
              fontSize: 10.5,
              color: PortalColors.muted,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'SEARCH',
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: PortalColors.muted,
              letterSpacing: 0.3,
              height: 13 / 10.5,
            ),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: search,
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: 'Center, client or contact..',
              hintStyle: portalText(
                fontSize: 12,
                color: PortalColors.muted,
                height: 15 / 12,
              ),
              filled: true,
              fillColor: PortalColors.background,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 11,
              ),
              border: _border(),
              enabledBorder: _border(),
              focusedBorder: _border(PortalColors.purple),
            ),
            style: portalText(
              fontSize: 12,
              color: PortalColors.heading,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DropdownLook(
                  label: 'MONTH',
                  value: month,
                  hint: 'All Months',
                  options: monthOptions,
                  onChanged: onMonth,
                  onClear: month != 'All Months'
                      ? () => onMonth('All Months')
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DropdownLook(
                  label: 'STATUS',
                  value: status,
                  hint: 'All Status',
                  options: const ['All Status', 'Pending', 'Lead', 'Rejected'],
                  onChanged: onStatus,
                  onClear: status != 'All Status'
                      ? () => onStatus('All Status')
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _border([Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: color ?? PortalColors.border),
    );
  }
}

class _DropdownLook extends StatelessWidget {
  const _DropdownLook({
    required this.label,
    required this.value,
    required this.hint,
    required this.options,
    required this.onChanged,
    this.onClear,
  });

  final String label;
  final String value;
  final String hint;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final isDefault = value == hint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: PortalColors.muted,
            letterSpacing: 0.3,
            height: 12 / 10,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 36,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: BoxDecoration(
            color: PortalColors.background,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: PortalColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  onSelected: onChanged,
                  offset: const Offset(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  itemBuilder: (_) => [
                    for (final o in options)
                      PopupMenuItem(
                        value: o,
                        child: Text(
                          o,
                          style: portalText(
                            fontSize: 12,
                            color: PortalColors.heading,
                          ),
                        ),
                      ),
                  ],
                  child: SizedBox(
                    height: 36,
                    width: double.infinity,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: isDefault
                              ? PortalColors.muted
                              : PortalColors.heading,
                          height: 15 / 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (onClear != null)
                InkWell(
                  onTap: onClear,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: PortalColors.muted,
                    ),
                  ),
                )
              else
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: PortalColors.muted,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _CalendarRange { month, week, day }

class _VisitRecordsSection extends StatelessWidget {
  const _VisitRecordsSection({
    required this.visits,
    required this.calendarView,
    required this.calendarRange,
    required this.calendarMonth,
    required this.selectedDate,
    required this.onToggleView,
    required this.onRangeChanged,
    required this.onPrev,
    required this.onNext,
    required this.onSelectDate,
    required this.onEdit,
    required this.onDelete,
    required this.onAddVisit,
  });

  final List<VisitUiModel> visits;
  final bool calendarView;
  final _CalendarRange calendarRange;
  final DateTime calendarMonth;
  final DateTime selectedDate;
  final ValueChanged<bool> onToggleView;
  final ValueChanged<_CalendarRange> onRangeChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<VisitUiModel> onEdit;
  final ValueChanged<VisitUiModel> onDelete;
  final VoidCallback onAddVisit;

  DateTime get _selected =>
      DateTime(selectedDate.year, selectedDate.month, selectedDate.day);

  DateTime get _weekStart {
    final d = _selected;
    return d.subtract(Duration(days: (d.weekday + 6) % 7));
  }

  bool _sameDay(DateTime? value, DateTime day) {
    if (value == null) return false;
    final local = value.toLocal();
    return local.year == day.year &&
        local.month == day.month &&
        local.day == day.day;
  }

  List<VisitUiModel> get _visibleVisits {
    switch (calendarRange) {
      case _CalendarRange.week:
        final start = _weekStart;
        final end = start.add(const Duration(days: 6));
        return visits.where((v) {
          final date = v.followedDate?.toLocal();
          if (date == null) return false;
          final day = DateTime(date.year, date.month, date.day);
          return !day.isBefore(start) && !day.isAfter(end);
        }).toList();
      case _CalendarRange.day:
      case _CalendarRange.month:
        return visits
            .where((v) => _sameDay(v.followedDate, _selected))
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleVisits;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: PortalColors.brandTint,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  'assets/icons/visits/ic_stat_visits.svg',
                  width: 15,
                  height: 15,
                  colorFilter: const ColorFilter.mode(
                    PortalColors.brand,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  calendarView ? 'Followed Dates' : 'Visit Records',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _RecordsViewToggle(
            calendarView: calendarView,
            onChanged: onToggleView,
          ),
          const SizedBox(height: 14),
          if (calendarView) ...[
            _FollowedDateCalendar(
              month: calendarMonth,
              selectedDate: _selected,
              range: calendarRange,
              visits: visits,
              onRangeChanged: onRangeChanged,
              onPrev: onPrev,
              onNext: onNext,
              onSelectDate: onSelectDate,
            ),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: PortalColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PortalColors.border),
                ),
                child: Text(
                  calendarRange == _CalendarRange.week
                      ? 'No followed visits this week.'
                      : 'No followed visits on this date.',
                  textAlign: TextAlign.center,
                  style: portalText(fontSize: 12, color: PortalColors.muted),
                ),
              )
            else
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _VisitRecordCard(
                  record: visible[i],
                  onEdit: () => onEdit(visible[i]),
                  onDelete: () => onDelete(visible[i]),
                ),
              ],
          ] else if (visits.isEmpty)
            _EmptyVisitsCard(onAddVisit: onAddVisit)
          else
            for (var i = 0; i < visits.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _VisitRecordCard(
                record: visits[i],
                onEdit: () => onEdit(visits[i]),
                onDelete: () => onDelete(visits[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _RecordsViewToggle extends StatelessWidget {
  const _RecordsViewToggle({
    required this.calendarView,
    required this.onChanged,
  });

  final bool calendarView;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleChip(
              icon: Icons.view_agenda_rounded,
              label: 'Cards',
              selected: !calendarView,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              icon: Icons.calendar_month_rounded,
              label: 'Calendar',
              selected: calendarView,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: PortalColors.brandGradient,
                )
              : null,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : PortalColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : PortalColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowedDateCalendar extends StatelessWidget {
  const _FollowedDateCalendar({
    required this.month,
    required this.selectedDate,
    required this.range,
    required this.visits,
    required this.onRangeChanged,
    required this.onPrev,
    required this.onNext,
    required this.onSelectDate,
  });

  final DateTime month;
  final DateTime selectedDate;
  final _CalendarRange range;
  final List<VisitUiModel> visits;
  final ValueChanged<_CalendarRange> onRangeChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelectDate;

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weekNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  DateTime get _weekStart =>
      selectedDate.subtract(Duration(days: (selectedDate.weekday + 6) % 7));

  int _countForDate(DateTime day) {
    var count = 0;
    for (final visit in visits) {
      final date = visit.followedDate?.toLocal();
      if (date == null) continue;
      if (date.year == day.year &&
          date.month == day.month &&
          date.day == day.day) {
        count++;
      }
    }
    return count;
  }

  String get _title {
    switch (range) {
      case _CalendarRange.week:
        final start = _weekStart;
        final end = start.add(const Duration(days: 6));
        return '${start.day} ${_monthNames[start.month - 1].substring(0, 3)} – ${end.day} ${_monthNames[end.month - 1].substring(0, 3)}';
      case _CalendarRange.day:
        return '${_dayNames[selectedDate.weekday - 1]}, ${selectedDate.day} ${_monthNames[selectedDate.month - 1]}';
      case _CalendarRange.month:
        return '${_monthNames[month.month - 1]} ${month.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PortalColors.border),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _RangeSwitch(range: range, onChanged: onRangeChanged),
          const SizedBox(height: 12),
          Row(
            children: [
              _CalendarNavBtn(icon: Icons.chevron_left_rounded, onTap: onPrev),
              Expanded(
                child: Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              _CalendarNavBtn(icon: Icons.chevron_right_rounded, onTap: onNext),
            ],
          ),
          const SizedBox(height: 12),
          if (range == _CalendarRange.month) _buildMonth(),
          if (range == _CalendarRange.week) _buildWeek(),
          if (range == _CalendarRange.day) _buildDay(),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: PortalColors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Followed date',
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: PortalColors.secondaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonth() {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (first.weekday + 6) % 7;
    final rows = ((leading + daysInMonth) / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: [
        Row(
          children: [
            for (final d in _weekdays)
              Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.muted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsets.only(bottom: r == rows - 1 ? 0 : 4),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _FollowedDayCell(
                      index: r * 7 + c,
                      leading: leading,
                      daysInMonth: daysInMonth,
                      selectedDate: selectedDate,
                      today: today,
                      month: month,
                      countForDate: _countForDate,
                      onSelectDate: onSelectDate,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildWeek() {
    final start = _weekStart;
    final today = DateTime.now();
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _WeekDayChip(
              date: start.add(Duration(days: i)),
              label: _weekNames[i],
              selectedDate: selectedDate,
              today: today,
              count: _countForDate(start.add(Duration(days: i))),
              onTap: onSelectDate,
            ),
          ),
      ],
    );
  }

  Widget _buildDay() {
    final count = _countForDate(selectedDate);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: PortalColors.brandGradient,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            _dayNames[selectedDate.weekday - 1],
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${selectedDate.day}',
            style: portalText(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_monthNames[selectedDate.month - 1]} ${selectedDate.year}',
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              count == 1 ? '1 followed visit' : '$count followed visits',
              style: portalText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch({required this.range, required this.onChanged});

  final _CalendarRange range;
  final ValueChanged<_CalendarRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: PortalColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final item in _CalendarRange.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: range == item
                        ? PortalColors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: range == item
                        ? [
                            BoxShadow(
                              color: PortalColors.brand.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    item == _CalendarRange.month
                        ? 'Month'
                        : item == _CalendarRange.week
                        ? 'Week'
                        : 'Day',
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: range == item
                          ? PortalColors.brand
                          : PortalColors.muted,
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

class _WeekDayChip extends StatelessWidget {
  const _WeekDayChip({
    required this.date,
    required this.label,
    required this.selectedDate,
    required this.today,
    required this.count,
    required this.onTap,
  });

  final DateTime date;
  final String label;
  final DateTime selectedDate;
  final DateTime today;
  final int count;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final selected =
        date.year == selectedDate.year &&
        date.month == selectedDate.month &&
        date.day == selectedDate.day;
    final isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    return GestureDetector(
      onTap: () => onTap(date),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? PortalColors.brand
              : isToday
              ? PortalColors.brandTint
              : PortalColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white.withValues(alpha: 0.8)
                    : PortalColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${date.day}',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : PortalColors.heading,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: count > 0
                    ? (selected ? Colors.white : PortalColors.green)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarNavBtn extends StatelessWidget {
  const _CalendarNavBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: PortalColors.brandTint,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: PortalColors.brand),
      ),
    );
  }
}

class _FollowedDayCell extends StatelessWidget {
  const _FollowedDayCell({
    required this.index,
    required this.leading,
    required this.daysInMonth,
    required this.selectedDate,
    required this.today,
    required this.month,
    required this.countForDate,
    required this.onSelectDate,
  });

  final int index;
  final int leading;
  final int daysInMonth;
  final DateTime selectedDate;
  final DateTime today;
  final DateTime month;
  final int Function(DateTime day) countForDate;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    if (index < leading || index >= leading + daysInMonth) {
      return const SizedBox(height: 40);
    }
    final day = index - leading + 1;
    final date = DateTime(month.year, month.month, day);
    final selected =
        selectedDate.year == date.year &&
        selectedDate.month == date.month &&
        selectedDate.day == date.day;
    final isToday =
        today.year == date.year &&
        today.month == date.month &&
        today.day == date.day;
    final count = countForDate(date);

    return GestureDetector(
      onTap: () => onSelectDate(date),
      child: SizedBox(
        height: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? PortalColors.brand
                    : isToday
                    ? PortalColors.brandTint
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$day',
                style: portalText(
                  fontSize: 12,
                  fontWeight: selected || isToday
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: selected ? Colors.white : PortalColors.heading,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: count > 0
                    ? (selected ? PortalColors.brand : PortalColors.green)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyVisitsCard extends StatelessWidget {
  const _EmptyVisitsCard({required this.onAddVisit});

  final VoidCallback onAddVisit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: PortalColors.brandTint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.location_city_outlined,
              size: 26,
              color: PortalColors.brand,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No Visit Records Found',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: PortalColors.heading,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'There are no visit records recorded for the selected filter.',
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: PortalColors.muted,
            ),
          ),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF26204A), Color(0xFF4B4285)],
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAddVisit,
                borderRadius: BorderRadius.circular(11),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        'Add Visit',
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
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

class _VisitRecordCard extends StatelessWidget {
  const _VisitRecordCard({
    required this.record,
    required this.onEdit,
    required this.onDelete,
  });

  final VisitUiModel record;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _visitedBadge(String visited) {
    if (visited.isEmpty) return '—';
    if (visited.startsWith('5+')) return '5+';
    final match = RegExp(r'^(\d+)').firstMatch(visited);
    if (match != null) return '${match.group(1)}x';
    return visited;
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    if (text.trim().isEmpty || text == '—') return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasRemark = record.remark != '--' && record.remark.trim().isNotEmpty;
    final hasValidPhone = record.phone.trim().isNotEmpty && record.phone != '—';
    final hasValidAddress =
        record.address.trim().isNotEmpty && record.address != '—';
    final visitedLabel = record.visited.trim();
    final visitedBadge = _visitedBadge(visitedLabel);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x061C1B29),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: PortalColors.brand.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.local_hospital_outlined,
                    size: 18,
                    color: PortalColors.brand,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    record.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: record.statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: record.statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        record.status,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: record.statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: PortalColors.border),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 15,
                      color: PortalColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        record.contact,
                        style: portalText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: PortalColors.secondaryText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.replay_rounded,
                      size: 14,
                      color: PortalColors.brandLight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Visited',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: PortalColors.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: visitedLabel.isEmpty ? visitedBadge : visitedLabel,
                      waitDuration: const Duration(milliseconds: 200),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          visitedBadge,
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.brand,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (hasValidPhone) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () =>
                        _copyToClipboard(context, record.phone, 'Phone number'),
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color: PortalColors.green,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            record.phone,
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: PortalColors.heading,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (hasValidAddress) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: PortalColors.brandLight,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          record.address,
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: PortalColors.secondaryText,
                            height: 1.35,
                          ),
                        ),
                      ),
                      if (record.locationExtra != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF1FD),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.my_location_rounded,
                                size: 10,
                                color: Color(0xFF319DF0),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'GPS',
                                style: portalText(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF319DF0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                if (hasRemark) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: PortalColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: PortalColors.border.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.sticky_note_2_outlined,
                            size: 13,
                            color: PortalColors.muted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Remark: ',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: PortalColors.secondaryText,
                                    height: 1.3,
                                  ),
                                ),
                                TextSpan(
                                  text: record.remark,
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: PortalColors.heading,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: PortalColors.border,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: PortalColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        record.date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: PortalColors.heading,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: PortalColors.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: SvgPicture.asset(
                          'assets/icons/visits/ic_edit.svg',
                          width: 14,
                          height: 14,
                          colorFilter: const ColorFilter.mode(
                            PortalColors.brand,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: PortalColors.redTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: SvgPicture.asset(
                          'assets/icons/visits/ic_delete.svg',
                          width: 14,
                          height: 14,
                          colorFilter: const ColorFilter.mode(
                            PortalColors.red,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
