import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/other_expense/data/datasources/admin_other_expense_remote_datasource.dart';
import 'package:timelay_health/features/admin/other_expense/domain/failures/admin_other_expense_failure.dart';
import 'package:timelay_health/features/admin/other_expense/presentation/models/admin_other_expense_model.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';

class AdminOtherExpenseScreen extends StatefulWidget {
  const AdminOtherExpenseScreen({super.key});

  @override
  State<AdminOtherExpenseScreen> createState() =>
      _AdminOtherExpenseScreenState();
}

class _AdminOtherExpenseScreenState extends State<AdminOtherExpenseScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  final AdminOtherExpenseRemoteDataSource _remote =
      AdminOtherExpenseRemoteDataSource();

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

  static const _months = <String>[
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
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _records = remoteRecords;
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
        final match = item.employeeName.toLowerCase().contains(query) ||
            item.employeeId.toLowerCase().contains(query) ||
            item.title.toLowerCase().contains(query) ||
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
        if (item.dateTime.year != now.year ||
            item.dateTime.month != now.month ||
            item.dateTime.day != now.day) {
          return false;
        }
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
        final day = DateTime(
          item.dateTime.year,
          item.dateTime.month,
          item.dateTime.day,
        );
        final start = DateTime(
          _selectedDateRange!.start.year,
          _selectedDateRange!.start.month,
          _selectedDateRange!.start.day,
        );
        final end = DateTime(
          _selectedDateRange!.end.year,
          _selectedDateRange!.end.month,
          _selectedDateRange!.end.day,
        );
        if (day.isBefore(start) || day.isAfter(end)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  String _formatDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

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
      return _formatDate(s);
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
    final picked = await _showOptionPickerSheet(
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
    final result = await showModalBottomSheet<DateTime?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _MonthYearPickerSheet(
        initial: _selectedMonthYear,
        months: _months,
      ),
    );
    if (!mounted) return;
    // Sentinel year 0 means user clicked "All Months" (clear)
    if (result == null) return;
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
    setState(() {
      _selectedDateRange = picked;
    });
  }

  Future<void> _openCategoriesSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _CategoriesManagerSheet(
        categories: _categories,
        selectedCategory: _categoryFilter,
        onSelectCategory: (cat) {
          Navigator.of(ctx).pop();
          setState(() => _categoryFilter = cat);
        },
        onAddCategory: (name) async {
          final created = await _remote.addCategory(
            name: name,
            color: '#26204A',
          );
          if (!mounted) return created;
          setState(() {
            _categories = [..._categories, created];
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Category "${created.name}" added'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return created;
        },
        onRenameCategory: (cat, newName) async {
          final updatedItem = await _remote.updateCategory(
            id: cat.id,
            name: newName,
          );
          if (!mounted) return updatedItem;
          final resolved = updatedItem ?? cat.copyWith(name: newName);
          setState(() {
            _categories = _categories
                .map((c) => c.id == cat.id ? resolved : c)
                .toList();
            _records = _records
                .map((r) => r.category == cat.name
                    ? r.copyWith(category: resolved.name)
                    : r)
                .toList();
            if (_categoryFilter == cat.name) {
              _categoryFilter = resolved.name;
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Category updated to "${resolved.name}"'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return resolved;
        },
        onDeleteCategory: (cat) async {
          await _remote.deleteCategory(id: cat.id);
          if (!mounted) return;
          setState(() {
            _categories = _categories.where((c) => c.id != cat.id).toList();
            if (_categoryFilter == cat.name) {
              _categoryFilter = 'All Categories';
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Category "${cat.name}" deleted'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportCsv(List<AdminOtherExpenseItem> items) async {
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No expenses to export for current filters.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final action = await OpCsvDelivery.showActionSheet(
      context: context,
      title: 'Export Other Expenses',
      subtitle: '${items.length} record${items.length == 1 ? '' : 's'} ready',
    );
    if (action == null || !mounted) return;

    final csv = OpCsvDelivery.buildCsv(
      headers: const [
        'EmployeeName',
        'EmployeeId',
        'Category',
        'ExpenseName',
        'Amount',
        'PaymentMode',
        'Date',
        'CreatedAt',
        'UpdatedAt',
        'Reason',
        'Status',
      ],
      rows: items
          .map(
            (e) => [
              e.employeeName,
              e.employeeId,
              e.category,
              e.title,
              e.amount == e.amount.roundToDouble()
                  ? e.amount.toStringAsFixed(0)
                  : e.amount.toStringAsFixed(1),
              e.paymentMode,
              e.formattedDate,
              e.formattedCreatedAt,
              e.formattedUpdatedAt,
              e.description,
              e.status.label,
            ],
          )
          .toList(),
    );

    final fileName = 'other_expenses_${OpCsvDelivery.dateStamp()}.csv';
    final savedPath = await OpCsvDelivery.deliver(
      csvContent: csv,
      fileName: fileName,
      action: action,
      subject: 'Other Expenses Report',
    );
    if (!mounted) return;

    if (action == OpCsvAction.download) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Saved $fileName'
                : 'Exported $fileName',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _updateStatus(
    AdminOtherExpenseItem item,
    OtherExpenseStatus nextStatus,
  ) async {
    try {
      final serverItem = await _remote.updateOtherExpenseStatus(
        id: item.id,
        paymentStatus: nextStatus,
      );
      if (!mounted) return;
      final resolved = serverItem ??
          item.copyWith(
            status: nextStatus,
            updatedAt: DateTime.now(),
          );
      setState(() {
        _records = _records.map((e) => e.id == item.id ? resolved : e).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to ${resolved.status.label}'),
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
          content: Text('Failed to update expense status.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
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

  Future<void> _deleteRecord(AdminOtherExpenseItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Expense',
          style: portalText(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: PortalColors.heading,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${item.title}" (${item.formattedAmount}) by ${item.employeeName}?',
          style: portalText(
            fontSize: 13,
            color: PortalColors.secondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: PortalColors.muted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Delete',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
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
          content: Text('Failed to delete expense.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showViewSheet(AdminOtherExpenseItem item) {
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
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.initial,
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.employeeName,
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${item.employeeId}',
                            style: portalText(
                              fontSize: 12,
                              color: PortalColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(status: item.status),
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
                _detailRow('Expense Name', item.title),
                _detailRow('Category', item.category),
                _detailRow('Payment Mode', item.paymentMode),
                _detailRow('Date', item.formattedDate),
                _detailRow('Time', item.formattedTime),
                _detailRow('Created', item.formattedCreatedAt),
                _detailRow('Updated', item.formattedUpdatedAt),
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
                    onPressed: () async {
                      final nextStatus = item.isSettled
                          ? OtherExpenseStatus.pending
                          : OtherExpenseStatus.settled;
                      Navigator.of(ctx).pop();
                      await _updateStatus(item, nextStatus);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: item.isSettled
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      item.isSettled ? 'Mark as Pending' : 'Mark as Settled',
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

  Widget _detailRow(String label, String value) {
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
          Text(
            value,
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: PortalColors.heading,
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

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRecords;
    final totalAmount = filtered.fold<double>(0, (sum, e) => sum + e.amount);
    final pendingCount = filtered
        .where((e) => e.status == OtherExpenseStatus.pending)
        .length;
    final settledCount = filtered
        .where((e) => e.status == OtherExpenseStatus.settled)
        .length;
    final hasActiveFilters = _searchCtrl.text.trim().isNotEmpty ||
        _periodFilter != 'All' ||
        _categoryFilter != 'All Categories' ||
        _statusFilter != 'All Statuses' ||
        _selectedMonthYear != null ||
        _selectedDateRange != null;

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
                child: _loading
                    ? const AdminListShimmer(statCount: 3, cardCount: 5)
                    : RefreshIndicator(
                        color: PortalColors.brand,
                        onRefresh: _loadData,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                          children: [
                            _OtherExpenseBanner(
                              categoryCount: _categories.length,
                              pendingCount: pendingCount,
                              settledCount: settledCount,
                              totalCount: filtered.length,
                              hasActiveFilters: hasActiveFilters,
                              onResetFilters: () {
                                _searchCtrl.clear();
                                setState(() {
                                  _periodFilter = 'All';
                                  _categoryFilter = 'All Categories';
                                  _statusFilter = 'All Statuses';
                                  _selectedMonthYear = null;
                                  _selectedDateRange = null;
                                });
                              },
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
                                      onPick: (val) => setState(() {
                                        _periodFilter = val;
                                        if (val != 'All') {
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
                                      () => _categoryFilter = 'All Categories',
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
                                      onPick: (val) => setState(
                                        () => _categoryFilter = val,
                                      ),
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
                                      onPick: (val) => setState(
                                        () => _statusFilter = val,
                                      ),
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
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _ActionButton(
                                    icon: Icons.local_offer_outlined,
                                    label: 'Categories',
                                    filled: false,
                                    onTap: _openCategoriesSheet,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _ActionButton(
                                    icon: Icons.file_download_outlined,
                                    label: 'Export',
                                    filled: true,
                                    onTap: () => _exportCsv(filtered),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _HeroSummaryCard(
                              totalAmount:
                                  AdminOtherExpenseItem.formatInr(totalAmount),
                              totalRecords: filtered.length,
                              pendingCount: pendingCount,
                              settledCount: settledCount,
                              activeStatus: _statusFilter,
                              onPendingTap: () => setState(() {
                                _statusFilter = _statusFilter == 'Pending'
                                    ? 'All Statuses'
                                    : 'Pending';
                              }),
                              onSettledTap: () => setState(() {
                                _statusFilter = _statusFilter == 'Settled'
                                    ? 'All Statuses'
                                    : 'Settled';
                              }),
                            ),
                            const SizedBox(height: 18),
                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFECACA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: Color(0xFFDC2626),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: portalText(
                                          fontSize: 12,
                                          color: const Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _loadData,
                                      child: Text(
                                        'Retry',
                                        style: portalText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: PortalColors.brand,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEEF2FF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.receipt_long_outlined,
                                    size: 16,
                                    color: Color(0xFF4F46E5),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Expenses (${filtered.length})',
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: PortalColors.heading,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (filtered.isEmpty)
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 42),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 36,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'No other expenses found',
                                      style: portalText(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: PortalColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (final item in filtered) ...[
                                _OtherExpenseCard(
                                  item: item,
                                  onView: () => _showViewSheet(item),
                                  onEdit: () => _showEditSheet(item),
                                  onDelete: () => _deleteRecord(item),
                                ),
                                const SizedBox(height: 14),
                              ],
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
                  'Other Expenses',
                  style: portalText(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Track & manage expenses',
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

class _OtherExpenseBanner extends StatelessWidget {
  const _OtherExpenseBanner({
    required this.categoryCount,
    required this.pendingCount,
    required this.settledCount,
    required this.totalCount,
    required this.hasActiveFilters,
    required this.onResetFilters,
  });

  final int categoryCount;
  final int pendingCount;
  final int settledCount;
  final int totalCount;
  final bool hasActiveFilters;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF1EFFB),
            Color(0xFFEAF7F2),
          ],
        ),
        border: Border.all(
          color: PortalColors.brand.withValues(alpha: 0.12),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x061C1B29),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              top: -22,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PortalColors.brand.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: PortalColors.brandGradient,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: PortalColors.brand.withValues(alpha: 0.22),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expense Overview',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$categoryCount categories • $pendingCount pending review',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasActiveFilters)
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: onResetFilters,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: PortalColors.brand.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                size: 12.5,
                                color: PortalColors.brand,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Reset',
                                style: portalText(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: PortalColors.brand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 12.5,
                            color: Color(0xFF059669),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$settledCount/$totalCount Settled',
                            style: portalText(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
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
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: portalText(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: PortalColors.heading,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search expenses...',
                hintStyle: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF94A3B8),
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF059669);
    return Material(
      color: filled ? green : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: filled
                ? null
                : Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: filled ? Colors.white : const Color(0xFF1E293B),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: filled ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.totalAmount,
    required this.totalRecords,
    required this.pendingCount,
    required this.settledCount,
    required this.activeStatus,
    required this.onPendingTap,
    required this.onSettledTap,
  });

  final String totalAmount;
  final int totalRecords;
  final int pendingCount;
  final int settledCount;
  final String activeStatus;
  final VoidCallback onPendingTap;
  final VoidCallback onSettledTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1C163B),
              Color(0xFF282052),
              Color(0xFF332668),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -28,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Positioned(
              left: -35,
              bottom: -45,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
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
                              'TOTAL AMOUNT',
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.72),
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                totalAmount,
                                style: portalText(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'TOTAL RECORDS',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.72),
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$totalRecords',
                            style: portalText(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatusStatPill(
                          label: 'Pending',
                          count: pendingCount,
                          dotColor: const Color(0xFFF59E0B),
                          countColor: const Color(0xFFFBBF24),
                          selected: activeStatus == 'Pending',
                          onTap: onPendingTap,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatusStatPill(
                          label: 'Settled',
                          count: settledCount,
                          dotColor: const Color(0xFF10B981),
                          countColor: const Color(0xFF34D399),
                          selected: activeStatus == 'Settled',
                          onTap: onSettledTap,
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

class _StatusStatPill extends StatelessWidget {
  const _StatusStatPill({
    required this.label,
    required this.count,
    required this.dotColor,
    required this.countColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color dotColor;
  final Color countColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? dotColor.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.88),
              ),
            ),
            const Spacer(),
            Text(
              '$count',
              style: portalText(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: countColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OtherExpenseCard extends StatelessWidget {
  const _OtherExpenseCard({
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
    const dotColor = PortalColors.brand;

    return Container(
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: PortalColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x081C1B29),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onView,
          borderRadius: BorderRadius.circular(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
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
                        item.initial,
                        style: portalText(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.employeeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${item.employeeId}',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: PortalColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusBadge(status: item.status),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: PortalColors.border,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: portalText(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: PortalColors.heading,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F8),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6.5,
                                      height: 6.5,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      item.category,
                                      style: portalText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: PortalColors.brandTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.formattedAmount,
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.brand,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: PortalColors.background,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 11.5,
                            color: PortalColors.secondaryText,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _CardMetaTag(
                          icon: Icons.calendar_today_outlined,
                          label: item.formattedDate,
                        ),
                        _CardMetaTag(
                          icon: Icons.payments_outlined,
                          label: item.paymentMode,
                        ),
                        _CardMetaTag(
                          icon: Icons.schedule_rounded,
                          label: item.formattedTime,
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: _CardActionButton(
                            icon: Icons.visibility_outlined,
                            label: 'View',
                            bgColor: PortalColors.brandTint,
                            fgColor: PortalColors.brand,
                            onTap: onView,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CardActionButton(
                            icon: Icons.edit_square,
                            label: 'Edit',
                            bgColor: const Color(0xFFECFDF5),
                            fgColor: const Color(0xFF059669),
                            onTap: onEdit,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            onTap: onDelete,
                            borderRadius: BorderRadius.circular(9),
                            child: const SizedBox(
                              width: 38,
                              height: 34,
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: Color(0xFFDC2626),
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
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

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
            decoration: BoxDecoration(
              color: text,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardMetaTag extends StatelessWidget {
  const _CardMetaTag({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: PortalColors.muted),
        const SizedBox(width: 4),
        Text(
          label,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: PortalColors.muted,
          ),
        ),
      ],
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: fgColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  const _MonthYearPickerSheet({
    required this.initial,
    required this.months,
  });

  final DateTime? initial;
  final List<String> months;

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  late int _year;
  int? _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = widget.initial?.year ?? now.year;
    _month = widget.initial?.month;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: PortalColors.brandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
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
                        'Select Month & Year',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      Text(
                        'Filter expenses by month',
                        style: portalText(
                          fontSize: 11.5,
                          color: PortalColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: PortalColors.muted,
                  splashRadius: 18,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_year',
                  style: portalText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.months.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.3,
              ),
              itemBuilder: (_, idx) {
                final mNum = idx + 1;
                final isSelected = _month == mNum &&
                    (widget.initial == null || widget.initial!.year == _year);
                return Material(
                  color: isSelected ? PortalColors.brand : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(
                      DateTime(_year, mNum, 1),
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? PortalColors.brand
                              : PortalColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.months[idx],
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                              isSelected ? Colors.white : PortalColors.heading,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(DateTime(0)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: PortalColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'All Months (Clear)',
                style: portalText(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoriesManagerSheet extends StatefulWidget {
  const _CategoriesManagerSheet({
    required this.categories,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onAddCategory,
    required this.onRenameCategory,
    required this.onDeleteCategory,
  });

  final List<ExpenseCategoryItem> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelectCategory;
  final Future<ExpenseCategoryItem> Function(String name) onAddCategory;
  final Future<ExpenseCategoryItem?> Function(
    ExpenseCategoryItem category,
    String newName,
  ) onRenameCategory;
  final Future<void> Function(ExpenseCategoryItem category) onDeleteCategory;

  @override
  State<_CategoriesManagerSheet> createState() =>
      _CategoriesManagerSheetState();
}

class _CategoriesManagerSheetState extends State<_CategoriesManagerSheet> {
  final TextEditingController _ctrl = TextEditingController();
  late List<ExpenseCategoryItem> _items;
  bool _submitting = false;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _items = List<ExpenseCategoryItem>.from(widget.categories);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    final msg = error is AdminOtherExpenseFailure
        ? error.message
        : 'Operation failed. Please try again.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _add() async {
    if (_submitting) return;
    final val = _ctrl.text.trim();
    if (val.isEmpty) return;
    if (_items.any((e) => e.name.toLowerCase() == val.toLowerCase())) {
      _ctrl.clear();
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await widget.onAddCategory(val);
      if (!mounted) return;
      setState(() {
        _items.add(created);
        _ctrl.clear();
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showError(e);
    }
  }

  Future<void> _rename(int index) async {
    final cat = _items[index];
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => _RenameCategoryDialog(initialName: cat.name),
    );

    if (newName == null ||
        newName.isEmpty ||
        newName == cat.name ||
        !mounted) {
      return;
    }
    if (_items.any(
      (e) => e.name.toLowerCase() == newName.toLowerCase() && e.id != cat.id,
    )) {
      return;
    }

    setState(() => _busyId = cat.id);
    try {
      final updated = await widget.onRenameCategory(cat, newName);
      if (!mounted) return;
      setState(() {
        _items[index] = updated ?? cat.copyWith(name: newName);
        _busyId = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyId = null);
      _showError(e);
    }
  }

  Future<void> _delete(int index) async {
    final cat = _items[index];
    setState(() => _busyId = cat.id);
    try {
      await widget.onDeleteCategory(cat);
      if (!mounted) return;
      setState(() {
        _items.removeAt(index);
        _busyId = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyId = null);
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottomInset),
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
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: PortalColors.brandTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.local_offer_outlined,
                      size: 18,
                      color: PortalColors.brand,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expense Categories',
                          style: portalText(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                        Text(
                          'Tap a category to filter or manage items',
                          style: portalText(
                            fontSize: 11.5,
                            color: PortalColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: PortalColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textCapitalization: TextCapitalization.words,
                      onSubmitted: (_) => _add(),
                      style: portalText(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Add new category...',
                        hintStyle: portalText(
                          fontSize: 12.5,
                          color: PortalColors.muted,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _submitting ? null : _add,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PortalColors.brand,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Add',
                            style: portalText(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'No categories found',
                            style: portalText(
                              fontSize: 13,
                              color: PortalColors.muted,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final cat = _items[idx];
                          final isSelected = widget.selectedCategory == cat.name;
                          final isBusy = _busyId == cat.id;
                          return Material(
                            color: isSelected
                                ? PortalColors.brandTint
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: () => widget.onSelectCategory(cat.name),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? PortalColors.brand
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: PortalColors.brand,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        cat.name,
                                        style: portalText(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? PortalColors.brand
                                              : const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    if (isBusy)
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: PortalColors.brand,
                                        ),
                                      )
                                    else ...[
                                      GestureDetector(
                                        onTap: () => _rename(idx),
                                        behavior: HitTestBehavior.opaque,
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.edit_square,
                                            size: 18,
                                            color: Color(0xFF2563EB),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      GestureDetector(
                                        onTap: () => _delete(idx),
                                        behavior: HitTestBehavior.opaque,
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.delete_rounded,
                                            size: 18,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ),
                                    ],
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
}

class _RenameCategoryDialog extends StatefulWidget {
  const _RenameCategoryDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameCategoryDialog> createState() => _RenameCategoryDialogState();
}

class _RenameCategoryDialogState extends State<_RenameCategoryDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Edit Category',
        style: portalText(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: PortalColors.heading,
        ),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: portalText(fontSize: 13.5),
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
        decoration: InputDecoration(
          hintText: 'Category name',
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: PortalColors.muted,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          style: ElevatedButton.styleFrom(
            backgroundColor: PortalColors.brand,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Save',
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

Future<String?> _showOptionPickerSheet({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  required List<String> items,
  required String selected,
  Color? Function(String item)? dotColorBuilder,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final maxH = MediaQuery.sizeOf(ctx).height * 0.68;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: PortalColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
                child: Row(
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
                      child: Icon(icon, size: 19, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: PortalColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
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
                        onTap: () => Navigator.of(ctx).pop(),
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
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final item = items[idx];
                    final isSelected = item == selected;
                    final dotColor = dotColorBuilder?.call(item);

                    return Material(
                      color: isSelected
                          ? PortalColors.brandTint
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => Navigator.of(ctx).pop(item),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? PortalColors.brand
                                  : const Color(0xFFE2E8F0),
                              width: isSelected ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (dotColor != null) ...[
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: dotColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Text(
                                  item,
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? PortalColors.brand
                                        : PortalColors.heading,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: PortalColors.brand,
                                  size: 20,
                                )
                              else
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Color(0xFF94A3B8),
                                  size: 18,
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
      );
    },
  );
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
  late OtherExpenseStatus _status;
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
    _status = widget.item.status;
    _expenseDate = widget.item.dateTime;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Color _categoryDotColor(String name) => PortalColors.brand;

  Color _statusDotColor(String label) {
    return switch (OtherExpenseStatus.fromString(label)) {
      OtherExpenseStatus.settled => const Color(0xFF059669),
      OtherExpenseStatus.verified => const Color(0xFF2563EB),
      OtherExpenseStatus.submitted => const Color(0xFF7C3AED),
      OtherExpenseStatus.pending => const Color(0xFFD97706),
    };
  }

  Future<void> _pickCategory() async {
    final names = widget.categories.map((c) => c.name).toList();
    final choices = names.contains(_category) ? names : [_category, ...names];
    final picked = await _showOptionPickerSheet(
      context: context,
      title: 'Select Category',
      subtitle: 'Choose expense category',
      icon: Icons.category_outlined,
      items: choices,
      selected: _category,
      dotColorBuilder: _categoryDotColor,
    );
    if (picked != null && mounted) {
      setState(() => _category = picked);
    }
  }

  Future<void> _pickPaymentMode() async {
    final choices = widget.paymentModes.contains(_paymentMode)
        ? widget.paymentModes
        : [_paymentMode, ...widget.paymentModes];
    final picked = await _showOptionPickerSheet(
      context: context,
      title: 'Payment Mode',
      subtitle: 'Select payment method',
      icon: Icons.payments_outlined,
      items: choices,
      selected: _paymentMode,
    );
    if (picked != null && mounted) {
      setState(() => _paymentMode = picked);
    }
  }

  Future<void> _pickStatus() async {
    final picked = await _showOptionPickerSheet(
      context: context,
      title: 'Select Status',
      subtitle: 'Update settlement status',
      icon: Icons.outlined_flag_rounded,
      items: OtherExpenseStatus.values.map((s) => s.label).toList(),
      selected: _status.label,
      dotColorBuilder: _statusDotColor,
    );
    if (picked != null && mounted) {
      setState(() => _status = OtherExpenseStatus.fromString(picked));
    }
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
        status: _status,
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
                        '${widget.item.employeeName} (${widget.item.employeeId})',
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
                        label: _category,
                        dotColor: _categoryDotColor(_category),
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
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Payment Mode'),
                      _EditSelectorBox(
                        label: _paymentMode,
                        onTap: _pickPaymentMode,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel('Status'),
                      _EditSelectorBox(
                        label: _status.label,
                        dotColor: _statusDotColor(_status.label),
                        onTap: _pickStatus,
                      ),
                    ],
                  ),
                ),
              ],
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
