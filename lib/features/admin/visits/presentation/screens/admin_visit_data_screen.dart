import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class AdminVisitDataScreen extends StatefulWidget {
  const AdminVisitDataScreen({super.key});

  @override
  State<AdminVisitDataScreen> createState() => _AdminVisitDataScreenState();
}

class _AdminVisitDataScreenState extends State<AdminVisitDataScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _hasMonthFilter = false;

  static const _employees = <_VisitEmployee>[
    _VisitEmployee(
      'Sanjay Tomar',
      'TH063',
      3,
      'Client Follow-up Call',
      '16 Dec · 11:30 AM',
      'Pending',
    ),
    _VisitEmployee(
      'Manager Kumar',
      'TH029',
      1,
      'New client visit',
      '13 Dec · 02:15 PM',
      'Lead',
    ),
    _VisitEmployee(
      'Kardam Kumar',
      'TH012',
      3,
      'Site follow-up',
      '11 Dec · 10:00 AM',
      'Completed',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _monthLabel =>
      MaterialLocalizations.of(context).formatMonthYear(_month);

  String get _selectedMonthName => const [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ][_month.month - 1];

  List<_VisitEmployee> get _filteredEmployees {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _employees;
    return _employees
        .where(
          (employee) =>
              employee.name.toLowerCase().contains(query) ||
              employee.id.toLowerCase().contains(query),
        )
        .toList();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _pickMonth() async {
    final pickedMonth = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MonthPickerSheet(selectedMonth: _month.month),
    );
    if (pickedMonth != null) {
      setState(() {
        _month = DateTime(_month.year, pickedMonth);
        _hasMonthFilter = true;
      });
    }
  }

  void _clearMonthFilter() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month);
      _hasMonthFilter = false;
    });
  }

  void _showEmployeeDetails(_VisitEmployee employee) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) =>
          _VisitDetailsSheet(employee: employee, monthLabel: _monthLabel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final employees = _filteredEmployees;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PortalSystemUi.darkStatusBar,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: const Color(0xFFF3F2F7),
        drawer: const HomeSideDrawer(),
        drawerScrimColor: PortalColors.brand.withValues(alpha: .28),
        body: PortalSafeArea(
          bottom: false,
          statusBarColor: PortalColors.brand,
          child: Column(
            children: [
              _TopBar(onMenuTap: () => _scaffoldKey.currentState?.openDrawer()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _OutlinedAction(
                            icon: Icons.calendar_month_rounded,
                            label: _hasMonthFilter ? _selectedMonthName : 'Month',
                            onTap: _pickMonth,
                            onClear: _hasMonthFilter ? _clearMonthFilter : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FilledAction(
                            icon: Icons.track_changes_rounded,
                            label: 'Set Target',
                            color: PortalColors.brand,
                            onTap: () => _showMessage(
                              'Target settings will be connected with the visits API.',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _VisitStats(),
                    const SizedBox(height: 10),
                    _ExportAction(
                      onTap: () => _showMessage(
                        'Export for $_monthLabel is being prepared.',
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: PortalColors.brandTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.groups_rounded,
                            color: PortalColors.brand,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Employee Visit Summary',
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                        ),
                        _CountBadge(count: employees.length),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _SearchField(
                      controller: _searchController,
                      onChanged: () => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    if (employees.isEmpty)
                      const _EmptyState()
                    else ...[
                      for (final employee in employees) ...[
                        _EmployeeVisitCard(
                          employee: employee,
                          monthLabel: _monthLabel,
                          onView: () => _showEmployeeDetails(employee),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ],
                ),
              ),
            ],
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onMenuTap});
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
                'Visits & Calls Summary',
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Monthly overview',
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

class _VisitStats extends StatelessWidget {
  const _VisitStats();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: PortalColors.brand,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL VISITS',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFE8E5F8),
                    letterSpacing: .7,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '7',
                      style: portalText(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Text(
                        'this month',
                        style: portalText(
                          fontSize: 12,
                          color: const Color(0xFFE8E5F8),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.person_pin_circle_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      const Row(
        children: [
          Expanded(
            child: _SmallStat(
              'PENDING',
              '6',
              'follow-up',
              Icons.pending_actions_rounded,
              Color(0xFFB45309),
              Color(0xFFFEF3C7),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _SmallStat(
              'LEADS',
              '1',
              'positive',
              Icons.trending_up_rounded,
              Color(0xFF15803D),
              Color(0xFFDCFCE7),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _SmallStat(
              'REJECTED',
              '0',
              'declined',
              Icons.cancel_rounded,
              Color(0xFFBA1A1A),
              Color(0xFFFFDAD6),
            ),
          ),
        ],
      ),
    ],
  );
}

class _SmallStat extends StatelessWidget {
  const _SmallStat(
    this.title,
    this.value,
    this.subtitle,
    this.icon,
    this.color,
    this.tint,
  );
  final String title, value, subtitle;
  final IconData icon;
  final Color color, tint;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: PortalColors.border),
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
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.muted,
                ),
              ),
            ),
            Container(
              width: 23,
              height: 23,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: portalText(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        Text(
          subtitle,
          style: portalText(fontSize: 10, color: PortalColors.muted),
        ),
      ],
    ),
  );
}

class _EmployeeVisitCard extends StatelessWidget {
  const _EmployeeVisitCard({
    required this.employee,
    required this.monthLabel,
    required this.onView,
  });
  final _VisitEmployee employee;
  final String monthLabel;
  final VoidCallback onView;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: PortalColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _Avatar(name: employee.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    employee.name,
                    style: portalText(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${employee.id} · #${employee.rank}',
                    style: portalText(
                      fontSize: 11.5,
                      color: PortalColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: PortalColors.brandTint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${employee.visits} ${employee.visits == 1 ? 'visit' : 'visits'}',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.brand,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Active · $monthLabel',
              style: portalText(fontSize: 11.5, color: PortalColors.muted),
            ),
            TextButton.icon(
              onPressed: onView,
              icon: const Icon(Icons.visibility_rounded, size: 16),
              label: const Text('View'),
              style: TextButton.styleFrom(
                foregroundColor: PortalColors.brand,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _VisitDetailsSheet extends StatelessWidget {
  const _VisitDetailsSheet({required this.employee, required this.monthLabel});
  final _VisitEmployee employee;
  final String monthLabel;

  @override
  Widget build(BuildContext context) {
    final activities = List.generate(
      employee.visits,
      (index) => index == 0
          ? _VisitDetail(
              employee.activity,
              employee.activityTime,
              employee.status,
            )
          : _VisitDetail(
              'Client follow-up visit',
              '${18 - index} Dec · 10:30 AM',
              'Pending',
            ),
    );
    final maxHeight = MediaQuery.sizeOf(context).height * .82;
    final contentHeight = 160.0 + (activities.length * 122.0);
    return SafeArea(
      top: false,
      child: SizedBox(
        height: contentHeight > maxHeight ? maxHeight : contentHeight,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              decoration: const BoxDecoration(
                color: PortalColors.brand,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${employee.name} — Visit Details',
                          style: portalText(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$monthLabel · ${employee.visits} ${employee.visits == 1 ? 'visit' : 'visits'}',
                          style: portalText(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: .8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              color: const Color(0xFFF8F8FA),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _DetailCount(
                    'Total',
                    '${employee.visits}',
                    PortalColors.brand,
                  ),
                  _DetailCount(
                    'Pending',
                    '${employee.status == 'Pending' ? employee.visits : employee.visits - 1}',
                    const Color(0xFFD97706),
                  ),
                  _DetailCount(
                    'Lead',
                    employee.status == 'Lead' ? '1' : '0',
                    const Color(0xFF059669),
                  ),
                  _DetailCount('Rejected', '0', PortalColors.red),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: activities.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) => _MobileVisitCard(
                  number: index + 1,
                  detail: activities[index],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailCount extends StatelessWidget {
  const _DetailCount(this.label, this.value, this.color);
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: portalText(fontSize: 10.5, color: PortalColors.muted)),
      const SizedBox(height: 2),
      Text(
        value,
        style: portalText(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    ],
  );
}

class _VisitDetail {
  const _VisitDetail(this.title, this.time, this.status);
  final String title, time, status;
}

class _MobileVisitCard extends StatelessWidget {
  const _MobileVisitCard({required this.number, required this.detail});
  final int number;
  final _VisitDetail detail;
  @override
  Widget build(BuildContext context) {
    final pending = detail.status == 'Pending';
    final lead = detail.status == 'Lead';
    final color = lead
        ? const Color(0xFF15803D)
        : pending
        ? const Color(0xFFB45309)
        : PortalColors.brand;
    final tint = lead
        ? const Color(0xFFDCFCE7)
        : pending
        ? const Color(0xFFFEF3C7)
        : PortalColors.brandTint;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: PortalColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PortalColors.brandTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$number',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: PortalColors.brand,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.title,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail.time,
                  style: portalText(fontSize: 11.5, color: PortalColors.muted),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Location captured',
                      style: portalText(
                        fontSize: 11,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              detail.status,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: PortalColors.brand,
      shape: BoxShape.circle,
    ),
    child: Text(
      name[0].toUpperCase(),
      style: portalText(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      color: PortalColors.brandTint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      '$count',
      style: portalText(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: PortalColors.brand,
      ),
    ),
  );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search_rounded, color: PortalColors.muted),
      hintText: 'Search by employee name or ID...',
      hintStyle: portalText(fontSize: 13, color: PortalColors.muted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: PortalColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: PortalColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: PortalColors.brand, width: 1.3),
      ),
    ),
  );
}

class _OutlinedAction extends StatelessWidget {
  const _OutlinedAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onClear,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: PortalColors.brand.withValues(alpha: .20)),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: PortalColors.brand.withValues(alpha: .08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: PortalColors.brandTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 15, color: PortalColors.brand),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.heading,
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: PortalColors.muted,
                  ),
                ),
              )
            else
              const Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: PortalColors.muted,
              ),
          ],
        ),
      ),
    ),
  );
}

class _FilledAction extends StatelessWidget {
  const _FilledAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: .82)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .26),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ExportAction extends StatelessWidget {
  const _ExportAction({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: PortalColors.brand.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: PortalColors.brand.withValues(alpha: .34)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: PortalColors.brand.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.file_download_outlined,
                size: 17,
                color: PortalColors.brand,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              'Export Visit Report',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: PortalColors.brand,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: PortalColors.brand,
            ),
          ],
        ),
      ),
    ),
  );
}

class _MonthPickerSheet extends StatelessWidget {
  const _MonthPickerSheet({required this.selectedMonth});
  final int selectedMonth;

  static const _months = [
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

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: PortalColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Select month',
              style: portalText(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: PortalColors.heading,
              ),
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: 2.25,
            ),
            itemCount: _months.length,
            itemBuilder: (_, index) {
              final active = selectedMonth == index + 1;
              return Material(
                color: active ? PortalColors.brand : PortalColors.brandTint,
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  onTap: () => Navigator.pop(context, index + 1),
                  borderRadius: BorderRadius.circular(11),
                  child: Center(
                    child: Text(
                      _months[index],
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : PortalColors.brand,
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: PortalColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.person_search_rounded,
          color: PortalColors.muted,
          size: 32,
        ),
        const SizedBox(height: 10),
        Text(
          'No matching employees',
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: PortalColors.heading,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Try another name or employee ID.',
          style: portalText(fontSize: 12, color: PortalColors.muted),
        ),
      ],
    ),
  );
}

class _VisitEmployee {
  const _VisitEmployee(
    this.name,
    this.id,
    this.visits,
    this.activity,
    this.activityTime,
    this.status,
  );
  final String name, id, activity, activityTime, status;
  final int visits;
  int get rank => _AdminVisitDataScreenState._employees.indexOf(this) + 1;
}
