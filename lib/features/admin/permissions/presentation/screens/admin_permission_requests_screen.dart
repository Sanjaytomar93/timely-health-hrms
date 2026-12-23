import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/permissions/data/datasources/admin_permission_remote_datasource.dart';
import 'package:timelay_health/features/admin/permissions/data/models/admin_permission_model.dart';
import 'package:timelay_health/features/admin/permissions/domain/failures/admin_permission_failure.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class AdminPermissionRequestsScreen extends StatefulWidget {
  const AdminPermissionRequestsScreen({super.key});

  @override
  State<AdminPermissionRequestsScreen> createState() =>
      _AdminPermissionRequestsScreenState();
}

class _AdminPermissionRequestsScreenState
    extends State<AdminPermissionRequestsScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  String _status = 'All';
  String _department = 'All Departments';
  String _designation = 'All Designations';
  DateTime? _month;
  final _remote = AdminPermissionRemoteDataSource();
  late final _submitting = <String, PermissionDecision>{};
  Object? _latestLoad;
  List<_PermissionRequest> _requests = [];
  AdminPermissionSummary _summary = const AdminPermissionSummary.empty();
  bool _loading = true;
  String? _error;

  static const _departments = [
    'All Departments',
    'Consultant',
    'Developer',
    'Digital Marketing',
    'Laboratory Medicine',
    'Management',
    'Marketing',
    'Medical',
    'Nursing',
    'Sales',
  ];
  static const _designations = [
    'All Designations',
    'Ai Intern',
    'CFO',
    'Digital Marketing Executive',
    'Doctor',
    'Flutter Developer',
    'General Manager',
    'Graphic Designer',
    'HR Intern',
    'MERN Stack Developer',
    'Manager',
    'Manger',
    'Pharmacist',
    'Phlebotomist',
    'Sales Executive',
    'Senior Marketing Executive',
    'Staff Nurse',
    'Supervisor',
    'Web Developer',
    'clinical dietitian',
  ];
  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _loadPermissions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _monthParameter {
    final month = _month ?? DateTime.now();
    return '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
  }

  Future<void> _loadPermissions() async {
    final load = _latestLoad = Object();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _remote.getPermissions(month: _monthParameter);
      if (!mounted || load != _latestLoad) return;
      setState(() {
        _requests = response.permissions
            .map(_PermissionRequest.fromApi)
            .toList();
        _summary = response.summary;
        _loading = false;
      });
    } on AdminPermissionFailure catch (error) {
      if (!mounted || load != _latestLoad) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || load != _latestLoad) return;
      setState(() {
        _error = 'Failed to load permissions.';
        _loading = false;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _submitDecision(
    _PermissionRequest request,
    PermissionDecision decision,
  ) async {
    final id = request.recordId;
    if (request.status != 'Pending' || _submitting.containsKey(id)) return;
    setState(() => _submitting[id] = decision);
    try {
      await _remote.submitDecision(permissionId: id, decision: decision);
      if (!mounted) return;
      final result = decision == PermissionDecision.approve
          ? 'approved'
          : 'rejected';
      _showMessage('Permission $result for ${request.name}.');
      await _loadPermissions();
    } on AdminPermissionFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Failed to ${decision.name} permission.');
    } finally {
      if (mounted) setState(() => _submitting.remove(id));
    }
  }

  List<_PermissionRequest> get _shownRequests {
    final query = _searchController.text.trim().toLowerCase();
    return _requests.where((request) {
      final statusMatch = _status == 'All' || request.status == _status;
      final departmentMatch =
          _department == 'All Departments' || request.department == _department;
      final designationMatch =
          _designation == 'All Designations' ||
          request.designation == _designation;
      final searchMatch =
          query.isEmpty ||
          request.name.toLowerCase().contains(query) ||
          request.employeeId.toLowerCase().contains(query) ||
          request.reason.toLowerCase().contains(query);
      return statusMatch && departmentMatch && designationMatch && searchMatch;
    }).toList();
  }

  String get _monthLabel {
    const names = [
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
    final month = _month ?? DateTime.now();
    return '${names[month.month - 1]} ${month.year}';
  }

  Future<void> _pickOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String allLabel,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _PermissionOptionSheet(
        title: title,
        subtitle: subtitle,
        icon: icon,
        allLabel: allLabel,
        options: options,
        selected: selected,
      ),
    );
    if (picked != null && mounted) setState(() => onSelected(picked));
  }

  void _showMonthSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _PermissionMonthSheet(
        selected: _month ?? DateTime.now(),
        onSelected: (value) {
          setState(() => _month = value);
          Navigator.pop(sheetContext);
          _loadPermissions();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shownRequests;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PortalSystemUi.darkStatusBar,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: const Color(0xFFF3F2F7),
        drawer: const HomeSideDrawer(),
        drawerScrimColor: PortalColors.brand.withValues(alpha: .28),
        bottomNavigationBar: EmployeeBottomNav(
          currentIndex: 0,
          onTap: (index) => EmployeeHomeShell.goToTab(context, index),
        ),
        body: PortalSafeArea(
          bottom: false,
          statusBarColor: PortalColors.brand,
          child: Column(
            children: [
              _PermissionHeader(
                onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: PortalColors.brand,
                  onRefresh: _loadPermissions,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      if (_loading)
                        const _PermissionLoading()
                      else if (_error != null)
                        _PermissionLoadError(
                          message: _error!,
                          onRetry: _loadPermissions,
                        )
                      else ...[
                        _PermissionStats(summary: _summary),
                        const SizedBox(height: 16),
                        _PermissionSearch(
                          controller: _searchController,
                          onChanged: () => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _FilterChip(
                                label: _department,
                                icon: Icons.apartment_rounded,
                                onClear: _department == 'All Departments'
                                    ? null
                                    : () => setState(
                                        () => _department = 'All Departments',
                                      ),
                                onTap: () => _pickOption(
                                  title: 'Select Department',
                                  subtitle:
                                      'Choose a department to filter permission requests',
                                  icon: Icons.apartment_rounded,
                                  allLabel: 'All Departments',
                                  options: _departments,
                                  selected: _department,
                                  onSelected: (value) => _department = value,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _FilterChip(
                                label: _designation,
                                icon: Icons.badge_outlined,
                                onClear: _designation == 'All Designations'
                                    ? null
                                    : () => setState(
                                        () => _designation = 'All Designations',
                                      ),
                                onTap: () => _pickOption(
                                  title: 'Select Designation',
                                  subtitle:
                                      'Choose a designation to filter permission requests',
                                  icon: Icons.badge_outlined,
                                  allLabel: 'All Designations',
                                  options: _designations,
                                  selected: _designation,
                                  onSelected: (value) => _designation = value,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _FilterChip(
                                label: _monthLabel,
                                icon: Icons.calendar_month_rounded,
                                onTap: _showMonthSheet,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _StatusTabs(
                          selected: _status,
                          onChanged: (value) => setState(() => _status = value),
                        ),
                        const SizedBox(height: 18),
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
                                Icons.history_rounded,
                                color: PortalColors.brand,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              'Permission Request Record',
                              style: portalText(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: PortalColors.heading,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        if (shown.isEmpty)
                          const _PermissionEmpty()
                        else
                          for (final request in shown) ...[
                            _PermissionRequestCard(
                              request: request,
                              submitting: _submitting[request.recordId],
                              onDecision: (decision) =>
                                  _submitDecision(request, decision),
                            ),
                            const SizedBox(height: 10),
                          ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionHeader extends StatelessWidget {
  const _PermissionHeader({required this.onMenuTap});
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
                'Permission Requests',
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Review team permission requests',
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

class _PermissionStats extends StatelessWidget {
  const _PermissionStats({required this.summary});
  final AdminPermissionSummary summary;

  static const radius = 20.0;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [PortalColors.brand, Color(0xFF352D68), PortalColors.brandLight],
      ),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x2426204A),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Stack(
      children: [
        const Positioned(
          right: -30,
          top: -47,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x0EFFFFFF),
            ),
            child: SizedBox.square(dimension: 180),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL REQUESTS',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .9,
                              color: const Color(0xFFE0DCF9),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${summary.total}',
                            style: portalText(
                              fontSize: 36,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x1FFFFFFF),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Icon(
                        Icons.insights_rounded,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0x17FFFFFF),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    _MiniStat(
                      'Pending',
                      summary.pending,
                      Icons.schedule_rounded,
                      const Color(0xFFFFD184),
                    ),
                    _MiniStat(
                      'Rejected',
                      summary.rejected,
                      Icons.cancel_outlined,
                      const Color(0xFFFFA7B4),
                    ),
                    _MiniStat(
                      'Approved',
                      summary.approved,
                      Icons.verified_rounded,
                      const Color(0xFF89EACB),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.icon, this.color);

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$value',
                  style: portalText(
                    fontSize: 20,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFEAE8FC),
          ),
        ),
      ],
    ),
  );
}

const _filterBorder = Border.fromBorderSide(
  BorderSide(color: Colors.black, width: .8),
);
const _filterHeight = 30.0;

class _PermissionSearch extends StatelessWidget {
  const _PermissionSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 49,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: _filterBorder,
    ),
    child: Row(
      children: [
        Container(
          width: 29,
          height: 29,
          decoration: BoxDecoration(
            color: PortalColors.brandTint,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.search_rounded,
            size: 17,
            color: PortalColors.brand,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              hintText: 'Search name, ID, or reason...',
              hintStyle: portalText(fontSize: 12.5, color: PortalColors.muted),
              border: InputBorder.none,
              isDense: true,
            ),
            style: portalText(fontSize: 12.5, color: PortalColors.heading),
          ),
        ),
      ],
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.onTap,
    this.onClear,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: _filterHeight,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          border: _filterBorder,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: PortalColors.muted),
            const SizedBox(width: 4),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.secondaryText,
                  ),
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: PortalColors.muted,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _StatusTabs extends StatelessWidget {
  const _StatusTabs({required this.selected, required this.onChanged});
  final String selected;
  final ValueChanged<String> onChanged;
  static const _tabs = ['All', 'Pending', 'Rejected', 'Approved'];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: const Color(0xFFEAE8F4),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      children: [
        for (final tab in _tabs)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(tab),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 33,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == tab ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tab,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: selected == tab
                        ? PortalColors.brand
                        : PortalColors.secondaryText,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _PermissionRequestCard extends StatelessWidget {
  const _PermissionRequestCard({
    required this.request,
    required this.submitting,
    required this.onDecision,
  });
  final _PermissionRequest request;
  final PermissionDecision? submitting;
  final ValueChanged<PermissionDecision> onDecision;

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusTint) = switch (request.status) {
      'Approved' => (const Color(0xFF15803D), const Color(0xFFDCFCE7)),
      'Rejected' => (const Color(0xFFBE123C), const Color(0xFFFFE4E6)),
      'Pending' => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      _ => (PortalColors.secondaryText, PortalColors.brandTint),
    };
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: PortalColors.brandTint,
                child: Text(
                  request.initials,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.name,
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.employeeId} · ${request.department}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 10.5,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: statusTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  request.status.toUpperCase(),
                  style: portalText(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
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
            children: [
              const Icon(
                Icons.event_outlined,
                size: 15,
                color: PortalColors.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${request.date} · ${request.time}',
                  style: portalText(
                    fontSize: 10.5,
                    color: PortalColors.secondaryText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  request.duration,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REASON',
                  style: portalText(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  request.reason,
                  style: portalText(
                    fontSize: 11.5,
                    color: PortalColors.heading,
                  ),
                ),
              ],
            ),
          ),
          if (request.status == 'Pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _actionButton(PermissionDecision.reject)),
                const SizedBox(width: 10),
                Expanded(child: _actionButton(PermissionDecision.approve)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionButton(PermissionDecision decision) {
    final approve = decision == PermissionDecision.approve;
    final foreground = approve ? Colors.white : const Color(0xFFBE123C);
    return FilledButton.icon(
      onPressed: submitting == null ? () => onDecision(decision) : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: approve ? PortalColors.brand : const Color(0xFFFFF1F2),
        foregroundColor: foreground,
        side: approve ? null : const BorderSide(color: Color(0xFFFFCDD5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: portalText(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      icon: submitting == decision
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: PortalColors.brand,
              ),
            )
          : Icon(approve ? Icons.check_rounded : Icons.close_rounded, size: 18),
      label: Text(approve ? 'Approve' : 'Reject'),
    );
  }
}

class _PermissionEmpty extends StatelessWidget {
  const _PermissionEmpty();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PortalColors.border),
    ),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, size: 40, color: PortalColors.muted),
        const SizedBox(height: 10),
        Text(
          'No matching requests',
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Try changing your search or filters.',
          style: portalText(fontSize: 11.5, color: PortalColors.muted),
        ),
      ],
    ),
  );
}

class _PermissionLoading extends StatelessWidget {
  const _PermissionLoading();

  @override
  Widget build(BuildContext context) => const Shimmer(
    baseColor: Color(0xFFE4E1EF),
    highlightColor: Color(0xFFF8F7FC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShimmerBox(
          width: double.infinity,
          height: 164,
          radius: _PermissionStats.radius,
        ),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 49, radius: 13),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: _filterHeight, radius: 22)),
            SizedBox(width: 6),
            Expanded(child: ShimmerBox(height: _filterHeight, radius: 22)),
            SizedBox(width: 6),
            Expanded(child: ShimmerBox(height: _filterHeight, radius: 22)),
          ],
        ),
        SizedBox(height: 10),
        ShimmerBox(width: double.infinity, height: 39, radius: 11),
        SizedBox(height: 18),
        Row(
          children: [
            ShimmerBox(width: 32, height: 32, radius: 10),
            SizedBox(width: 9),
            ShimmerBox(width: 174, height: 15, radius: 6),
          ],
        ),
        SizedBox(height: 11),
        _PermissionShimmerCard(),
        SizedBox(height: 10),
        _PermissionShimmerCard(),
      ],
    ),
  );
}

class _PermissionShimmerCard extends StatelessWidget {
  const _PermissionShimmerCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PortalColors.border),
    ),
    child: const Column(
      children: [
        Row(
          children: [
            ShimmerBox(height: 42, circle: true),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 130, height: 13, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 105, height: 10, radius: 4),
                ],
              ),
            ),
            ShimmerBox(width: 64, height: 23, radius: 12),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(width: double.infinity, height: 1, radius: 1),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 12, radius: 4)),
            SizedBox(width: 14),
            ShimmerBox(width: 64, height: 23, radius: 8),
          ],
        ),
        SizedBox(height: 11),
        ShimmerBox(width: double.infinity, height: 49, radius: 10),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 40, radius: 10)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 40, radius: 10)),
          ],
        ),
      ],
    ),
  );
}

class _PermissionLoadError extends StatelessWidget {
  const _PermissionLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PortalColors.border),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.cloud_off_rounded,
          color: PortalColors.muted,
          size: 36,
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: portalText(fontSize: 12, color: PortalColors.secondaryText),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}

class _PermissionOptionSheet extends StatelessWidget {
  const _PermissionOptionSheet({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.allLabel,
    required this.options,
    required this.selected,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final String allLabel;
  final List<String> options;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final values = [allLabel, ...options.where((item) => item != allLabel)];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .72,
        ),
        child: SingleChildScrollView(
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
                      decoration: BoxDecoration(
                        color: PortalColors.brandTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 19, color: PortalColors.brand),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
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
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: values.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 3,
                  ),
                  itemBuilder: (_, index) {
                    final value = values[index];
                    final active = value == selected;
                    return Material(
                      color: active
                          ? PortalColors.brand
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        onTap: () => Navigator.pop(context, value),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: active
                                  ? PortalColors.brand
                                  : PortalColors.border,
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (active)
                                const Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              Flexible(
                                child: Text(
                                  value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? Colors.white
                                        : PortalColors.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionMonthSheet extends StatefulWidget {
  const _PermissionMonthSheet({
    required this.selected,
    required this.onSelected,
  });
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_PermissionMonthSheet> createState() => _PermissionMonthSheetState();
}

class _PermissionMonthSheetState extends State<_PermissionMonthSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.selected.year;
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
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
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
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Select Month',
                    style: portalText(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  color: PortalColors.muted,
                ),
              ],
            ),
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
                    fontSize: 14,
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
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.3,
              ),
              itemBuilder: (_, index) {
                final month = index + 1;
                final unavailable = _year == now.year && month > now.month;
                final isSelected =
                    _year == widget.selected.year &&
                    month == widget.selected.month;
                return Material(
                  color: isSelected
                      ? PortalColors.brand
                      : unavailable
                      ? const Color(0xFFF1F3F7)
                      : const Color(0xFFF8F8FA),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: unavailable
                        ? null
                        : () => widget.onSelected(DateTime(_year, month)),
                    borderRadius: BorderRadius.circular(10),
                    child: Center(
                      child: Text(
                        months[index],
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected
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

class _PermissionRequest {
  const _PermissionRequest({
    required this.recordId,
    required this.name,
    required this.employeeId,
    required this.department,
    required this.designation,
    required this.date,
    required this.time,
    required this.duration,
    required this.reason,
    required this.status,
  });
  final String recordId;
  final String name;
  final String employeeId;
  final String department;
  final String designation;
  final String date;
  final String time;
  final String duration;
  final String reason;
  final String status;

  factory _PermissionRequest.fromApi(AdminPermissionModel item) {
    final requestTime = DateTime.tryParse(
      item.startTime.isNotEmpty ? item.startTime : item.createdAt,
    );
    return _PermissionRequest(
      recordId: item.id,
      name: item.employeeName.isEmpty ? 'Unknown employee' : item.employeeName,
      employeeId: item.employeeId,
      department: item.department.isEmpty ? '—' : item.department,
      designation: item.designation.isEmpty ? '—' : item.designation,
      date: _permissionDateLabel(requestTime),
      time: _permissionTimeLabel(requestTime),
      duration: _permissionDurationLabel(item.durationMinutes),
      reason: item.reason.isEmpty ? 'No reason provided' : item.reason,
      status: _permissionStatusLabel(item.status),
    );
  }

  String get initials => name
      .split(' ')
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0])
      .join();
}

String _permissionStatusLabel(String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'approved':
      return 'Approved';
    case 'rejected':
      return 'Rejected';
    case 'pending':
      return 'Pending';
    default:
      return 'Unknown';
  }
}

String _permissionDurationLabel(int minutes) {
  if (minutes <= 0) return '—';
  if (minutes < 60) return '$minutes mins';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return remainder == 0
      ? hours == 1
            ? '$hours hr'
            : '$hours hrs'
      : '$hours hr $remainder mins';
}

String _permissionDateLabel(DateTime? value) {
  if (value == null) return '—';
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
  return '${value.day.toString().padLeft(2, '0')} ${months[value.month - 1]} ${value.year}';
}

String _permissionTimeLabel(DateTime? value) {
  if (value == null) return '—';
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')} $period';
}
