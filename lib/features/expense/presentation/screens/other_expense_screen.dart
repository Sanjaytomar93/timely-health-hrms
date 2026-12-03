import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/other_expense/data/datasources/admin_other_expense_remote_datasource.dart';
import 'package:timelay_health/features/admin/other_expense/domain/failures/admin_other_expense_failure.dart';
import 'package:timelay_health/features/admin/other_expense/presentation/models/admin_other_expense_model.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/expense/presentation/widgets/add_other_expense_sheet.dart';
import 'package:timelay_health/features/holidays/presentation/widgets/top_calendar_button.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class OtherExpenseScreen extends StatefulWidget {
  const OtherExpenseScreen({super.key});

  @override
  State<OtherExpenseScreen> createState() => _OtherExpenseScreenState();
}

class _OtherExpenseScreenState extends State<OtherExpenseScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCtrl = TextEditingController();
  final _remote = AdminOtherExpenseRemoteDataSource();

  static const _periodOptions = <String>[
    'All',
    'Today',
    'This Month',
    'This Year',
  ];
  static const _statusOptions = <String>[
    'All Statuses',
    'Pending',
    'Submitted',
    'Verified',
    'Settled',
  ];
  static const _paymentModes = <String>[
    'Cash',
    'UPI',
    'Bank Transfer',
    'Card',
  ];

  List<AdminOtherExpenseItem> _records = const [];
  List<ExpenseCategoryItem> _categories = const [];
  bool _loading = true;
  String? _error;

  String _periodFilter = 'All';
  String _categoryFilter = 'All Categories';
  String _statusFilter = 'All Statuses';
  DateTime? _selectedMonthYear;
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _employeeKey {
    final emp = AuthSession.currentEmployee;
    if (emp == null) return '';
    final code = emp.performanceCode.trim();
    if (code.isNotEmpty) return code.toLowerCase();
    return emp.employeeId.trim().toLowerCase();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    List<ExpenseCategoryItem> categories = _categories;
    try {
      categories = await _remote.getAllCategories();
    } catch (_) {}

    try {
      final remoteRecords = await _remote.getAllOtherExpenses(
        page: 1,
        limit: 100,
      );
      final key = _employeeKey;
      final mine = key.isEmpty
          ? remoteRecords
          : remoteRecords
              .where((e) => e.employeeId.trim().toLowerCase() == key)
              .toList();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _records = mine;
        _loading = false;
        _error = null;
      });
    } on AdminOtherExpenseFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _records = const [];
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _records = const [];
        _loading = false;
        _error = 'Failed to load other expenses.';
      });
    }
  }

  List<AdminOtherExpenseItem> get _filteredRecords {
    final query = _searchCtrl.text.trim().toLowerCase();
    final now = DateTime.now();

    return _records.where((item) {
      if (query.isNotEmpty) {
        final match = item.title.toLowerCase().contains(query) ||
            item.description.toLowerCase().contains(query) ||
            item.category.toLowerCase().contains(query) ||
            item.paymentMode.toLowerCase().contains(query);
        if (!match) return false;
      }

      if (_categoryFilter != 'All Categories' &&
          item.category != _categoryFilter) {
        return false;
      }

      if (_statusFilter != 'All Statuses' &&
          item.status.label != _statusFilter) {
        return false;
      }

      if (_periodFilter == 'Today') {
        if (!_isSameDay(item.dateTime, now)) return false;
      } else if (_periodFilter == 'This Month') {
        if (item.dateTime.year != now.year ||
            item.dateTime.month != now.month) {
          return false;
        }
      } else if (_periodFilter == 'This Year') {
        if (item.dateTime.year != now.year) return false;
      }

      if (_selectedMonthYear != null) {
        if (item.dateTime.year != _selectedMonthYear!.year ||
            item.dateTime.month != _selectedMonthYear!.month) {
          return false;
        }
      }

      if (_selectedDateRange != null) {
        final start = DateTime(
          _selectedDateRange!.start.year,
          _selectedDateRange!.start.month,
          _selectedDateRange!.start.day,
        );
        final end = DateTime(
          _selectedDateRange!.end.year,
          _selectedDateRange!.end.month,
          _selectedDateRange!.end.day,
          23,
          59,
          59,
        );
        if (item.dateTime.isBefore(start) || item.dateTime.isAfter(end)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String get _monthYearLabel {
    final m = _selectedMonthYear;
    if (m == null) return 'Month';
    return '${PortalFilterPickers.monthAbbr(m.month)} ${m.year}';
  }

  String get _dateRangeLabel {
    final r = _selectedDateRange;
    if (r == null) return 'Date';
    final s = r.start;
    final e = r.end;
    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return PortalFilterPickers.chipDate(s);
    }
    return '${PortalFilterPickers.chipDate(s)} - ${PortalFilterPickers.chipDate(e)}';
  }

  Future<void> _pickFromSheet({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> items,
    required String selected,
    required ValueChanged<String> onPick,
    Color? Function(String item)? dotColorBuilder,
  }) async {
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: title,
      subtitle: subtitle,
      icon: icon,
      items: items,
      selected: selected,
      dotColorBuilder: dotColorBuilder,
    );
    if (picked != null && mounted) onPick(picked);
  }

  Future<void> _pickMonthYear() async {
    final result = await PortalFilterPickers.showMonthYear(
      context: context,
      initial: _selectedMonthYear,
    );
    if (!mounted || result == null) return;
    setState(() {
      _selectedMonthYear = result.year == 0 ? null : result;
    });
  }

  Future<void> _pickDateRange() async {
    final picked = await PortalFilterPickers.showDateRange(
      context: context,
      initialStart: _selectedDateRange?.start,
      initialEnd: _selectedDateRange?.end,
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDateRange = picked);
  }

  Future<void> _confirmDelete(AdminOtherExpenseItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('Remove "${item.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await _remote.deleteOtherExpense(id: item.id);
      if (!mounted) return;
      setState(() {
        _records = _records.where((e) => e.id != item.id).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is AdminOtherExpenseFailure
                ? e.message
                : 'Failed to delete expense.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showView(AdminOtherExpenseItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PortalColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: PortalColors.brandGradient,
                        ),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.title.trim().isNotEmpty
                            ? item.title.trim()[0].toUpperCase()
                            : '?',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title.isEmpty ? 'Untitled' : item.title,
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.category.isEmpty ? 'Others' : item.category,
                            style: portalText(
                              fontSize: 12,
                              color: PortalColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ViewStatusBadge(status: item.status),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: PortalColors.muted,
                      splashRadius: 18,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 14),
                _viewDetailRow('Expense Name', item.title),
                _viewDetailRow('Category', item.category),
                _viewDetailRow('Payment Mode', item.paymentMode),
                _viewDetailRow('Date', item.formattedDate),
                _viewDetailRow('Time', item.formattedTime),
                _viewDetailRow('Created', item.formattedCreatedAt),
                _viewDetailRow('Updated', item.formattedUpdatedAt),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Reason',
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: PortalColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      item.description,
                      style: portalText(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        color: PortalColors.secondaryText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: item.isSettled
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: item.isSettled
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TOTAL AMOUNT',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: item.isSettled
                              ? const Color(0xFF065F46)
                              : const Color(0xFFB45309),
                        ),
                      ),
                      Text(
                        item.formattedAmount,
                        style: portalText(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: item.isSettled
                              ? const Color(0xFF059669)
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _showEditSheet(item);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PortalColors.brand,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Edit Expense',
                      style: portalText(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _viewDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.right,
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: PortalColors.heading,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditSheet(AdminOtherExpenseItem item) async {
    final updated = await showModalBottomSheet<AdminOtherExpenseItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _EditOtherExpenseSheet(
        item: item,
        categories: _categories,
        paymentModes: _paymentModes,
      ),
    );
    if (updated != null && mounted) {
      await _updateRecord(updated);
    }
  }

  Future<void> _updateRecord(AdminOtherExpenseItem updated) async {
    try {
      final serverItem = await _remote.updateOtherExpenseStatus(
        id: updated.id,
        paymentStatus: updated.status,
        extraFields: {
          'category': updated.category,
          'expenseName': updated.title,
          'title': updated.title,
          'amount': updated.amount,
          'date': updated.dateTime.toIso8601String(),
          'paymentMode': updated.paymentMode,
          'reason': updated.description,
          'description': updated.description,
        },
      );
      if (!mounted) return;
      final resolved = serverItem ?? updated;
      setState(() {
        _records =
            _records.map((e) => e.id == updated.id ? resolved : e).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense updated successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on AdminOtherExpenseFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update expense.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showComingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label — coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openAddExpense() async {
    final added = await showAddOtherExpenseSheet(
      context,
      categories: _categories,
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense submitted successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRecords;
    final totalAmount = filtered.fold<double>(0, (s, e) => s + e.amount);
    final pendingCount =
        filtered.where((e) => e.status == OtherExpenseStatus.pending).length;
    final settledCount =
        filtered.where((e) => e.status == OtherExpenseStatus.settled).length;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: PortalColors.background,
      drawer: const HomeSideDrawer(),
      drawerScrimColor: PortalColors.brand.withValues(alpha: 0.28),
      body: PortalSafeArea(
        bottom: false,
        child: Column(
          children: [
            _MyExpensesAppBar(
              onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            Expanded(
              child: _loading
                  ? const OtherExpenseShimmer()
                  : RefreshIndicator(
                      color: PortalColors.brand,
                      onRefresh: _loadData,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                        children: [
                          _SummaryCard(
                            totalAmount: AdminOtherExpenseItem.formatInr(
                              totalAmount,
                            ),
                            totalClaims: filtered.length,
                            pendingCount: pendingCount,
                            settledCount: settledCount,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _AddExpenseButton(
                                  onTap: _openAddExpense,
                                ),
                              ),
                              const SizedBox(width: 10),
                              _ExportButton(
                                onTap: () => _showComingSoon('Export'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _SearchField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 16,
                                child: _FilterLineChip(
                                  icon: Icons.tune_rounded,
                                  label: _periodFilter == 'All'
                                      ? 'All'
                                      : _periodFilter,
                                  isActive: _periodFilter != 'All',
                                  onClear: () => setState(
                                    () => _periodFilter = 'All',
                                  ),
                                  onTap: () => _pickFromSheet(
                                    title: 'Select Period',
                                    subtitle: 'Filter expenses by timeframe',
                                    icon: Icons.tune_rounded,
                                    items: _periodOptions,
                                    selected: _periodFilter,
                                    onPick: (v) => setState(() {
                                      _periodFilter = v;
                                      if (v != 'All') {
                                        _selectedMonthYear = null;
                                        _selectedDateRange = null;
                                      }
                                    }),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                flex: 26,
                                child: _FilterLineChip(
                                  icon: Icons.category_outlined,
                                  label: _categoryFilter == 'All Categories'
                                      ? 'Category'
                                      : _categoryFilter,
                                  isActive:
                                      _categoryFilter != 'All Categories',
                                  onClear: () => setState(
                                    () =>
                                        _categoryFilter = 'All Categories',
                                  ),
                                  onTap: () => _pickFromSheet(
                                    title: 'Select Category',
                                    subtitle: 'Filter by expense category',
                                    icon: Icons.category_outlined,
                                    items: [
                                      'All Categories',
                                      ..._categories.map((c) => c.name),
                                    ],
                                    selected: _categoryFilter,
                                    dotColorBuilder: (name) =>
                                        name == 'All Categories'
                                            ? null
                                            : PortalColors.brand,
                                    onPick: (v) =>
                                        setState(() => _categoryFilter = v),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                flex: 21,
                                child: _FilterLineChip(
                                  icon: Icons.outlined_flag_rounded,
                                  label: _statusFilter == 'All Statuses'
                                      ? 'Status'
                                      : _statusFilter,
                                  isActive: _statusFilter != 'All Statuses',
                                  onClear: () => setState(
                                    () => _statusFilter = 'All Statuses',
                                  ),
                                  onTap: () => _pickFromSheet(
                                    title: 'Select Status',
                                    subtitle: 'Filter by settlement status',
                                    icon: Icons.outlined_flag_rounded,
                                    items: _statusOptions,
                                    selected: _statusFilter,
                                    onPick: (v) =>
                                        setState(() => _statusFilter = v),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                flex: 20,
                                child: _FilterLineChip(
                                  icon: Icons.calendar_month_outlined,
                                  label: _monthYearLabel,
                                  isActive: _selectedMonthYear != null,
                                  onClear: () => setState(
                                    () => _selectedMonthYear = null,
                                  ),
                                  onTap: _pickMonthYear,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                flex: 17,
                                child: _FilterLineChip(
                                  icon: Icons.calendar_today_outlined,
                                  label: _dateRangeLabel,
                                  isActive: _selectedDateRange != null,
                                  onClear: () => setState(
                                    () => _selectedDateRange = null,
                                  ),
                                  onTap: _pickDateRange,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 15,
                                color: PortalColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'RECENT CLAIMS',
                                style: portalText(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.muted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_error != null && filtered.isEmpty)
                            _ErrorBox(
                              message: _error!,
                              onRetry: _loadData,
                            )
                          else if (filtered.isEmpty)
                            const _EmptyClaims()
                          else
                            ...filtered.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ClaimCard(
                                  item: item,
                                  onView: () => _showView(item),
                                  onEdit: () => _showEditSheet(item),
                                  onDelete: () => _confirmDelete(item),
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
      bottomNavigationBar: EmployeeBottomNav(
        currentIndex: 3,
        onTap: (i) => EmployeeHomeShell.goToTab(context, i),
      ),
    );
  }
}

class _MyExpensesAppBar extends StatelessWidget {
  const _MyExpensesAppBar({required this.onMenuTap});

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
                  'My Expenses',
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
                  'Submit & track your expense claims',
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
          const TopNotificationButton(
            asset: 'assets/icons/expense/ic_notification.svg',
          ),
          const SizedBox(width: 12),
          const TopCalendarButton(
            asset: 'assets/icons/expense/ic_notification_cal.svg',
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalAmount,
    required this.totalClaims,
    required this.pendingCount,
    required this.settledCount,
  });

  final String totalAmount;
  final int totalClaims;
  final int pendingCount;
  final int settledCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF2A2452),
            Color(0xFF3D3470),
            Color(0xFF4B4285),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: PortalColors.brand.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL AMOUNT',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.65),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      totalAmount,
                      style: portalText(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'claimed amount',
                      style: portalText(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'TOTAL CLAIMS',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.65),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$totalClaims',
                      style: portalText(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'records submitted',
                      style: portalText(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatusStatBox(
                  title: 'PENDING',
                  subtitle: 'awaiting approval',
                  value: '$pendingCount',
                  titleColor: const Color(0xFFFBBF24),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatusStatBox(
                  title: 'SETTLED',
                  subtitle: 'amount paid',
                  value: '$settledCount',
                  titleColor: const Color(0xFF93C5FD),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusStatBox extends StatelessWidget {
  const _StatusStatBox({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.titleColor,
  });

  final String title;
  final String subtitle;
  final String value;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: portalText(
                    fontSize: 10.5,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: portalText(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x081C1B29),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: portalText(
          fontSize: 13.5,
          color: PortalColors.heading,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Search expense...',
          hintStyle: portalText(
            fontSize: 13.5,
            color: PortalColors.muted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF94A3B8),
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _AddExpenseButton extends StatelessWidget {
  const _AddExpenseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: PortalColors.brandGradient,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                'Add Expense',
                style: portalText(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF10B981).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: const SizedBox(
          width: 50,
          height: 50,
          child: Icon(
            Icons.download_rounded,
            color: Color(0xFF10B981),
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _FilterLineChip extends StatelessWidget {
  const _FilterLineChip({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? PortalColors.brand : const Color(0xFF1E293B);
    return Material(
      color: isActive ? PortalColors.brandTint : Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isActive
                  ? PortalColors.brand.withValues(alpha: 0.32)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          alignment: Alignment.center,
          child: isActive
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 12, color: fg),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                    if (onClear != null)
                      GestureDetector(
                        onTap: onClear,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 12,
                            color: fg,
                          ),
                        ),
                      ),
                  ],
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 12.5, color: fg),
                      const SizedBox(width: 3),
                      Text(
                        label,
                        maxLines: 1,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                      const SizedBox(width: 1),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: fg,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.item,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminOtherExpenseItem item;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x081C1B29),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title.isEmpty ? 'Untitled' : item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: PortalColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                item.formattedAmount,
                style: portalText(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: PortalColors.heading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.category.isEmpty ? 'Others' : item.category,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${item.formattedDate} • ${item.paymentMode}',
                style: portalText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: PortalColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _PendingBadge(status: item.status),
              const Spacer(),
              _IconAction(
                icon: Icons.visibility_outlined,
                bg: const Color(0xFFEFF6FF),
                fg: const Color(0xFF2563EB),
                onTap: onView,
              ),
              const SizedBox(width: 7),
              _IconAction(
                icon: Icons.edit_outlined,
                bg: const Color(0xFFECFDF5),
                fg: const Color(0xFF059669),
                onTap: onEdit,
              ),
              const SizedBox(width: 7),
              _IconAction(
                icon: Icons.delete_outline_rounded,
                bg: const Color(0xFFFFF1F2),
                fg: const Color(0xFFE11D48),
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PendingBadge extends StatelessWidget {
  const _PendingBadge({required this.status});

  final OtherExpenseStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, dot) = switch (status) {
      OtherExpenseStatus.settled => (
          const Color(0xFFEFF6FF),
          const Color(0xFF2563EB),
          const Color(0xFF2563EB),
        ),
      OtherExpenseStatus.verified => (
          const Color(0xFFEEF2FF),
          const Color(0xFF4F46E5),
          const Color(0xFF4F46E5),
        ),
      OtherExpenseStatus.submitted => (
          const Color(0xFFF5F3FF),
          const Color(0xFF7C3AED),
          const Color(0xFF7C3AED),
        ),
      OtherExpenseStatus.pending => (
          const Color(0xFFFFFBEB),
          const Color(0xFFD97706),
          const Color(0xFFF59E0B),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 16, color: fg),
        ),
      ),
    );
  }
}

class _ViewStatusBadge extends StatelessWidget {
  const _ViewStatusBadge({required this.status});

  final OtherExpenseStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, border, text) = switch (status) {
      OtherExpenseStatus.settled => (
          const Color(0xFFECFDF5),
          const Color(0xFFA7F3D0),
          const Color(0xFF059669),
        ),
      OtherExpenseStatus.verified => (
          const Color(0xFFEFF6FF),
          const Color(0xFFBFDBFE),
          const Color(0xFF2563EB),
        ),
      OtherExpenseStatus.submitted => (
          const Color(0xFFF5F3FF),
          const Color(0xFFDDD6FE),
          const Color(0xFF7C3AED),
        ),
      OtherExpenseStatus.pending => (
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFD97706),
        ),
    };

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
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(color: text, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditOtherExpenseSheet extends StatefulWidget {
  const _EditOtherExpenseSheet({
    required this.item,
    required this.categories,
    required this.paymentModes,
  });

  final AdminOtherExpenseItem item;
  final List<ExpenseCategoryItem> categories;
  final List<String> paymentModes;

  @override
  State<_EditOtherExpenseSheet> createState() => _EditOtherExpenseSheetState();
}

class _EditOtherExpenseSheetState extends State<_EditOtherExpenseSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late String _category;
  late String _paymentMode;
  late DateTime _expenseDate;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.item.title);
    _amountCtrl = TextEditingController(
      text: widget.item.amount == widget.item.amount.roundToDouble()
          ? widget.item.amount.toStringAsFixed(0)
          : widget.item.amount.toStringAsFixed(1),
    );
    _descCtrl = TextEditingController(text: widget.item.description);
    _category = widget.item.category;
    _paymentMode = widget.item.paymentMode;
    _expenseDate = widget.item.dateTime;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  List<String> get _categoryNames {
    final names = widget.categories
        .map((c) => c.name.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    if (_category.isNotEmpty && !names.contains(_category)) {
      return [_category, ...names];
    }
    if (names.isEmpty) return [_category.isEmpty ? 'Others' : _category];
    return names;
  }

  Future<void> _pickCategory() async {
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Select Category',
      subtitle: 'Choose expense category',
      icon: Icons.category_outlined,
      items: _categoryNames,
      selected: _category,
      dotColorBuilder: (_) => PortalColors.brand,
    );
    if (picked != null && mounted) setState(() => _category = picked);
  }

  Future<void> _pickPaymentMode() async {
    final choices = widget.paymentModes.contains(_paymentMode)
        ? widget.paymentModes
        : [_paymentMode, ...widget.paymentModes];
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Payment Mode',
      subtitle: 'Select payment method',
      icon: Icons.payments_outlined,
      items: choices,
      selected: _paymentMode,
    );
    if (picked != null && mounted) setState(() => _paymentMode = picked);
  }

  Future<void> _pickExpenseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: PortalColors.brand),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _expenseDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _expenseDate.hour,
        _expenseDate.minute,
      );
    });
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid expense name and amount.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      widget.item.copyWith(
        title: title,
        amount: amount,
        description: _descCtrl.text.trim(),
        category: _category,
        paymentMode: _paymentMode,
        dateTime: _expenseDate,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: portalText(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: PortalColors.secondaryText,
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: PortalColors.brand, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: PortalColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: PortalColors.brandGradient,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.edit_note_rounded,
                    size: 21,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Expense',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Update your expense details',
                        style: portalText(
                          fontSize: 12,
                          color: PortalColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Material(
                  color: const Color(0xFFF1F5F9),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Category'),
                      _EditSelectorBox(
                        label: _category.isEmpty ? 'Select' : _category,
                        dotColor: PortalColors.brand,
                        onTap: _pickCategory,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Expense Name'),
                      TextField(
                        controller: _titleCtrl,
                        style: portalText(fontSize: 13.5),
                        decoration: _inputDeco('Expense name'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Amount (₹)'),
                      TextField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: portalText(fontSize: 13.5),
                        decoration: _inputDeco('0'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Date'),
                      InkWell(
                        onTap: _pickExpenseDate,
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AdminOtherExpenseItem.formatDateOnly(
                                    _expenseDate,
                                  ),
                                  style: portalText(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: PortalColors.heading,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: Color(0xFF475569),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _fieldLabel('Payment Mode'),
            _EditSelectorBox(
              label: _paymentMode.isEmpty ? 'Select Mode' : _paymentMode,
              onTap: _pickPaymentMode,
            ),
            const SizedBox(height: 12),
            _fieldLabel('Reason'),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              style: portalText(fontSize: 13),
              decoration: _inputDeco('Reason'),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: PortalColors.brand,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Save Changes',
                style: portalText(
                  fontSize: 14,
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
}

class _EditSelectorBox extends StatelessWidget {
  const _EditSelectorBox({
    required this.label,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyClaims extends StatelessWidget {
  const _EmptyClaims();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 36,
            color: PortalColors.brand.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 10),
          Text(
            'No claims found',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: PortalColors.heading,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add an expense to get started.',
            style: portalText(fontSize: 12.5, color: PortalColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: portalText(fontSize: 13, color: PortalColors.muted),
          ),
          const SizedBox(height: 10),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
