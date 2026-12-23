import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_system_ui.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/ot_claims/data/datasources/admin_ot_claims_remote_datasource.dart';
import 'package:timelay_health/features/admin/ot_claims/data/models/admin_ot_claim_model.dart';
import 'package:timelay_health/features/admin/ot_claims/domain/failures/admin_ot_claim_failure.dart';
import 'package:timelay_health/features/dashboard/presentation/screens/employee_home_shell.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/employee_bottom_nav.dart';
import 'package:timelay_health/features/dashboard/presentation/widgets/home_side_drawer.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';

class AdminOtClaimsScreen extends StatefulWidget {
  const AdminOtClaimsScreen({super.key});

  @override
  State<AdminOtClaimsScreen> createState() => _AdminOtClaimsScreenState();
}

class _AdminOtClaimsScreenState extends State<AdminOtClaimsScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  String _status = 'All';
  String _department = 'All Departments';
  String _designation = 'All Designations';
  DateTime? _selectedMonth;
  static const _defaultDepartments = <String>[
    'Developer',
    'Medical',
    'Digital Marketing',
    'Marketing',
    'Nursing',
    'Management',
    'Operations',
  ];
  static const _defaultDesignations = <String>[
    'MERN Stack Developer',
    'Flutter Developer',
    'Web Developer',
    'Ai Intern',
    'Phlebotomist',
    'Graphic Designer',
    'Marketing Executive',
    'Staff',
  ];
  final _remote = AdminOtClaimsRemoteDataSource();
  List<_OtClaim> _claims = [];
  AdminOtClaimsSummary _summary = const AdminOtClaimsSummary.empty();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadClaims();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClaims() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final month = _selectedMonth ?? DateTime.now();
      final response = await _remote.getClaims(
        page: 1,
        limit: 10,
        fromDate: _apiDate(DateTime(month.year, month.month, 1)),
        toDate: _apiDate(DateTime(month.year, month.month + 1, 0)),
      );
      if (!mounted) return;
      setState(() {
        _claims = response.claims.map(_OtClaim.fromApi).toList();
        _summary = response.summary;
        _loading = false;
      });
    } on AdminOtClaimFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load OT claims.';
        _loading = false;
      });
    }
  }

  List<_OtClaim> get _filteredClaims {
    final selectedMonth = _selectedMonth ?? DateTime.now();
    final query = _searchController.text.trim().toLowerCase();
    return _claims.where((claim) {
      final statusMatch = _status == 'All' || claim.status == _status;
      final departmentMatch =
          _department == 'All Departments' || claim.department == _department;
      final designationMatch =
          _designation == 'All Designations' || claim.role == _designation;
      final now = DateTime.now();
      final currentMonthEnd = DateTime(now.year, now.month + 1);
      final dateMatch =
          !claim.claimDate.isAfter(currentMonthEnd) &&
          claim.claimDate.year == selectedMonth.year &&
          claim.claimDate.month == selectedMonth.month;
      final searchMatch =
          query.isEmpty ||
          claim.name.toLowerCase().contains(query) ||
          claim.id.toLowerCase().contains(query) ||
          claim.reason.toLowerCase().contains(query);
      return statusMatch &&
          departmentMatch &&
          designationMatch &&
          dateMatch &&
          searchMatch;
    }).toList();
  }

  String _apiDate(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _showStatusUpdateSheet(_OtClaim claim) async {
    final update = await showModalBottomSheet<_OtClaimStatusUpdate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _OtClaimStatusSheet(claim: claim),
    );
    if (update == null || !mounted) return;

    try {
      await _remote.updateClaimStatus(
        claimId: claim.recordId,
        status: update.status,
        notes: update.notes,
      );
      if (!mounted) return;
      setState(() => claim.status = update.status);
      _showMessage('${claim.name}\'s claim updated to ${update.status}.');
      await _loadClaims();
    } on AdminOtClaimFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Failed to update claim status.');
    }
  }

  Future<void> _deleteClaim(_OtClaim claim) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete OT claim?'),
        content: Text('This will permanently delete ${claim.name}\'s claim.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: PortalColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _remote.deleteClaim(claimId: claim.recordId);
      if (!mounted) return;
      setState(() => _claims.remove(claim));
      _showMessage('Claim deleted.');
      await _loadClaims();
    } on AdminOtClaimFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Failed to delete claim.');
    }
  }

  Future<void> _pickGridFilter({
    required String title,
    required String subtitle,
    required IconData icon,
    required String allLabel,
    required List<String> items,
    required String selected,
    required ValueChanged<String> onSelected,
  }) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _OtFilterGridPickerSheet(
        title: title,
        subtitle: subtitle,
        icon: icon,
        allLabel: allLabel,
        items: items,
        selected: selected,
      ),
    );
    if (picked != null && mounted) onSelected(picked);
  }

  Future<void> _pickMonth() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) =>
          _OtMonthPickerSheet(selectedMonth: _selectedMonth ?? DateTime.now()),
    );
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
      await _loadClaims();
    }
  }

  void _showDetails(_OtClaim claim) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ClaimDetailsSheet(
        claim: claim,
        onStatusAction: () {
          Navigator.pop(context);
          _showStatusUpdateSheet(claim);
        },
        onDelete: () {
          Navigator.pop(context);
          _deleteClaim(claim);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final claims = _filteredClaims;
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
              _OtTopBar(
                onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: PortalColors.brand,
                  onRefresh: _loadClaims,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      if (_loading)
                        const _OtClaimsShimmer()
                      else if (_error != null)
                        _OtLoadError(message: _error!, onRetry: _loadClaims)
                      else ...[
                        _OtStats(summary: _summary),
                        const SizedBox(height: 12),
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
                                Icons.receipt_long_rounded,
                                color: PortalColors.brand,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'OT Claims List',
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
                        _OtSearch(
                          controller: _searchController,
                          onChanged: () => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _FilterAction(
                                label: _status == 'All' ? 'Status' : _status,
                                onClear: _status == 'All'
                                    ? null
                                    : () => setState(() => _status = 'All'),
                                onTap: () => _pickGridFilter(
                                  title: 'Select Status',
                                  subtitle: 'Choose an OT claim status',
                                  icon: Icons.tune_rounded,
                                  allLabel: 'All',
                                  items: const [
                                    'Pending',
                                    'Approved',
                                    'Rejected',
                                  ],
                                  selected: _status,
                                  onSelected: (value) =>
                                      setState(() => _status = value),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: _FilterAction(
                                label: _department == 'All Departments'
                                    ? 'Dept'
                                    : _department,
                                onClear: _department == 'All Departments'
                                    ? null
                                    : () => setState(
                                        () => _department = 'All Departments',
                                      ),
                                onTap: () => _pickGridFilter(
                                  title: 'Select Department',
                                  subtitle:
                                      'Choose a department to filter OT claims',
                                  icon: Icons.apartment_rounded,
                                  allLabel: 'All Departments',
                                  items: {
                                    ..._defaultDepartments,
                                    ..._claims.map((claim) => claim.department),
                                  }.toList()..sort(),
                                  selected: _department,
                                  onSelected: (value) =>
                                      setState(() => _department = value),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: _FilterAction(
                                label: _designation == 'All Designations'
                                    ? 'Design'
                                    : _designation,
                                onClear: _designation == 'All Designations'
                                    ? null
                                    : () => setState(
                                        () => _designation = 'All Designations',
                                      ),
                                onTap: () => _pickGridFilter(
                                  title: 'Select Designation',
                                  subtitle:
                                      'Choose a designation to filter OT claims',
                                  icon: Icons.badge_outlined,
                                  allLabel: 'All Designations',
                                  items: {
                                    ..._defaultDesignations,
                                    ..._claims.map((claim) => claim.role),
                                  }.toList()..sort(),
                                  selected: _designation,
                                  onSelected: (value) =>
                                      setState(() => _designation = value),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: _FilterAction(
                                label: _monthFilterLabel(
                                  _selectedMonth ?? DateTime.now(),
                                ),
                                icon: Icons.calendar_month_outlined,
                                onTap: _pickMonth,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (claims.isEmpty)
                          const _OtEmpty()
                        else
                          for (final claim in claims) ...[
                            _OtClaimCard(
                              claim: claim,
                              onView: () => _showDetails(claim),
                              onStatusAction: () =>
                                  _showStatusUpdateSheet(claim),
                              onDelete: () => _deleteClaim(claim),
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
        bottomNavigationBar: EmployeeBottomNav(
          currentIndex: 0,
          onTap: (index) => EmployeeHomeShell.goToTab(context, index),
        ),
      ),
    );
  }
}

class _OtTopBar extends StatelessWidget {
  const _OtTopBar({required this.onMenuTap});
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
                'OT Claims',
                style: portalText(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                'Overtime overview',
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

class _OtStats extends StatelessWidget {
  const _OtStats({required this.summary});
  final AdminOtClaimsSummary summary;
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
                  'TOTAL CLAIMS',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .7,
                    color: const Color(0xFFE8E5F8),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${summary.totalClaims}',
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
                        'total OT claims',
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
                Icons.receipt_long_rounded,
                color: Colors.white,
                size: 27,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: _OtSmallStat(
              'OT HOURS',
              summary.totalOtHours.toStringAsFixed(1),
              'total hrs',
              Icons.schedule_rounded,
              PortalColors.brand,
              PortalColors.brandTint,
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _OtSmallStat(
              'PENDING',
              '${summary.pendingCount}',
              'awaiting',
              Icons.hourglass_top_rounded,
              Color(0xFFB45309),
              Color(0xFFFEF3C7),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: _OtSmallStat(
              'APPROVED',
              '${summary.approvedCount}',
              'processed',
              Icons.check_circle_rounded,
              Color(0xFF15803D),
              Color(0xFFDCFCE7),
            ),
          ),
        ],
      ),
    ],
  );
}

class _OtSmallStat extends StatelessWidget {
  const _OtSmallStat(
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
                  fontSize: 8.7,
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
            fontSize: 21,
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

class _OtLoadError extends StatelessWidget {
  const _OtLoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 50),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: PortalColors.redTint,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.cloud_off_rounded, color: PortalColors.red),
        ),
        const SizedBox(height: 13),
        Text(
          'Could not load OT claims',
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
          style: FilledButton.styleFrom(
            backgroundColor: PortalColors.brand,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('Try again'),
        ),
      ],
    ),
  );
}

class _OtClaimsShimmer extends StatelessWidget {
  const _OtClaimsShimmer();

  @override
  Widget build(BuildContext context) => const Shimmer(
    baseColor: Color(0xFFE4E1EF),
    highlightColor: Color(0xFFF8F7FC),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShimmerBox(width: double.infinity, height: 100, radius: 14),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 76, radius: 14)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 76, radius: 14)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 76, radius: 14)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            ShimmerBox(width: 32, height: 32, radius: 10),
            SizedBox(width: 9),
            ShimmerBox(width: 118, height: 16, radius: 6),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(width: double.infinity, height: 48, radius: 12),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 36, radius: 10)),
            SizedBox(width: 5),
            Expanded(child: ShimmerBox(height: 36, radius: 10)),
            SizedBox(width: 5),
            Expanded(child: ShimmerBox(height: 36, radius: 10)),
            SizedBox(width: 5),
            Expanded(child: ShimmerBox(height: 36, radius: 10)),
          ],
        ),
        SizedBox(height: 14),
        _OtClaimShimmerCard(),
        SizedBox(height: 10),
        _OtClaimShimmerCard(),
        SizedBox(height: 10),
        _OtClaimShimmerCard(),
      ],
    ),
  );
}

class _OtClaimShimmerCard extends StatelessWidget {
  const _OtClaimShimmerCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: PortalColors.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const ShimmerBox(height: 39, circle: true),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 124, height: 14, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 92, height: 10, radius: 4),
                ],
              ),
            ),
            const ShimmerBox(width: 58, height: 22, radius: 12),
          ],
        ),
        const SizedBox(height: 15),
        const ShimmerBox(width: double.infinity, height: 1, radius: 1),
        const SizedBox(height: 9),
        Row(
          children: const [
            Expanded(child: ShimmerBox(height: 38, radius: 8)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 38, radius: 8)),
            SizedBox(width: 8),
            Expanded(child: ShimmerBox(height: 38, radius: 8)),
          ],
        ),
        const SizedBox(height: 10),
        const Align(
          alignment: Alignment.centerLeft,
          child: ShimmerBox(width: 168, height: 10, radius: 4),
        ),
        const SizedBox(height: 11),
        const ShimmerBox(width: double.infinity, height: 1, radius: 1),
        const SizedBox(height: 9),
        const Row(
          children: [
            Expanded(child: ShimmerBox(width: 94, height: 10, radius: 4)),
            ShimmerBox(width: 33, height: 33, radius: 9),
            SizedBox(width: 7),
            ShimmerBox(width: 33, height: 33, radius: 9),
            SizedBox(width: 7),
            ShimmerBox(width: 33, height: 33, radius: 9),
          ],
        ),
      ],
    ),
  );
}

class _OtSearch extends StatelessWidget {
  const _OtSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: (_) => onChanged(),
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search_rounded, color: PortalColors.muted),
      hintText: 'Search employee, ID or reason...',
      hintStyle: portalText(fontSize: 13, color: PortalColors.muted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.zero,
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

class _FilterAction extends StatelessWidget {
  const _FilterAction({
    required this.label,
    required this.onTap,
    this.icon,
    this.onClear,
  });
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          border: Border.all(color: PortalColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: PortalColors.muted),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: PortalColors.secondaryText,
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: PortalColors.muted,
                  ),
                ),
              )
            else if (icon == null)
              const Icon(
                Icons.expand_more_rounded,
                size: 13,
                color: PortalColors.muted,
              ),
          ],
        ),
      ),
    ),
  );
}

class _OtClaimCard extends StatelessWidget {
  const _OtClaimCard({
    required this.claim,
    required this.onView,
    required this.onStatusAction,
    required this.onDelete,
  });
  final _OtClaim claim;
  final VoidCallback onView;
  final VoidCallback onStatusAction;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) {
    final status = _ClaimStatus.forValue(claim.status);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: PortalColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OtAvatar(name: claim.name),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${claim.id} · ${claim.role}',
                      style: portalText(
                        fontSize: 11.5,
                        color: PortalColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: status),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F5FB),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(child: _ClaimMetric('OT Hours', claim.hours)),
                  const VerticalDivider(width: 18, thickness: 1),
                  Expanded(child: _ClaimMetric('Multiplier', claim.multiplier)),
                  const VerticalDivider(width: 18, thickness: 1),
                  Expanded(
                    child: _ClaimMetric(
                      'OT Amount',
                      claim.amount,
                      highlight: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Reason: ${claim.reason}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(fontSize: 11.5, color: PortalColors.muted),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  claim.date,
                  style: portalText(fontSize: 10.8, color: PortalColors.muted),
                ),
              ),
              _ClaimAction(
                icon: Icons.visibility_outlined,
                color: PortalColors.brand,
                tint: PortalColors.brandTint,
                onTap: onView,
              ),
              const SizedBox(width: 7),
              _ClaimAction(
                icon: claim.status == 'Approved'
                    ? Icons.undo_rounded
                    : Icons.check_rounded,
                color: claim.status == 'Approved'
                    ? const Color(0xFFB45309)
                    : const Color(0xFF15803D),
                tint: claim.status == 'Approved'
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFFDCFCE7),
                onTap: onStatusAction,
              ),
              const SizedBox(width: 7),
              _ClaimAction(
                icon: Icons.delete_outline_rounded,
                color: const Color(0xFFBA1A1A),
                tint: const Color(0xFFFFDAD6),
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OtAvatar extends StatelessWidget {
  const _OtAvatar({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    width: 39,
    height: 39,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: PortalColors.brand,
      shape: BoxShape.circle,
    ),
    child: Text(
      name[0].toUpperCase(),
      style: portalText(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}

class _ClaimMetric extends StatelessWidget {
  const _ClaimMetric(this.label, this.value, {this.highlight = false});
  final String label, value;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        label,
        style: portalText(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: PortalColors.muted,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: portalText(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: highlight ? const Color(0xFF15803D) : PortalColors.heading,
        ),
      ),
    ],
  );
}

String _monthFilterLabel(DateTime month) {
  const names = [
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
  return names[month.month - 1];
}

class _OtMonthPickerSheet extends StatefulWidget {
  const _OtMonthPickerSheet({required this.selectedMonth});

  final DateTime selectedMonth;

  @override
  State<_OtMonthPickerSheet> createState() => _OtMonthPickerSheetState();
}

class _OtMonthPickerSheetState extends State<_OtMonthPickerSheet> {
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
                final unavailable = _year == now.year && month > now.month;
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
                        months[index].substring(0, 3),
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

class _OtDateRangePickerSheet extends StatefulWidget {
  const _OtDateRangePickerSheet();

  @override
  State<_OtDateRangePickerSheet> createState() =>
      _OtDateRangePickerSheetState();
}

class _OtDateRangePickerSheetState extends State<_OtDateRangePickerSheet> {
  late DateTime _month;
  DateTime? _start;
  DateTime? _end;
  bool _selectingEnd = false;

  @override
  void initState() {
    super.initState();
    _start = null;
    _end = null;
    _selectingEnd = _start != null && _end == null;
    _month = DateTime(
      (_start ?? DateTime.now()).year,
      (_start ?? DateTime.now()).month,
    );
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  String _label(DateTime? value) {
    if (value == null) return 'Select date';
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
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  void _selectDate(DateTime value) {
    setState(() {
      final date = _dateOnly(value);
      if (!_selectingEnd || _start == null) {
        _start = date;
        _end = null;
        _selectingEnd = true;
      } else if (date.isBefore(_start!)) {
        _start = date;
        _end = null;
      } else {
        _end = date;
        _selectingEnd = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_month.year, _month.month);
    final startOffset = firstDay.weekday % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cellCount = ((startOffset + daysInMonth + 6) ~/ 7) * 7;
    const monthNames = [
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
                  decoration: BoxDecoration(
                    color: PortalColors.brandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.date_range_rounded,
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
                        'Select Date Range',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: PortalColors.heading,
                        ),
                      ),
                      Text(
                        _selectingEnd
                            ? 'Now select the end date'
                            : 'Choose a start and end date',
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
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _OtDateField(
                    label: 'Start date',
                    value: _label(_start),
                    active: !_selectingEnd,
                    onTap: () => setState(() => _selectingEnd = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _OtDateField(
                    label: 'End date',
                    value: _label(_end),
                    active: _selectingEnd,
                    onTap: () => setState(() => _selectingEnd = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(() {
                    _month = DateTime(_month.year, _month.month - 1);
                  }),
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: PortalColors.brand,
                ),
                Text(
                  '${monthNames[_month.month - 1]} ${_month.year}',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _month = DateTime(_month.year, _month.month + 1);
                  }),
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: PortalColors.brand,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Row(
              children: [
                _OtWeekday('S'),
                _OtWeekday('M'),
                _OtWeekday('T'),
                _OtWeekday('W'),
                _OtWeekday('T'),
                _OtWeekday('F'),
                _OtWeekday('S'),
              ],
            ),
            const SizedBox(height: 4),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.12,
              ),
              itemBuilder: (_, index) {
                final day = index - startOffset + 1;
                if (day < 1 || day > daysInMonth) return const SizedBox();
                final date = DateTime(_month.year, _month.month, day);
                final selected =
                    (_start != null && _sameDay(date, _start!)) ||
                    (_end != null && _sameDay(date, _end!));
                final inRange =
                    _start != null &&
                    _end != null &&
                    date.isAfter(_start!) &&
                    date.isBefore(_end!);
                return InkWell(
                  onTap: () => _selectDate(date),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? PortalColors.brand
                          : inRange
                          ? PortalColors.brandTint
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$day',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: selected
                            ? Colors.white
                            : PortalColors.secondaryText,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _start = null;
                    _end = null;
                    _selectingEnd = false;
                  }),
                  child: Text(
                    'Clear',
                    style: portalText(
                      fontWeight: FontWeight.w700,
                      color: PortalColors.muted,
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _start != null && _end != null
                      ? () => Navigator.pop(
                          context,
                          DateTimeRange(start: _start!, end: _end!),
                        )
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: PortalColors.brand,
                    disabledBackgroundColor: PortalColors.border,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  child: const Text('Apply Range'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OtWeekday extends StatelessWidget {
  const _OtWeekday(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Center(
      child: Text(
        label,
        style: portalText(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: PortalColors.muted,
        ),
      ),
    ),
  );
}

class _OtDateField extends StatelessWidget {
  const _OtDateField({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: active ? PortalColors.brandTint : const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          border: Border.all(
            color: active ? PortalColors.brand : PortalColors.border,
          ),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: portalText(fontSize: 10.5, color: PortalColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PortalColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OtFilterGridPickerSheet extends StatelessWidget {
  const _OtFilterGridPickerSheet({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.allLabel,
    required this.items,
    required this.selected,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final String allLabel;
  final List<String> items;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final values = [allLabel, ...items.where((item) => item != allLabel)];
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

class _ClaimAction extends StatelessWidget {
  const _ClaimAction({
    required this.icon,
    required this.color,
    required this.tint,
    required this.onTap,
  });
  final IconData icon;
  final Color color, tint;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: tint,
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: 33,
        height: 33,
        child: Icon(icon, size: 17, color: color),
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final _ClaimStatus status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: status.tint,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      status.label,
      style: portalText(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: status.color,
      ),
    ),
  );
}

class _ClaimStatus {
  const _ClaimStatus(this.label, this.color, this.tint);
  final String label;
  final Color color, tint;
  static _ClaimStatus forValue(String value) => switch (value) {
    'Approved' => const _ClaimStatus(
      'Approved',
      Color(0xFF15803D),
      Color(0xFFDCFCE7),
    ),
    'Rejected' => const _ClaimStatus(
      'Rejected',
      Color(0xFFBA1A1A),
      Color(0xFFFFDAD6),
    ),
    _ => const _ClaimStatus('Pending', Color(0xFFB45309), Color(0xFFFEF3C7)),
  };
}

class _OtEmpty extends StatelessWidget {
  const _OtEmpty();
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
          Icons.receipt_long_outlined,
          size: 32,
          color: PortalColors.muted,
        ),
        const SizedBox(height: 10),
        Text(
          'No OT claims found',
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: PortalColors.heading,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Try changing your search or status filter.',
          style: portalText(fontSize: 12, color: PortalColors.muted),
        ),
      ],
    ),
  );
}

class _OtClaimStatusUpdate {
  const _OtClaimStatusUpdate({required this.status, required this.notes});
  final String status;
  final String notes;
}

class _OtClaimStatusSheet extends StatefulWidget {
  const _OtClaimStatusSheet({required this.claim});
  final _OtClaim claim;

  @override
  State<_OtClaimStatusSheet> createState() => _OtClaimStatusSheetState();
}

class _OtClaimStatusSheetState extends State<_OtClaimStatusSheet> {
  late String _status = widget.claim.status;
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        26,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.task_alt_rounded, color: PortalColors.brand, size: 29),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Update Claim Status',
                  style: portalText(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: PortalColors.heading,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                color: PortalColors.muted,
                tooltip: 'Close',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.claim.name} – ${widget.claim.date.split(' · ').first}',
            style: portalText(fontSize: 14, color: PortalColors.muted),
          ),
          const SizedBox(height: 24),
          Text(
            'OT Amount: ${widget.claim.amount} at ${widget.claim.multiplier}',
            style: portalText(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF16A34A),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 28, bottom: 24),
            child: Divider(height: 1),
          ),
          Text(
            'Status',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: PortalColors.secondaryText,
            ),
          ),
          const SizedBox(height: 9),
          DropdownButtonFormField<String>(
            initialValue: _status,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFD8E2F7),
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFD8E2F7),
                  width: 2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: PortalColors.brand,
                  width: 2,
                ),
              ),
            ),
            items: const ['Pending', 'Approved', 'Rejected']
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: _OtStatusMenuItem(value: value),
                  ),
                )
                .toList(),
            selectedItemBuilder: (context) => const [
              'Pending',
              'Approved',
              'Rejected',
            ].map((value) => _OtStatusMenuItem(value: value)).toList(),
            onChanged: (value) {
              if (value != null) setState(() => _status = value);
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Notes (Optional)',
            style: portalText(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: PortalColors.secondaryText,
            ),
          ),
          const SizedBox(height: 9),
          TextField(
            controller: _notesController,
            minLines: 3,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Add any notes...',
              hintStyle: portalText(
                fontSize: 14,
                color: const Color(0xFF98A2B3),
              ),
              contentPadding: const EdgeInsets.all(16),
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
                borderSide: const BorderSide(color: PortalColors.brand),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PortalColors.secondaryText,
                    side: const BorderSide(color: PortalColors.border),
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    _OtClaimStatusUpdate(
                      status: _status,
                      notes: _notesController.text,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: PortalColors.brand,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Update Status'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _OtStatusMenuItem extends StatelessWidget {
  const _OtStatusMenuItem({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (value) {
      'Approved' => (Icons.check_circle_rounded, const Color(0xFF16A34A)),
      'Rejected' => (Icons.cancel_rounded, const Color(0xFFDC2626)),
      _ => (Icons.hourglass_top_rounded, const Color(0xFFD97706)),
    };
    return Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(value),
      ],
    );
  }
}

class _ClaimDetailsSheet extends StatelessWidget {
  const _ClaimDetailsSheet({
    required this.claim,
    required this.onStatusAction,
    required this.onDelete,
  });
  final _OtClaim claim;
  final VoidCallback onStatusAction;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = _ClaimStatus.forValue(claim.status);
    final isApproved = claim.status == 'Approved';
    final isPending = claim.status == 'Pending';
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .86,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: PortalColors.brandTint,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.list_alt_rounded,
                      color: PortalColors.brand,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Claim Details',
                      style: portalText(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: PortalColors.heading,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: PortalColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                children: [
                  _DetailSection(
                    icon: Icons.format_list_bulleted_rounded,
                    title: 'Employee Information',
                    tint: const Color(0xFFF4F7FD),
                    iconColor: const Color(0xFF2563EB),
                    child: Column(
                      children: [
                        _DetailLine('Name', claim.name, 'ID', claim.id),
                        const SizedBox(height: 13),
                        _DetailLine(
                          'Department',
                          claim.department,
                          'Email',
                          claim.email.isEmpty ? '—' : claim.email,
                        ),
                        const SizedBox(height: 13),
                        _DetailLine(
                          'Salary/Month',
                          '₹${claim.salaryPerMonth.toStringAsFixed(0)}',
                          '',
                          '',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    icon: Icons.schedule_rounded,
                    title: 'Claim Information',
                    tint: const Color(0xFFFFF8F2),
                    iconColor: const Color(0xFFEA580C),
                    child: Column(
                      children: [
                        _DetailLine(
                          'Date',
                          claim.date.split(' · ').first,
                          'OT Hours',
                          claim.hours,
                          rightColor: const Color(0xFFEA580C),
                        ),
                        const SizedBox(height: 13),
                        _DetailLine(
                          'Multiplier',
                          claim.multiplier,
                          'OT Amount',
                          claim.amount,
                          rightColor: const Color(0xFF15803D),
                        ),
                        const SizedBox(height: 13),
                        _DetailLine('Reason', claim.reason, '', ''),
                        const SizedBox(height: 13),
                        Row(
                          children: [
                            Text(
                              'Status:',
                              style: portalText(
                                fontSize: 12.5,
                                color: PortalColors.muted,
                              ),
                            ),
                            const Spacer(),
                            _StatusBadge(status: status),
                          ],
                        ),
                        if (isApproved) ...[
                          const SizedBox(height: 13),
                          _DetailLine(
                            'Approved By',
                            claim.approvedBy.isEmpty
                                ? 'Admin'
                                : claim.approvedBy,
                            'Approved At',
                            claim.approvedAt,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    child: _DetailActionButton(
                      label: isApproved
                          ? 'Revert Approval'
                          : isPending
                          ? 'Approve Claim'
                          : 'Approve Claim',
                      color: isApproved
                          ? const Color(0xFFD97706)
                          : const Color(0xFF15803D),
                      onTap: onStatusAction,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailActionButton(
                      label: 'Delete',
                      color: const Color(0xFFDC2626),
                      onTap: onDelete,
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

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.icon,
    required this.title,
    required this.tint,
    required this.iconColor,
    required this.child,
  });
  final IconData icon;
  final String title;
  final Color tint, iconColor;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: tint,
      border: Border.all(color: PortalColors.border),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 8),
            Text(
              title,
              style: portalText(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: PortalColors.secondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 17),
        child,
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(
    this.leftLabel,
    this.leftValue,
    this.rightLabel,
    this.rightValue, {
    this.rightColor,
  });
  final String leftLabel, leftValue, rightLabel, rightValue;
  final Color? rightColor;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: _DetailValue(label: leftLabel, value: leftValue),
      ),
      if (rightLabel.isNotEmpty) ...[
        const SizedBox(width: 12),
        Expanded(
          child: _DetailValue(
            label: rightLabel,
            value: rightValue,
            color: rightColor,
          ),
        ),
      ],
    ],
  );
}

class _DetailValue extends StatelessWidget {
  const _DetailValue({required this.label, required this.value, this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: portalText(fontSize: 11.5, color: PortalColors.muted)),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: portalText(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: color ?? PortalColors.heading,
        ),
      ),
    ],
  );
}

class _DetailActionButton extends StatelessWidget {
  const _DetailActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
    ),
    child: Text(
      label,
      style: portalText(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}

class _OtClaim {
  _OtClaim({
    required this.recordId,
    required this.name,
    required this.id,
    required this.role,
    required this.department,
    required this.hours,
    required this.multiplier,
    required this.amount,
    required this.reason,
    required this.date,
    required this.status,
    required this.email,
    required this.salaryPerMonth,
    required this.approvedBy,
    required this.approvedAt,
    required this.claimDate,
  });

  factory _OtClaim.fromApi(AdminOtClaimModel item) => _OtClaim(
    recordId: item.id,
    name: item.employeeName.isEmpty ? 'Unknown employee' : item.employeeName,
    id: item.employeeId,
    role: item.department.isEmpty ? 'Employee' : item.department,
    department: item.department.isEmpty ? 'Employee' : item.department,
    hours: item.formattedOtHours.isNotEmpty
        ? item.formattedOtHours
        : '${item.otHours.toStringAsFixed(2)}h',
    multiplier: _numberLabel(item.multiplier),
    amount: '₹${item.otAmount.toStringAsFixed(2)}',
    reason: item.reason.isEmpty ? '—' : item.reason,
    date: _dateLabel(item.date, item.formattedDate),
    status: _statusLabel(item.status),
    email: item.email,
    salaryPerMonth: item.salaryPerMonth,
    approvedBy: item.approvedBy,
    approvedAt: _dateLabel(item.approvedAt, ''),
    claimDate: DateTime.tryParse(item.date) ?? DateTime(2000),
  );

  final String recordId,
      name,
      id,
      role,
      department,
      hours,
      amount,
      reason,
      date;
  String multiplier;
  String status;
  final String email;
  final double salaryPerMonth;
  final String approvedBy;
  final String approvedAt;
  final DateTime claimDate;
}

String _statusLabel(String raw) {
  final value = raw.trim().toLowerCase();
  if (value == 'approved') return 'Approved';
  if (value == 'rejected') return 'Rejected';
  return 'Pending';
}

String _numberLabel(double value) => value == value.roundToDouble()
    ? '${value.toInt()}x'
    : '${value.toStringAsFixed(1)}x';

String _dateLabel(String raw, String fallback) {
  final date = DateTime.tryParse(raw);
  if (date == null) return fallback.isEmpty ? '—' : fallback;
  final localDate = date.toLocal();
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
  final hour = localDate.hour % 12 == 0 ? 12 : localDate.hour % 12;
  final minute = localDate.minute.toString().padLeft(2, '0');
  final period = localDate.hour >= 12 ? 'PM' : 'AM';
  return '${localDate.day} ${months[localDate.month - 1]} ${localDate.year} · '
      '$hour:$minute $period';
}
