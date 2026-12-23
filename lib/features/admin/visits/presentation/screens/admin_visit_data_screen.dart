import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/visits/data/datasources/admin_visit_data_remote_datasource.dart';
import 'package:timelay_health/features/admin/visits/data/models/admin_visit_data_model.dart';
import 'package:timelay_health/features/admin/visits/domain/failures/admin_visit_data_failure.dart';
import 'package:timelay_health/features/admin/employees/data/datasources/employee_list_remote_datasource.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';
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
  final _remote = AdminVisitDataRemoteDataSource();
  List<_VisitEmployee> _employees = [];
  List<AdminVisitDataItem> _visits = [];
  AdminVisitDataStats _stats = const AdminVisitDataStats.empty();
  bool _loading = true;
  String? _error;
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _monthLabel =>
      MaterialLocalizations.of(context).formatMonthYear(_month);

  String get _selectedMonthName => const [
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
  ][_month.month - 1];

  String get _monthParameter =>
      '${_month.year.toString().padLeft(4, '0')}-${_month.month.toString().padLeft(2, '0')}';

  List<_VisitEmployee> get _filteredEmployees {
    final query = _searchController.text.trim().toLowerCase();
    final statusFiltered = _statusFilter == null
        ? _employees
        : _employees
              .map(
                (employee) => employee.withActivities(
                  employee.activities
                      .where((activity) => activity.status == _statusFilter)
                      .toList(),
                ),
              )
              .where((employee) => employee.activities.isNotEmpty)
              .toList();
    if (query.isEmpty) return statusFiltered;
    return statusFiltered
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

  Future<void> _loadVisits() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _remote.getVisits(month: _monthParameter);
      if (!mounted) return;
      setState(() {
        _visits = response.visits;
        _employees = _employeesFromRecords(response.visits);
        _stats = response.stats;
        _loading = false;
      });
    } on AdminVisitDataFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load visit data.';
        _loading = false;
      });
    }
  }

  List<_VisitEmployee> _employeesFromRecords(List<AdminVisitDataItem> records) {
    final grouped = <String, List<AdminVisitDataItem>>{};
    for (final record in records) {
      final key = record.employeeId.isEmpty ? record.id : record.employeeId;
      grouped.putIfAbsent(key, () => []).add(record);
    }

    return grouped.entries.map((entry) {
      final recordsForEmployee = entry.value;
      final first = recordsForEmployee.first;
      return _VisitEmployee(
        name: first.employeeName.isEmpty
            ? 'Unknown employee'
            : first.employeeName,
        id: first.employeeId.isEmpty ? '—' : first.employeeId,
        activities: recordsForEmployee.map(_detailFromRecord).toList(),
      );
    }).toList();
  }

  _VisitDetail _detailFromRecord(AdminVisitDataItem record) {
    final title = record.centerName.isNotEmpty
        ? record.centerName
        : record.clientName.isNotEmpty
        ? record.clientName
        : 'Client visit';
    final client = record.clientName.isNotEmpty && record.centerName.isNotEmpty
        ? ' · ${record.clientName}'
        : '';
    return _VisitDetail(
      id: record.id,
      title: title + client,
      time: _dateLabel(record.createdAt),
      status: _statusLabel(record.status),
      hasLocation: record.latitude != null && record.longitude != null,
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
      _loadVisits();
    }
  }

  void _clearMonthFilter() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month);
      _hasMonthFilter = false;
    });
    _loadVisits();
  }

  void _showEmployeeDetails(_VisitEmployee employee) {
    final fullEmployee = _employees.firstWhere(
      (item) => item.id == employee.id,
      orElse: () => employee,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => _VisitDetailsSheet(
        employee: fullEmployee,
        monthLabel: _monthLabel,
        initialStatus: _statusFilter,
        onDelete: _deleteVisit,
      ),
    );
  }

  Future<bool> _deleteVisit(String visitId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;
    try {
      await _remote.deleteVisit(visitId: visitId);
      if (!mounted) return false;
      _showMessage('Visit deleted successfully');
      await _loadVisits();
      return true;
    } on AdminVisitDataFailure catch (error) {
      if (mounted) _showMessage(error.message);
      return false;
    } catch (_) {
      if (mounted) _showMessage('Failed to delete visit.');
      return false;
    }
  }

  List<AdminVisitDataItem> get _exportRecords {
    final query = _searchController.text.trim().toLowerCase();
    return _visits.where((record) {
      if (_statusFilter != null &&
          _statusLabel(record.status) != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return record.employeeName.toLowerCase().contains(query) ||
          record.employeeId.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _exportVisits() async {
    final records = _exportRecords;
    if (records.isEmpty) {
      _showMessage('No visit records to export.');
      return;
    }
    final action = await OpCsvDelivery.showActionSheet(
      context: context,
      title: 'Export Visit Report',
      subtitle:
          '${records.length} record${records.length == 1 ? '' : 's'} ready',
    );
    if (action == null || !mounted) return;

    final csv = OpCsvDelivery.buildCsv(
      headers: const [
        '_id',
        'employeeId',
        'employeeName',
        'centerName',
        'clientName',
        'contact',
        'address',
        'addressLink',
        'visited',
        'followedDate',
        'status',
        'remarks',
        'latitude',
        'longitude',
        'accuracy',
        'createdAt',
        'updatedAt',
      ],
      rows: records
          .map(
            (record) => [
              record.id,
              record.employeeId,
              record.employeeName,
              record.centerName,
              record.clientName,
              record.contact,
              record.address,
              record.addressLink,
              record.visited,
              record.followedDate,
              record.status,
              record.remarks,
              record.latitude?.toString() ?? '',
              record.longitude?.toString() ?? '',
              record.accuracy?.toString() ?? '',
              record.createdAt,
              record.updatedAt,
            ],
          )
          .toList(),
    );
    final fileName = 'visit_report_$_monthParameter.csv';
    final savedPath = await OpCsvDelivery.deliver(
      csvContent: csv,
      fileName: fileName,
      action: action,
      subject: 'Visit Report $_monthLabel',
    );
    if (!mounted) return;
    if (action == OpCsvAction.download) {
      _showMessage(
        savedPath != null ? 'Saved $fileName' : 'Exported $fileName',
      );
    }
  }

  Future<void> _showSetTargetSheet() async {
    var loadingSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SetTargetShimmerSheet(),
    );
    final targetsFuture = _remote.getVisitTargets(month: _monthParameter);
    final employeesFuture = EmployeeListRemoteDataSource().getEmployees();
    try {
      final targetResponse = await targetsFuture;
      final rawEmployees = await employeesFuture;
      if (!mounted) return;
      final visitsByEmployee = <String, int>{
        for (final employee in _employees) employee.id: employee.visits,
      };
      final employeeOptions =
          rawEmployees
              .map(
                (employee) => _TargetEmployee(
                  id: employee['employeeId']?.toString().trim() ?? '',
                  name: employee['name']?.toString().trim() ?? '',
                  progress:
                      visitsByEmployee[employee['employeeId']?.toString()] ?? 0,
                ),
              )
              .where(
                (employee) =>
                    employee.id.isNotEmpty && employee.name.isNotEmpty,
              )
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));
      final apiTargets = targetResponse.targets
          .map(
            (target) => _VisitTarget(
              id: target.id,
              employeeId: target.employeeId,
              employeeName: target.employeeName,
              monthKey: target.month,
              target: target.target,
              progress: visitsByEmployee[target.employeeId] ?? 0,
            ),
          )
          .toList();
      Navigator.of(context).pop();
      loadingSheetOpen = false;
      await showModalBottomSheet<List<_VisitTarget>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _SetVisitTargetSheet(
          employees: employeeOptions,
          targets: apiTargets,
          initialMonth: _month,
        ),
      );
    } on AdminVisitDataFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Unable to load employees or visit targets.');
    } finally {
      if (loadingSheetOpen && mounted) Navigator.of(context).pop();
    }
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
                child: RefreshIndicator(
                  color: PortalColors.brand,
                  onRefresh: _loadVisits,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      if (_loading)
                        const _VisitLoading()
                      else if (_error != null)
                        _VisitLoadError(message: _error!, onRetry: _loadVisits)
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: _OutlinedAction(
                                icon: Icons.calendar_month_rounded,
                                label: _selectedMonthName,
                                onTap: _pickMonth,
                                onClear: _hasMonthFilter
                                    ? _clearMonthFilter
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FilledAction(
                                icon: Icons.track_changes_rounded,
                                label: 'Set Target',
                                color: PortalColors.brand,
                                onTap: _showSetTargetSheet,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _VisitStats(
                          stats: _stats,
                          selectedStatus: _statusFilter,
                          onStatusSelected: (status) => setState(() {
                            _statusFilter = status;
                          }),
                        ),
                        const SizedBox(height: 10),
                        _ExportAction(onTap: _exportVisits),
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
                              onView: () => _showEmployeeDetails(employee),
                              onDelete: () {
                                final fullEmployee = _employees.firstWhere(
                                  (item) => item.id == employee.id,
                                  orElse: () => employee,
                                );
                                if (fullEmployee.activities.length == 1) {
                                  _deleteVisit(
                                    fullEmployee.activities.first.id,
                                  );
                                } else {
                                  _showEmployeeDetails(employee);
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ],
                    ],
                  ),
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
  const _VisitStats({
    required this.stats,
    required this.selectedStatus,
    required this.onStatusSelected,
  });
  final AdminVisitDataStats stats;
  final String? selectedStatus;
  final ValueChanged<String?> onStatusSelected;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      GestureDetector(
        onTap: () => onStatusSelected(null),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: PortalColors.brand,
            border: Border.all(
              color: selectedStatus == null ? Colors.white : Colors.transparent,
              width: 1.5,
            ),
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
                        '${stats.totalVisits}',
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
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: _SmallStat(
              'PENDING',
              '${stats.pendingVisits}',
              'follow-up',
              Icons.pending_actions_rounded,
              Color(0xFFB45309),
              Color(0xFFFEF3C7),
              selected: selectedStatus == 'Pending',
              onTap: () => onStatusSelected('Pending'),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _SmallStat(
              'LEADS',
              '${stats.leadVisits}',
              'positive',
              Icons.trending_up_rounded,
              Color(0xFF15803D),
              Color(0xFFDCFCE7),
              selected: selectedStatus == 'Lead',
              onTap: () => onStatusSelected('Lead'),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _SmallStat(
              'REJECTED',
              '${stats.rejectedVisits}',
              'declined',
              Icons.cancel_rounded,
              Color(0xFFBA1A1A),
              Color(0xFFFFDAD6),
              selected: selectedStatus == 'Rejected',
              onTap: () => onStatusSelected('Rejected'),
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
    this.tint, {
    required this.selected,
    required this.onTap,
  });
  final String title, value, subtitle;
  final IconData icon;
  final Color color, tint;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? tint : Colors.white,
          border: Border.all(color: selected ? color : PortalColors.border),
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
      ),
    ),
  );
}

class _EmployeeVisitCard extends StatelessWidget {
  const _EmployeeVisitCard({
    required this.employee,
    required this.onView,
    required this.onDelete,
  });
  final _VisitEmployee employee;
  final VoidCallback onView;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final latest = employee.activities.isEmpty
        ? null
        : employee.activities.first;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: PortalColors.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1C1B29),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(name: employee.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${employee.id}  ·  ${employee.visits} ${employee.visits == 1 ? 'visit' : 'visits'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 11.5,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (latest != null) ...[
                const SizedBox(width: 8),
                _StatusChip(status: employee.status),
              ],
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: PortalColors.border),
          ),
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
                  latest?.time ?? '—',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              InkWell(
                onTap: onView,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: PortalColors.brand.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.visibility_rounded,
                    size: 16,
                    color: PortalColors.brand,
                  ),
                ),
              ),
              const SizedBox(width: 6),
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
    );
  }
}

class _VisitDetailsSheet extends StatefulWidget {
  const _VisitDetailsSheet({
    required this.employee,
    required this.monthLabel,
    required this.initialStatus,
    required this.onDelete,
  });
  final _VisitEmployee employee;
  final String monthLabel;
  final String? initialStatus;
  final Future<bool> Function(String visitId) onDelete;

  @override
  State<_VisitDetailsSheet> createState() => _VisitDetailsSheetState();
}

class _VisitDetailsSheetState extends State<_VisitDetailsSheet> {
  late String? _statusFilter = widget.initialStatus;
  String? _deletingId;

  List<_VisitDetail> get _allActivities => widget.employee.activities;

  List<_VisitDetail> get _visibleActivities => _statusFilter == null
      ? _allActivities
      : _allActivities
            .where((activity) => activity.status == _statusFilter)
            .toList();

  Future<void> _handleDelete(_VisitDetail detail) async {
    if (_deletingId != null || detail.id.isEmpty) return;
    setState(() => _deletingId = detail.id);
    final deleted = await widget.onDelete(detail.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.pop(context);
      return;
    }
    setState(() => _deletingId = null);
  }

  @override
  Widget build(BuildContext context) {
    final activities = _visibleActivities;
    final pendingCount = _allActivities
        .where((activity) => activity.status == 'Pending')
        .length;
    final leadCount = _allActivities
        .where((activity) => activity.status == 'Lead')
        .length;
    final rejectedCount = _allActivities
        .where((activity) => activity.status == 'Rejected')
        .length;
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
                          '${widget.employee.name} — Visit Details',
                          style: portalText(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.monthLabel} · ${widget.employee.visits} ${widget.employee.visits == 1 ? 'visit' : 'visits'}',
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
                    '${widget.employee.visits}',
                    PortalColors.brand,
                    selected: _statusFilter == null,
                    onTap: () => setState(() => _statusFilter = null),
                  ),
                  _DetailCount(
                    'Pending',
                    '$pendingCount',
                    const Color(0xFFD97706),
                    selected: _statusFilter == 'Pending',
                    onTap: () => setState(() => _statusFilter = 'Pending'),
                  ),
                  _DetailCount(
                    'Lead',
                    '$leadCount',
                    const Color(0xFF059669),
                    selected: _statusFilter == 'Lead',
                    onTap: () => setState(() => _statusFilter = 'Lead'),
                  ),
                  _DetailCount(
                    'Rejected',
                    '$rejectedCount',
                    PortalColors.red,
                    selected: _statusFilter == 'Rejected',
                    onTap: () => setState(() => _statusFilter = 'Rejected'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: activities.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) => _MobileVisitCard(
                  detail: activities[index],
                  isDeleting: _deletingId == activities[index].id,
                  onDelete: () => _handleDelete(activities[index]),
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
  const _DetailCount(
    this.label,
    this.value,
    this.color, {
    this.selected = false,
    this.onTap,
  });
  final String label, value;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Column(
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? color : PortalColors.muted,
            ),
          ),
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
      ),
    ),
  );
}

class _VisitDetail {
  const _VisitDetail({
    required this.id,
    required this.title,
    required this.time,
    required this.status,
    required this.hasLocation,
  });
  final String id, title, time, status;
  final bool hasLocation;
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final pending = status == 'Pending';
    final lead = status == 'Lead';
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileVisitCard extends StatelessWidget {
  const _MobileVisitCard({
    required this.detail,
    required this.onDelete,
    this.isDeleting = false,
  });
  final _VisitDetail detail;
  final VoidCallback onDelete;
  final bool isDeleting;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: PortalColors.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1C1B29),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  detail.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: detail.status),
            ],
          ),
          const SizedBox(height: 10),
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
                  detail.time,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              if (detail.hasLocation) ...[
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 8),
              ],
              InkWell(
                onTap: isDeleting ? null : onDelete,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: PortalColors.redTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : SvgPicture.asset(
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

class _SetTargetShimmerSheet extends StatelessWidget {
  const _SetTargetShimmerSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      height: MediaQuery.sizeOf(context).height * .9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Shimmer(
        baseColor: const Color(0xFFE4E1EF),
        highlightColor: const Color(0xFFF8F7FC),
        child: Column(
          children: [
            Container(
              height: 82,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: const BoxDecoration(
                color: PortalColors.brand,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: const Row(
                children: [
                  ShimmerBox(width: 40, height: 40, radius: 12),
                  SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 142, height: 17, radius: 6),
                        SizedBox(height: 6),
                        ShimmerBox(width: 210, height: 10, radius: 5),
                      ],
                    ),
                  ),
                  ShimmerBox(width: 28, height: 28, radius: 14),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ShimmerBox(width: 112, height: 13, radius: 5),
                    const SizedBox(height: 8),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 56,
                      radius: 12,
                    ),
                    const SizedBox(height: 20),
                    const ShimmerBox(width: 96, height: 13, radius: 5),
                    const SizedBox(height: 8),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 52,
                      radius: 12,
                    ),
                    const SizedBox(height: 20),
                    const ShimmerBox(width: 132, height: 13, radius: 5),
                    const SizedBox(height: 8),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 52,
                      radius: 12,
                    ),
                    const SizedBox(height: 22),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 52,
                      radius: 13,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 22),
                      child: ShimmerBox(
                        width: double.infinity,
                        height: 1,
                        radius: 1,
                      ),
                    ),
                    const ShimmerBox(width: 168, height: 16, radius: 6),
                    const SizedBox(height: 12),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 108,
                      radius: 12,
                    ),
                    const SizedBox(height: 9),
                    const ShimmerBox(
                      width: double.infinity,
                      height: 108,
                      radius: 12,
                    ),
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

class _SetVisitTargetSheet extends StatefulWidget {
  const _SetVisitTargetSheet({
    required this.employees,
    required this.targets,
    required this.initialMonth,
  });
  final List<_TargetEmployee> employees;
  final List<_VisitTarget> targets;
  final DateTime initialMonth;

  @override
  State<_SetVisitTargetSheet> createState() => _SetVisitTargetSheetState();
}

class _SetVisitTargetSheetState extends State<_SetVisitTargetSheet> {
  final _targetController = TextEditingController();
  final _remote = AdminVisitDataRemoteDataSource();
  late DateTime _targetMonth;
  late List<_VisitTarget> _targets;
  String? _employeeId;
  String? _validationMessage;
  bool _saving = false;
  String? _deletingTargetId;

  @override
  void initState() {
    super.initState();
    _targetMonth = widget.initialMonth;
    _targets = [...widget.targets];
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  String get _monthLabel =>
      MaterialLocalizations.of(context).formatMonthYear(_targetMonth);

  String get _monthKey =>
      '${_targetMonth.year}-${_targetMonth.month.toString().padLeft(2, '0')}';

  List<_VisitTarget> get _monthTargets =>
      _targets.where((target) => target.monthKey == _monthKey).toList();

  Future<void> _reloadTargets() async {
    final response = await _remote.getVisitTargets(month: _monthKey);
    final progressByEmployee = <String, int>{
      for (final employee in widget.employees) employee.id: employee.progress,
    };
    if (!mounted) return;
    setState(() {
      _targets = response.targets
          .map(
            (target) => _VisitTarget(
              id: target.id,
              employeeId: target.employeeId,
              employeeName: target.employeeName,
              monthKey: target.month,
              target: target.target,
              progress: progressByEmployee[target.employeeId] ?? 0,
            ),
          )
          .toList();
    });
  }

  _TargetEmployee? get _selectedEmployee {
    for (final employee in widget.employees) {
      if (employee.id == _employeeId) return employee;
    }
    return null;
  }

  Future<void> _pickEmployee() async {
    final employee = await showModalBottomSheet<_TargetEmployee>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _TargetEmployeePickerSheet(
        employees: widget.employees,
        selectedId: _employeeId,
      ),
    );
    if (employee != null) {
      setState(() {
        _employeeId = employee.id;
        _validationMessage = null;
      });
    }
  }

  Future<void> _pickTargetMonth() async {
    final month = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MonthPickerSheet(selectedMonth: _targetMonth.month),
    );
    if (month != null) {
      setState(() => _targetMonth = DateTime(_targetMonth.year, month));
      try {
        await _reloadTargets();
      } on AdminVisitDataFailure catch (error) {
        if (mounted) setState(() => _validationMessage = error.message);
      }
    }
  }

  Future<void> _assignTarget() async {
    final targetCount = int.tryParse(_targetController.text.trim());
    _TargetEmployee? employee;
    for (final item in widget.employees) {
      if (item.id == _employeeId) {
        employee = item;
        break;
      }
    }
    if (employee == null || targetCount == null || targetCount <= 0) {
      setState(() {
        _validationMessage =
            'Select an employee and enter a valid visit target.';
      });
      return;
    }
    final selectedEmployee = employee;
    setState(() {
      _saving = true;
      _validationMessage = null;
    });
    try {
      await _remote.setVisitTarget(
        employeeId: selectedEmployee.id,
        employeeName: selectedEmployee.name,
        month: _monthKey,
        target: targetCount,
      );
      await _reloadTargets();
      if (!mounted) return;
      setState(() {
        _targetController.clear();
        _employeeId = null;
        _saving = false;
      });
    } on AdminVisitDataFailure catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _validationMessage = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _validationMessage = 'Failed to assign visit target.';
        });
      }
    }
  }

  Future<void> _deleteTarget(_VisitTarget target) async {
    if (target.id.isEmpty) return;
    setState(() => _deletingTargetId = target.id);
    try {
      await _remote.deleteVisitTarget(targetId: target.id);
      await _reloadTargets();
    } on AdminVisitDataFailure catch (error) {
      if (mounted) setState(() => _validationMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _validationMessage = 'Failed to delete visit target.');
      }
    } finally {
      if (mounted) setState(() => _deletingTargetId = null);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      height: MediaQuery.sizeOf(context).height * .9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 17, 12, 17),
            decoration: const BoxDecoration(
              color: PortalColors.brand,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.track_changes_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set Visit Target',
                        style: portalText(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Assign monthly visit targets to employees',
                        style: portalText(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: .78),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context, _targets),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
              children: [
                _TargetFieldLabel('Select Employee *'),
                const SizedBox(height: 8),
                _TargetEmployeeField(
                  employee: _selectedEmployee,
                  isEmpty: widget.employees.isEmpty,
                  onTap: _pickEmployee,
                ),
                const SizedBox(height: 20),
                _TargetFieldLabel('Target Month *'),
                const SizedBox(height: 8),
                _TargetMonthField(label: _monthLabel, onTap: _pickTargetMonth),
                const SizedBox(height: 20),
                _TargetFieldLabel('Visit Target (count) *'),
                const SizedBox(height: 8),
                TextField(
                  controller: _targetController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_validationMessage != null) {
                      setState(() => _validationMessage = null);
                    }
                  },
                  decoration: _targetInputDecoration(hintText: 'e.g. 30'),
                ),
                if (_validationMessage != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    _validationMessage!,
                    style: portalText(fontSize: 11, color: PortalColors.red),
                  ),
                ],
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _assignTarget,
                  style: FilledButton.styleFrom(
                    backgroundColor: PortalColors.brand,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.track_changes_rounded, size: 19),
                  label: Text(_saving ? 'Assigning...' : 'Assign Target'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Divider(height: 1),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Targets for $_monthLabel',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                    ),
                    _TargetMonthChip(
                      label: _monthLabel,
                      onTap: _pickTargetMonth,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_monthTargets.isEmpty)
                  const _NoTargets()
                else
                  for (final target in _monthTargets) ...[
                    _TargetListCard(
                      target: target,
                      isDeleting: _deletingTargetId == target.id,
                      onDelete: () => _deleteTarget(target),
                    ),
                    const SizedBox(height: 9),
                  ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

InputDecoration _targetInputDecoration({String? hintText}) => InputDecoration(
  hintText: hintText,
  hintStyle: portalText(fontSize: 14, color: const Color(0xFF98A2B3)),
  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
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
    borderSide: const BorderSide(color: PortalColors.brand, width: 1.4),
  ),
);

class _TargetFieldLabel extends StatelessWidget {
  const _TargetFieldLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: portalText(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: PortalColors.secondaryText,
    ),
  );
}

class _TargetEmployeeField extends StatelessWidget {
  const _TargetEmployeeField({
    required this.employee,
    required this.isEmpty,
    required this.onTap,
  });
  final _TargetEmployee? employee;
  final bool isEmpty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: isEmpty ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          border: Border.all(color: PortalColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PortalColors.brandTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                employee == null
                    ? Icons.person_search_rounded
                    : Icons.person_rounded,
                color: PortalColors.brand,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: employee == null
                  ? Text(
                      isEmpty ? 'No employees available' : 'Choose employee',
                      style: portalText(
                        fontSize: 14,
                        color: PortalColors.muted,
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: PortalColors.heading,
                          ),
                        ),
                        Text(
                          employee!.id,
                          style: portalText(
                            fontSize: 10.5,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: PortalColors.muted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _TargetEmployeePickerSheet extends StatefulWidget {
  const _TargetEmployeePickerSheet({
    required this.employees,
    required this.selectedId,
  });
  final List<_TargetEmployee> employees;
  final String? selectedId;

  @override
  State<_TargetEmployeePickerSheet> createState() =>
      _TargetEmployeePickerSheetState();
}

class _TargetEmployeePickerSheetState
    extends State<_TargetEmployeePickerSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_TargetEmployee> get _filteredEmployees {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.employees;
    return widget.employees
        .where(
          (employee) =>
              employee.name.toLowerCase().contains(query) ||
              employee.id.toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
        child: Column(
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
                  width: 37,
                  height: 37,
                  decoration: BoxDecoration(
                    color: PortalColors.brandTint,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: PortalColors.brand,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Employee',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      Text(
                        '${widget.employees.length} employees available',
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
                  icon: const Icon(Icons.close_rounded),
                  color: PortalColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search name or employee ID',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: const Color(0xFFF8F8FA),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: _filteredEmployees.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final employee = _filteredEmployees[index];
                  final selected = employee.id == widget.selectedId;
                  return Material(
                    color: selected ? PortalColors.brandTint : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => Navigator.pop(context, employee),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: selected
                                ? PortalColors.brand
                                : PortalColors.border,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _Avatar(name: employee.name),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    employee.name,
                                    style: portalText(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: PortalColors.heading,
                                    ),
                                  ),
                                  Text(
                                    employee.id,
                                    style: portalText(
                                      fontSize: 11,
                                      color: PortalColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: PortalColors.brand,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TargetMonthField extends StatelessWidget {
  const _TargetMonthField({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          border: Border.all(color: PortalColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: portalText(fontSize: 14))),
            const Icon(Icons.calendar_month_outlined, size: 19),
          ],
        ),
      ),
    ),
  );
}

class _TargetMonthChip extends StatelessWidget {
  const _TargetMonthChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        border: Border.all(color: PortalColors.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: portalText(fontSize: 11.5)),
          const SizedBox(width: 5),
          const Icon(Icons.calendar_month_outlined, size: 15),
        ],
      ),
    ),
  );
}

class _NoTargets extends StatelessWidget {
  const _NoTargets();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 25),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFF8F8FA),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: PortalColors.border),
    ),
    child: Text(
      'No targets assigned for this month',
      style: portalText(fontSize: 12, color: PortalColors.muted),
    ),
  );
}

class _TargetListCard extends StatelessWidget {
  const _TargetListCard({
    required this.target,
    required this.isDeleting,
    required this.onDelete,
  });
  final _VisitTarget target;
  final bool isDeleting;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: PortalColors.border),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _TargetAvatar(name: target.employeeName),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    target.employeeName,
                    style: portalText(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: PortalColors.heading,
                    ),
                  ),
                  Text(
                    target.employeeId,
                    style: portalText(fontSize: 11, color: PortalColors.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: isDeleting ? null : onDelete,
              icon: isDeleting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline_rounded),
              color: PortalColors.red,
              tooltip: 'Remove target',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _TargetMetric('Target', '${target.target} visits'),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progress',
                    style: portalText(
                      fontSize: 10.5,
                      color: PortalColors.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: target.target == 0
                          ? 0
                          : (target.progress / target.target)
                                .clamp(0, 1)
                                .toDouble(),
                      minHeight: 7,
                      backgroundColor: PortalColors.border,
                      color: PortalColors.brand,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${target.progress}/${target.target}',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PortalColors.brand,
                    ),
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

class _TargetMetric extends StatelessWidget {
  const _TargetMetric(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: portalText(fontSize: 10.5, color: PortalColors.muted)),
      const SizedBox(height: 5),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: PortalColors.brandTint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          value,
          style: portalText(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: PortalColors.brand,
          ),
        ),
      ),
    ],
  );
}

class _TargetAvatar extends StatelessWidget {
  const _TargetAvatar({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: PortalColors.brand,
      shape: BoxShape.circle,
    ),
    child: Text(
      name.isEmpty ? '?' : name[0].toUpperCase(),
      style: portalText(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: Colors.white,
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

class _VisitLoading extends StatelessWidget {
  const _VisitLoading();

  @override
  Widget build(BuildContext context) => const Shimmer(
    baseColor: Color(0xFFE4E1EF),
    highlightColor: Color(0xFFF8F7FC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 44, radius: 12)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 44, radius: 12)),
          ],
        ),
        SizedBox(height: 16),
        ShimmerBox(width: double.infinity, height: 98, radius: 14),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 76, radius: 12)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 76, radius: 12)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 76, radius: 12)),
          ],
        ),
        SizedBox(height: 10),
        ShimmerBox(width: double.infinity, height: 48, radius: 14),
        SizedBox(height: 22),
        Row(
          children: [
            ShimmerBox(width: 32, height: 32, radius: 10),
            SizedBox(width: 9),
            ShimmerBox(width: 168, height: 16, radius: 6),
            Spacer(),
            ShimmerBox(width: 28, height: 22, radius: 12),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(width: double.infinity, height: 48, radius: 12),
        SizedBox(height: 12),
        _VisitEmployeeCardShimmer(),
        SizedBox(height: 10),
        _VisitEmployeeCardShimmer(),
        SizedBox(height: 10),
        _VisitEmployeeCardShimmer(),
      ],
    ),
  );
}

class _VisitEmployeeCardShimmer extends StatelessWidget {
  const _VisitEmployeeCardShimmer();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      border: Border.all(color: PortalColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        const Row(
          children: [
            ShimmerBox(height: 40, circle: true),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 132, height: 14, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 74, height: 10, radius: 4),
                ],
              ),
            ),
            ShimmerBox(width: 58, height: 25, radius: 14),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: ShimmerBox(width: double.infinity, height: 1, radius: 1),
        ),
        const Row(
          children: [
            ShimmerBox(width: 102, height: 11, radius: 4),
            Spacer(),
            ShimmerBox(width: 52, height: 22, radius: 7),
          ],
        ),
      ],
    ),
  );
}

class _VisitLoadError extends StatelessWidget {
  const _VisitLoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 54),
    child: Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: PortalColors.redTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.cloud_off_rounded, color: PortalColors.red),
        ),
        const SizedBox(height: 12),
        Text(
          'Could not load visit data',
          style: portalText(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          message,
          textAlign: TextAlign.center,
          style: portalText(fontSize: 12, color: PortalColors.muted),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onRetry,
          style: FilledButton.styleFrom(backgroundColor: PortalColors.brand),
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Try again'),
        ),
      ],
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
  const _VisitEmployee({
    required this.name,
    required this.id,
    required this.activities,
  });
  final String name, id;
  final List<_VisitDetail> activities;
  int get visits => activities.length;
  String get status => activities.isEmpty ? 'Pending' : activities.first.status;

  _VisitEmployee withActivities(List<_VisitDetail> value) =>
      _VisitEmployee(name: name, id: id, activities: value);
}

class _VisitTarget {
  const _VisitTarget({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.monthKey,
    required this.target,
    required this.progress,
  });
  final String id;
  final String employeeId;
  final String employeeName;
  final String monthKey;
  final int target;
  final int progress;
}

class _TargetEmployee {
  const _TargetEmployee({
    required this.id,
    required this.name,
    required this.progress,
  });
  final String id;
  final String name;
  final int progress;
}

String _statusLabel(String value) {
  switch (value.trim().toLowerCase()) {
    case 'lead':
      return 'Lead';
    case 'rejected':
      return 'Rejected';
    case 'completed':
      return 'Completed';
    default:
      return 'Pending';
  }
}

String _dateLabel(String raw) {
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw.trim().isEmpty ? '—' : raw.trim();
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
