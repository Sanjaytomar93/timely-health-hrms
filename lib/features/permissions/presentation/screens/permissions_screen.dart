import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/month_picker.dart';
import 'package:timelay_health/core/widgets/portal_stat_card.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/holidays/presentation/widgets/top_calendar_button.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/permissions/data/datasources/permission_remote_datasource.dart';
import 'package:timelay_health/features/permissions/data/models/permission_record_model.dart';
import 'package:timelay_health/features/permissions/presentation/widgets/request_permission_dialog.dart';
import 'package:timelay_health/core/widgets/portal_back_button.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';

const _screenInset = 16.0;

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key, this.dataSource});

  final PermissionRemoteDataSource? dataSource;

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  final _search = TextEditingController();
  DateTime? _selectedDate;
  late DateTime? _historyMonth = DateTime.now();
  late final PermissionRemoteDataSource _dataSource =
      widget.dataSource ?? PermissionRemoteDataSource();
  List<_PermissionRecord> _records = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_PermissionRecord> _visibleRecords(List<_PermissionRecord> records) {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty && _selectedDate == null) return records;
    return records.where((record) {
      final matchesSearch =
          query.isEmpty ||
          record.reason.toLowerCase().contains(query) ||
          record.status.label.toLowerCase().contains(query);
      final matchesDate =
          _selectedDate == null || DateUtils.isSameDay(record.date, _selectedDate);
      return matchesSearch && matchesDate;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final month = _historyMonth;
    final monthRecords = month == null
        ? _records
        : _records
              .where((item) => DateUtils.isSameMonth(item.date, month))
              .toList();
    final records = _visibleRecords(monthRecords);
    return Scaffold(
      backgroundColor: PortalColors.background,
      bottomNavigationBar: EmployeeBottomNav(
        currentIndex: EmployeeHomeShell.dashboardTab,
        onTap: (index) => EmployeeHomeShell.goToTab(context, index),
      ),
      body: PortalSafeArea(
        bottom: false,
        child: Column(
          children: [
            const _PermissionsAppBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  _screenInset,
                  18,
                  _screenInset,
                  32,
                ),
                children: [
                  _HeroCard(onRequest: _showRequestDialog),
                  const SizedBox(height: 18),
                  _StatsRow(records: monthRecords),
                  const SizedBox(height: 18),
                  _FilterCard(
                    searchController: _search,
                    selectedDate: _selectedDate,
                    selectedMonth: month,
                    onChanged: () => setState(() {}),
                    onPickDate: _pickDate,
                    onPickMonth: _pickMonth,
                    onClearDate: () => setState(() => _selectedDate = null),
                    onClearMonth: _clearPeriod,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 19,
                        color: PortalColors.brand,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Permission history',
                          style: portalText(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: PortalColors.heading,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const ShimmerCardList(
                      itemCount: 4,
                      padding: EdgeInsets.symmetric(vertical: 8),
                    )
                  else if (_error != null)
                    _LoadError(message: _error!, onRetry: _loadPermissions)
                  else if (records.isEmpty)
                    _EmptyState(
                      hasHistory: _records.isNotEmpty,
                      onRequest: _showRequestDialog,
                      onClearFilters: _clearFilters,
                    )
                  else
                    ...records.map(
                      (record) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _PermissionCard(record: record),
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

  void _clearFilters() {
    FocusScope.of(context).unfocus();
    _search.clear();
    _clearPeriod();
  }

  void _clearPeriod() {
    setState(() {
      _selectedDate = null;
      _historyMonth = null;
    });
  }

  Future<void> _pickMonth() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final initial = _historyMonth ?? now;
    final picked = await showMonthPicker(
      context,
      initial: initial.isAfter(now) ? now : initial,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _historyMonth = picked;
      _selectedDate = null;
    });
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _selectedDate = picked;
      _historyMonth = DateTime(picked.year, picked.month);
    });
  }

  Future<void> _showRequestSheet() async {
    final submitted = await showRequestPermissionDialog(context);
    if (submitted == true && mounted) await _loadPermissions();
  }

  Future<void> _showRequestDialog() => _showRequestSheet();

  Future<void> _loadPermissions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final employee = AuthSession.currentEmployee ?? await AuthSession.load();
      final employeeId = employee?.employeeId ?? '';
      if (employeeId.trim().isEmpty) {
        throw const PermissionRequestException(
          'Employee ID missing. Please login again.',
        );
      }
      final records = await _dataSource.getMyPermissions(
        employeeId: employeeId,
      );
      if (!mounted) return;
      setState(() {
        _records = records.map(_PermissionRecord.fromApi).toList();
      });
    } on PermissionRequestException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Failed to load permissions. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _PermissionsAppBar extends StatelessWidget {
  const _PermissionsAppBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: PortalColors.surface,
        border: Border(bottom: BorderSide(color: PortalColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: _screenInset, vertical: 10),
      child: Row(
        children: [
          const PortalBackButton(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Permissions',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: PortalColors.heading,
                    letterSpacing: 0.1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage your short-time requests',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    color: PortalColors.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const TopNotificationButton(),
          const SizedBox(width: 14),
          const TopCalendarButton(),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onRequest});
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [PortalColors.purpleDeep, PortalColors.purpleLight],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: PortalColors.purple.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.17),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.schedule_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Need a little time?',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Send a short-time permission request.',
                  style: portalText(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            onPressed: onRequest,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: PortalColors.purple,
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.records});

  final List<_PermissionRecord> records;

  @override
  Widget build(BuildContext context) {
    final counts = <_PermissionStatus, int>{};
    for (final record in records) {
      counts[record.status] = (counts[record.status] ?? 0) + 1;
    }
    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.trending_up_rounded, size: 16),
            const SizedBox(width: 5),
            Text(
              'OVERVIEW STATS',
              style: portalText(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 5,
          children: [
            Expanded(
              child: PortalStatCard(
                label: 'Total',
                value: '${records.length}',
                icon: Icons.groups_outlined,
                color: PortalColors.brand,
              ),
            ),
            for (final status in _PermissionStatus.values)
              Expanded(
                child: PortalStatCard(
                  label: status.label,
                  value: '${counts[status] ?? 0}',
                  icon: status.icon,
                  color: status.color,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.searchController,
    required this.selectedDate,
    required this.selectedMonth,
    required this.onChanged,
    required this.onPickDate,
    required this.onPickMonth,
    required this.onClearDate,
    required this.onClearMonth,
  });

  final TextEditingController searchController;
  final DateTime? selectedDate;
  final DateTime? selectedMonth;
  final VoidCallback onChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickMonth;
  final VoidCallback onClearDate;
  final VoidCallback onClearMonth;

  @override
  Widget build(BuildContext context) {
    final date = selectedDate;
    final month = selectedMonth;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: PortalColors.border),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            onChanged: (_) => onChanged(),
            style: portalText(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Search reason or status',
              hintStyle: portalText(fontSize: 13, color: PortalColors.muted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: PortalColors.brand,
              ),
              filled: true,
              fillColor: PortalColors.background,
              isDense: true,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: PortalColors.brand),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PeriodFilter(
                  label: 'Date',
                  icon: Icons.event_rounded,
                  value: date == null ? null : _dateLabel(date),
                  onPick: onPickDate,
                  onClear: onClearDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PeriodFilter(
                  label: 'All months',
                  icon: Icons.calendar_month_rounded,
                  value: month == null ? null : _monthLabel(month),
                  onPick: onPickMonth,
                  onClear: onClearMonth,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodFilter extends StatelessWidget {
  const _PeriodFilter({
    required this.label,
    required this.icon,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final IconData icon;
  final String? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final active = value != null;
    final foreground = active ? Colors.white : PortalColors.brand;
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 34,
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: active
                ? BorderSide.none
                : const BorderSide(color: Color(0xFFDAD6ED)),
          ),
          color: active ? null : const Color(0xFFF6F5FC),
          gradient: active
              ? const LinearGradient(colors: PortalColors.brandGradient)
              : null,
          shadows: active
              ? const [
                  BoxShadow(
                    color: Color(0x2926204A),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPick,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 16,
                        color: active
                            ? const Color(0xFFE3DFFF)
                            : PortalColors.brandLight,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        value ?? label,
                        maxLines: 1,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 0,
                width: 34,
                height: 34,
                child: active
                    ? IconButton(
                        tooltip: 'Clear $value',
                        onPressed: onClear,
                        padding: EdgeInsets.zero,
                        icon: const CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: PortalColors.brandLight,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.record});
  final _PermissionRecord record;

  @override
  Widget build(BuildContext context) {
    final decisionLabel = record.status.decisionLabel;
    final color = record.status.color;
    final tint = color.withValues(alpha: .09);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.schedule_rounded, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_dateLabel(record.date)}  •  ${record.duration}',
                      style: portalText(fontSize: 11, color: PortalColors.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  record.status.label,
                  style: portalText(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (decisionLabel != null) ...[
            const Divider(height: 21, color: PortalColors.border),
            _DecisionFooter(
              label: decisionLabel,
              color: color,
              timeRange: record.status == _PermissionStatus.approved
                  ? record.timeRange
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _DecisionFooter extends StatelessWidget {
  const _DecisionFooter({
    required this.label,
    required this.color,
    required this.timeRange,
  });

  final String label;
  final Color color;
  final String? timeRange;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: timeRange == null ? WrapAlignment.end : WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 6,
    children: [
      if (timeRange != null)
        Text(
          timeRange!,
          style: portalText(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: PortalColors.secondaryText,
          ),
        ),
      Text(
        label,
        style: portalText(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ],
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasHistory,
    required this.onRequest,
    required this.onClearFilters,
  });

  final bool hasHistory;
  final VoidCallback onRequest;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFAF9FE), PortalColors.surface],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: PortalColors.border),
    ),
    child: Column(
      children: [
        CircleAvatar(
          radius: 23,
          backgroundColor: PortalColors.brandTint,
          child: Icon(
            hasHistory ? Icons.search_off_rounded : Icons.history_rounded,
            color: PortalColors.brand,
            size: 24,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          hasHistory ? 'No matching permissions' : 'No permission requests yet',
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          hasHistory
              ? 'Try a different search or clear your filters.'
              : 'Your requests and their status will appear here.',
          textAlign: TextAlign.center,
          style: portalText(
            fontSize: 12,
            height: 1.4,
            color: PortalColors.secondaryText,
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: hasHistory ? onClearFilters : onRequest,
          icon: Icon(
            hasHistory ? Icons.filter_alt_off_outlined : Icons.add_rounded,
            size: 17,
          ),
          label: Text(hasHistory ? 'Clear filters' : 'Request permission'),
          style: FilledButton.styleFrom(
            backgroundColor: PortalColors.brand,
            foregroundColor: Colors.white,
            textStyle: portalText(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PortalColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PortalColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: PortalColors.muted),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: portalText(fontSize: 12, color: PortalColors.muted),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _RequestPermissionSheet extends StatefulWidget {
  const _RequestPermissionSheet();
  @override
  State<_RequestPermissionSheet> createState() =>
      _RequestPermissionSheetState();
}

class _RequestPermissionSheetState extends State<_RequestPermissionSheet> {
  final _reason = TextEditingController();
  DateTime _date = DateTime.now();
  int _minutes = 30;
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: PortalColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: PortalColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Request permission',
              style: portalText(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: PortalColors.heading,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Tell your manager why you need a short break.',
              style: portalText(fontSize: 11.5, color: PortalColors.muted),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _reason,
              autofocus: true,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Reason',
                hintText: 'e.g. Medical appointment',
                filled: true,
                fillColor: PortalColors.background,
                border: _sheetBorder(),
                enabledBorder: _sheetBorder(),
                focusedBorder: _sheetBorder(PortalColors.purple),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_dateLabel(_date)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PortalColors.secondaryText,
                      side: const BorderSide(color: PortalColors.border),
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _minutes,
                    decoration: InputDecoration(
                      labelText: 'Duration',
                      filled: true,
                      fillColor: PortalColors.background,
                      border: _sheetBorder(),
                    ),
                    items: const [15, 30, 45, 60, 90, 120]
                        .map(
                          (minutes) => DropdownMenuItem(
                            value: minutes,
                            child: Text('$minutes min'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _minutes = value!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Send request'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PortalColors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (reason.isEmpty) return;
    Navigator.pop(
      context,
      _PermissionRecord(
        date: _date,
        duration: '$_minutes min',
        reason: reason,
        status: _PermissionStatus.pending,
      ),
    );
  }

  OutlineInputBorder _sheetBorder([Color? color]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color ?? PortalColors.border),
  );
}

class _PermissionRecord {
  const _PermissionRecord({
    required this.date,
    required this.duration,
    required this.reason,
    required this.status,
    this.timeRange,
  });

  factory _PermissionRecord.fromApi(PermissionRecordModel model) {
    final start = model.startTime?.toLocal();
    final end = model.endTime?.toLocal();
    return _PermissionRecord(
      date: model.createdAt?.toLocal() ?? DateTime.now(),
      duration: '${model.duration} min',
      reason: model.reason.trim().isEmpty ? '—' : model.reason,
      status: _PermissionStatus.fromApi(model.status),
      timeRange: start != null && end != null
          ? '${_timeLabel(start)} - ${_timeLabel(end)}'
          : null,
    );
  }

  final DateTime date;
  final String duration;
  final String reason;
  final _PermissionStatus status;
  final String? timeRange;
}

enum _PermissionStatus {
  approved(
    'Approved',
    Icons.how_to_reg_outlined,
    Color(0xFF00684C),
    'Approved by Admin',
  ),
  pending('Pending', Icons.schedule_rounded, Color(0xFF7134D7), null),
  rejected(
    'Rejected',
    Icons.cancel_outlined,
    Color(0xFFBD4B08),
    'Rejected by Admin',
  );

  const _PermissionStatus(
    this.label,
    this.icon,
    this.color,
    this.decisionLabel,
  );

  final String label;
  final IconData icon;
  final Color color;
  final String? decisionLabel;

  static _PermissionStatus fromApi(String value) => switch (
    value.trim().toUpperCase()
  ) {
    'APPROVED' => approved,
    'REJECTED' => rejected,
    _ => pending,
  };
}

String _timeLabel(DateTime date) {
  final time = TimeOfDay.fromDateTime(date);
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  return '$hour:${time.minute.toString().padLeft(2, '0')} ${time.period.name}';
}

const _months = [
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

String _monthLabel(DateTime date) {
  final name = _months[date.month - 1];
  return date.year == DateTime.now().year ? name : '$name ${date.year}';
}

String _dateLabel(DateTime date) =>
    '${date.day} ${_months[date.month - 1].substring(0, 3)} ${date.year}';
