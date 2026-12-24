import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/shift/domain/repositories/admin_shift_repository.dart';
import 'package:timelay_health/features/admin/shift/presentation/bloc/admin_shift_cubit.dart';
import 'package:timelay_health/features/admin/shift/presentation/bloc/admin_shift_state.dart';
import 'package:timelay_health/features/admin/shift/presentation/models/admin_shift_model.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_action_sheets.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_calendar_and_distribution.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_header_and_kpis.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_overview_card.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_quick_assignment_card.dart';
import 'package:timelay_health/features/admin/shift/presentation/widgets/shift_roster_card.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class AdminShiftManagementScreen extends StatefulWidget {
  const AdminShiftManagementScreen({super.key, this.repository});

  final AdminShiftRepository? repository;

  @override
  State<AdminShiftManagementScreen> createState() =>
      _AdminShiftManagementScreenState();
}

class _AdminShiftManagementScreenState
    extends State<AdminShiftManagementScreen> {
  static const int _pageSize = 10;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final AdminShiftCubit _cubit;

  String _deptFilter = 'All Departments';
  String _desigFilter = 'All Designations';
  String _shiftFilter = 'All Shifts';
  bool get _onlyUnassigned => _shiftFilter == 'Unassigned';

  ShiftManagementTab _activeTab = ShiftManagementTab.schedule;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isMonthlyPeriod = true;
  int _selectedWeek = 1;
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;

  static const _fullMonths = [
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

  static const _shortMonths = [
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
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _cubit = AdminShiftCubit(repository: widget.repository)
      ..load(
        targetMonth: _selectedMonth,
        targetWeek: _isMonthlyPeriod ? null : _selectedWeek,
      );
  }

  void _onScroll() {
    if (_activeTab != ShiftManagementTab.schedule &&
        _activeTab != ShiftManagementTab.calendar) {
      return;
    }
    if (!_scrollController.hasClients || _isLoadingMore) return;
    final pos = _scrollController.position;
    if (pos.maxScrollExtent > 0 && pos.pixels < pos.maxScrollExtent - 220) {
      return;
    }
    _loadMoreRoster();
  }

  void _loadMoreRoster() {
    if (_isLoadingMore) return;
    final total = _filteredRecords(_cubit.state.ui.records).length;
    if (_visibleCount >= total) return;

    setState(() => _isLoadingMore = true);
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() {
        _visibleCount = (_visibleCount + _pageSize).clamp(0, total);
        _isLoadingMore = false;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchCtrl.dispose();
    _cubit.close();
    super.dispose();
  }

  String get _periodLabel {
    final mName = _fullMonths[_selectedMonth.month - 1];
    if (_isMonthlyPeriod) {
      return '$mName ${_selectedMonth.year}';
    }
    return '${_shortMonths[_selectedMonth.month - 1]} ${_selectedMonth.year} • W$_selectedWeek';
  }

  List<AdminShiftEmployeeItem> _filteredRecords(
    List<AdminShiftEmployeeItem> all,
  ) {
    final query = _searchCtrl.text.trim().toLowerCase();
    return all.where((item) {
      if (query.isNotEmpty) {
        final matchesName = item.name.toLowerCase().contains(query);
        final matchesId = item.employeeId.toLowerCase().contains(query);
        final matchesDesig = item.designation.toLowerCase().contains(query);
        final matchesDept = item.department.toLowerCase().contains(query);
        final matchesShift =
            item.shiftCode.toLowerCase().contains(query) ||
            item.shiftName.toLowerCase().contains(query);
        if (!matchesName &&
            !matchesId &&
            !matchesDesig &&
            !matchesDept &&
            !matchesShift) {
          return false;
        }
      }
      if (_deptFilter != 'All Departments' && item.department != _deptFilter) {
        return false;
      }
      if (_desigFilter != 'All Designations' &&
          item.designation != _desigFilter) {
        return false;
      }
      if (_onlyUnassigned) return !item.isAssigned;
      return _shiftFilter == 'All Shifts' ||
          (item.isAssigned && item.shiftCode == _shiftFilter);
    }).toList();
  }

  static const _departmentNames = [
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
  static const _designationNames = [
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

  List<String> _departments(List<AdminShiftEmployeeItem> records) {
    final set = <String>{..._departmentNames};
    for (final r in records) {
      if (r.department.trim().isNotEmpty) set.add(r.department.trim());
    }
    final list = set.toList()..sort();
    return ['All Departments', ...list];
  }

  List<String> _designations(List<AdminShiftEmployeeItem> records) {
    final set = <String>{..._designationNames};
    for (final r in records) {
      if (r.designation.trim().isNotEmpty) set.add(r.designation.trim());
    }
    final list = set.toList()..sort();
    return ['All Designations', ...list];
  }

  void _selectShiftFilter(String value) {
    setState(() {
      _shiftFilter = value;
      _visibleCount = _pageSize;
      _isLoadingMore = false;
    });
  }

  void _shiftPeriod(int delta) {
    setState(() {
      _visibleCount = _pageSize;
      _isLoadingMore = false;
      if (_isMonthlyPeriod) {
        _selectedMonth = DateTime(
          _selectedMonth.year,
          _selectedMonth.month + delta,
        );
      } else {
        var nextWeek = _selectedWeek + delta;
        if (nextWeek < 1) {
          _selectedMonth = DateTime(
            _selectedMonth.year,
            _selectedMonth.month - 1,
          );
          _selectedWeek = 5;
        } else if (nextWeek > 5) {
          _selectedMonth = DateTime(
            _selectedMonth.year,
            _selectedMonth.month + 1,
          );
          _selectedWeek = 1;
        } else {
          _selectedWeek = nextWeek;
        }
      }
    });
    _cubit.selectPeriod(
      targetMonth: _selectedMonth,
      targetWeek: _isMonthlyPeriod ? null : _selectedWeek,
    );
  }

  Future<void> _openQuickAssignment(
    AdminShiftUi ui, {
    AdminShiftEmployeeItem? employee,
  }) async {
    var employees = ui.allEmployees;
    if (employee != null &&
        !employees.any(
          (e) =>
              e.employeeId.trim().toLowerCase() ==
              employee.employeeId.trim().toLowerCase(),
        )) {
      employees = [
        AdminShiftEmployeeOption(
          employeeId: employee.employeeId,
          name: employee.name,
          department: employee.department,
          designation: employee.designation,
          currentShiftName: employee.shiftName,
        ),
        ...employees,
      ];
    }
    final saved = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .93,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [PortalColors.brand, PortalColors.brandLight],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 13, 8, 14),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.calendar_month_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Assign Employee Shift',
                                    style: portalText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Assign shift & work by Date Range, Week-Wise (W1–W5), or Monthly',
                                    style: portalText(
                                      fontSize: 11.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.maybePop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                              color: Colors.white70,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ShiftQuickAssignmentCard(
                    employees: employees,
                    shifts: ui.assignmentShifts,
                    workAssignments: ui.workTypes,
                    selectedMonth: _selectedMonth,
                    onAssign: _cubit.assignShift,
                    initialEmployee: employee,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || saved == null) return;
    final refreshFailed = _cubit.state is AdminShiftFailureState;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(refreshFailed
            ? 'Shift assigned. Pull to refresh the roster.'
            : 'Shift assigned to $saved ${saved == 1 ? "employee" : "employees"}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCreateShift() async {
    final action = await showShiftCreateActionSheet(context);
    if (action == null || !mounted) return;

    final created = await showCreateShiftSheet(
      context,
      isBrake: action == ShiftCreateAction.brake,
      onCreate: _cubit.createShift,
    );
    if (created == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Shift "${created.shiftName}" created'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickFilterOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required Iterable<String> items,
    Map<String, String> labels = const {},
    required String selected,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showShiftSearchPickerSheet<String>(
      context: context,
      title: title,
      subtitle: subtitle,
      icon: icon,
      selectedValue: selected,
      options: [
        for (final item in items)
          ShiftPickerOption(value: item, title: labels[item] ?? item),
      ],
    );
    if (picked == null || !mounted) return;
    onSelected(picked);
  }

  Future<void> _handleEditEmployee(
    AdminShiftEmployeeItem item,
    AdminShiftUi ui,
  ) async {
    await _openQuickAssignment(ui, employee: item);
  }

  Future<void> _handleDeleteEmployee(
    AdminShiftEmployeeItem item,
    AdminShiftUi ui,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Remove shift?',
          style: portalText(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        content: Text(
          '${item.name} shift assignment will be removed.',
          style: portalText(fontSize: 13, color: PortalColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: portalText(
                fontWeight: FontWeight.w700,
                color: PortalColors.muted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: portalText(
                fontWeight: FontWeight.w800,
                color: const Color(0xFFE11D48),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final type = item.shiftCode.replaceFirst('Shift ', '').trim();
    final shift = ui.masterShifts
        .where((s) => s.shiftType == type && s.id.isNotEmpty)
        .firstOrNull;
    if (shift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shift id not found'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final error = await _cubit.deleteShift(shift.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Shift deleted'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: PortalSystemUi.darkStatusBar,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const HomeSideDrawer(),
        drawerScrimColor: PortalColors.brand.withValues(alpha: 0.28),
        backgroundColor: PortalColors.background,
        body: PortalSafeArea(
          bottom: false,
          statusBarColor: PortalColors.brand,
          child: Column(
            children: [
              _TopBar(onMenuTap: () => _scaffoldKey.currentState?.openDrawer()),
              Expanded(
                child: BlocBuilder<AdminShiftCubit, AdminShiftState>(
                  bloc: _cubit,
                  builder: (context, state) {
                    final ui = state.ui;
                    final list = _filteredRecords(ui.records);
                    final isLoading =
                        state is AdminShiftLoading && ui.records.isEmpty;
                    final failureState = state is AdminShiftFailureState
                        ? state
                        : null;
                    final isFailure =
                        failureState != null && ui.records.isEmpty;
                    final departments = _departments(ui.records);
                    final designations = _designations(ui.records);
                    final stats = ui.stats;
                    final shown = list.take(_visibleCount).toList();

                    if (isLoading) {
                      return const AdminListShimmer(statCount: 4, cardCount: 5);
                    }

                    if (isFailure) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: const Icon(
                                  Icons.wifi_off_rounded,
                                  size: 28,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Failed to Load Shifts',
                                style: portalText(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.heading,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                failureState.message,
                                textAlign: TextAlign.center,
                                style: portalText(
                                  fontSize: 12.5,
                                  color: PortalColors.muted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: PortalColors.brand,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => _cubit.load(),
                                child: Text(
                                  'Retry',
                                  style: portalText(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: PortalColors.brand,
                      onRefresh: () {
                        setState(() {
                          _visibleCount = _pageSize;
                          _isLoadingMore = false;
                        });
                        return _cubit.load(
                          isRefresh: true,
                          targetMonth: _selectedMonth,
                          targetWeek: _isMonthlyPeriod ? null : _selectedWeek,
                        );
                      },
                      child: ListView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                        children: [
                          ShiftActionHeaderButtons(
                            onAssignTap: () => _openQuickAssignment(ui),
                            onCreateTap: _handleCreateShift,
                          ),
                          const SizedBox(height: 10),
                          ShiftKpiGrid(
                            stats: stats,
                            onTotalTap: () {
                              if (_onlyUnassigned) {
                                _selectShiftFilter('All Shifts');
                              }
                            },
                            onAssignedTap: () {
                              if (_onlyUnassigned) {
                                _selectShiftFilter('All Shifts');
                              }
                            },
                          ),
                          const SizedBox(height: 11),
                          ShiftSearchField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {
                              _visibleCount = _pageSize;
                              _isLoadingMore = false;
                            }),
                          ),
                          const SizedBox(height: 8),
                          ShiftFilterPillsRow(
                            deptLabel: _deptFilter,
                            roleLabel: _desigFilter,
                            shiftLabel: _shiftFilter,
                            onDeptTap: () => _pickFilterOption(
                              title: 'Department',
                              subtitle: 'Filter staff by department',
                              icon: Icons.apartment_rounded,
                              items: departments,
                              selected: _deptFilter,
                              onSelected: (v) => setState(() {
                                _deptFilter = v;
                                _visibleCount = _pageSize;
                                _isLoadingMore = false;
                              }),
                            ),
                            onRoleTap: () => _pickFilterOption(
                              title: 'Role / Designation',
                              subtitle: 'Filter staff by role',
                              icon: Icons.badge_outlined,
                              items: designations,
                              selected: _desigFilter,
                              onSelected: (v) => setState(() {
                                _desigFilter = v;
                                _visibleCount = _pageSize;
                                _isLoadingMore = false;
                              }),
                            ),
                            onShiftTap: () {
                              final shifts = ui.shiftFilterLabels;
                              _pickFilterOption(
                                title: 'Shift',
                                subtitle: 'Filter staff by shift',
                                icon: Icons.schedule_rounded,
                                items: shifts.keys,
                                labels: shifts,
                                selected: _shiftFilter,
                                onSelected: _selectShiftFilter,
                              );
                            },
                            onDeptClear: () => setState(() {
                              _deptFilter = 'All Departments';
                              _visibleCount = _pageSize;
                              _isLoadingMore = false;
                            }),
                            onRoleClear: () => setState(() {
                              _desigFilter = 'All Designations';
                              _visibleCount = _pageSize;
                              _isLoadingMore = false;
                            }),
                            onShiftClear: () =>
                                _selectShiftFilter('All Shifts'),
                          ),
                          const SizedBox(height: 12),
                          ShiftOverviewCard(records: ui.records),
                          const SizedBox(height: 12),
                          ShiftViewTabsAndPeriodBar(
                            activeTab: _activeTab,
                            onTabChanged: (t) => setState(() {
                              _activeTab = t;
                              _visibleCount = _pageSize;
                              _isLoadingMore = false;
                            }),
                            periodLabel: _periodLabel,
                            isMonthly: _isMonthlyPeriod,
                            onModeChanged: (monthly) {
                              setState(() => _isMonthlyPeriod = monthly);
                              _cubit.selectPeriod(
                                targetMonth: _selectedMonth,
                                targetWeek: monthly ? null : _selectedWeek,
                              );
                            },
                            onPrevPeriod: () => _shiftPeriod(-1),
                            onNextPeriod: () => _shiftPeriod(1),
                          ),
                          const SizedBox(height: 12),
                          if (_activeTab == ShiftManagementTab.schedule) ...[
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.groups_outlined,
                                    size: 17,
                                    color: PortalColors.brand,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      _onlyUnassigned
                                          ? 'Unassigned Staff'
                                          : 'Staff Roster',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: portalText(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: PortalColors.heading,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (shown.isEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 30,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: PortalColors.border,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'No shift assignments found',
                                  style: portalText(
                                    fontSize: 12,
                                    color: PortalColors.muted,
                                  ),
                                ),
                              )
                            else ...[
                              for (final item in shown) ...[
                                ShiftRosterCard(
                                  item: item,
                                  onEditTap: () =>
                                      _handleEditEmployee(item, ui),
                                  onDeleteTap: () =>
                                      _handleDeleteEmployee(item, ui),
                                ),
                              const SizedBox(height: 10),
                            ],
                              if (_isLoadingMore)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: PortalColors.brand,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ] else if (_activeTab ==
                              ShiftManagementTab.calendar) ...[
                            ShiftCalendarSection(
                              month: _selectedMonth,
                              records: shown,
                              isMonthly: _isMonthlyPeriod,
                              selectedWeek: _selectedWeek,
                              hasMore: shown.length < list.length,
                              onEmployeeTap: (item) =>
                                  showEmployeeScheduleDetailSheet(
                                    context: context,
                                    item: item,
                                    onEdit: () => _handleEditEmployee(item, ui),
                                    onUnassign: () {
                                      _cubit.unassignEmployee(item.id);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Removed shift for ${item.name}',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                  ),
                            ),
                          ] else ...[
                            ShiftDistributionSection(records: list),
                          ],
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
                Text(
                  'Shift Management',
                  style: portalText(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Monitoring & Schedules',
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
