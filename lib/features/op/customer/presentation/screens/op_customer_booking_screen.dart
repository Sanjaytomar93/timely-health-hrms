import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timelay_health/core/notifications/download_notification.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/core/widgets/shimmer.dart';
import 'package:timelay_health/features/admin/shared/widgets/portal_filter_pickers.dart';
import 'package:timelay_health/features/notifications/presentation/widgets/top_notification_button.dart';
import 'package:timelay_health/features/op/customer/data/datasources/op_customer_remote_datasource.dart';
import 'package:timelay_health/features/op/customer/data/models/op_customer_bookings_response.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_booking_ui.dart';
import 'package:timelay_health/features/op/customer/presentation/utils/op_customer_export.dart';
import 'package:timelay_health/features/op/customer/presentation/widgets/op_payment_qr_upload_field.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';

class OpCustomerBookingScreen extends StatefulWidget {
  const OpCustomerBookingScreen({
    super.key,
    this.initialTab = 0,
    this.onMenuTap,
  });

  final int initialTab;
  final VoidCallback? onMenuTap;

  @override
  State<OpCustomerBookingScreen> createState() =>
      _OpCustomerBookingScreenState();
}

class _OpCustomerBookingScreenState extends State<OpCustomerBookingScreen> {
  late int _selectedTab; // 0: Customer, 1: Doctor
  final TextEditingController _searchController = TextEditingController();
  final OpCustomerRemoteDataSource _remote = OpCustomerRemoteDataSource();
  String _timeFilter = 'Today';
  DateTime? _customFrom;
  DateTime? _customTo;
  String _revenueCategory = 'All';
  bool _isBreakdownExpanded = false;
  bool _isLoading = true;
  int _requestId = 0;

  List<OpCustomerBookingUi> _bookings = const [];
  List<Map<String, dynamic>> _rawBookings = const [];
  Map<String, Map<String, dynamic>> _contactsById = const {};
  Map<String, Map<String, dynamic>> _contactsByNameKey = const {};
  OpCustomerBookingStats _stats = const OpCustomerBookingStats();
  OpCustomerCategoryStat _serviceStat = const OpCustomerCategoryStat();
  OpCustomerCategoryStat _labStat = const OpCustomerCategoryStat();
  OpCustomerCategoryStat _pharmacyStat = const OpCustomerCategoryStat();
  OpCustomerCategoryStat _feesStat = const OpCustomerCategoryStat();

  static const String _dateFilterKey = 'Date';
  static const String _monthFilterKey = 'Month';
  static const String _revenueFilterKey = 'Revenue';

  static const List<String> _revenueLabels = [
    'All Revenue Types',
    'Service Only',
    'Lab Only',
    'Pharmacy Only',
    'Fees Only',
  ];

  final List<String> _periodOptions = const [
    'All',
    'Today',
    'Yesterday',
    'Last 7 Days',
    'This Month',
    'Last Month',
    'This Year',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _searchController.addListener(() => setState(() {}));
    _loadBookings();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OpCustomerBookingUi> get _filteredBookings {
    final query = _searchController.text.trim().toLowerCase();
    final isCustomer = _selectedTab == 0;

    return _bookings.where((b) {
      if (b.isCustomerReferral != isCustomer) return false;
      if (!_matchesRevenueUi(b)) return false;

      if (query.isNotEmpty) {
        final matchesId = b.id.toLowerCase().contains(query);
        final matchesPatient = b.patientName.toLowerCase().contains(query);
        final matchesPatientPhone = b.patientPhone.toLowerCase().contains(query);
        final matchesReferred = b.referredByName.toLowerCase().contains(query);
        final matchesDoctor = b.doctorName.toLowerCase().contains(query);
        if (!matchesId &&
            !matchesPatient &&
            !matchesPatientPhone &&
            !matchesReferred &&
            !matchesDoctor) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  bool _matchesRevenueUi(OpCustomerBookingUi b) {
    switch (_revenueCategory) {
      case 'Service Only':
        return b.serviceAmount.isNotEmpty;
      case 'Lab Only':
        return b.labAmount.isNotEmpty;
      case 'Pharmacy Only':
        return b.pharmacyAmount.isNotEmpty;
      case 'Fees Only':
        return b.feesAmount.isNotEmpty;
      default:
        return true;
    }
  }

  bool _matchesRevenueRaw(Map<String, dynamic> json) {
    num n(dynamic v) {
      if (v is num) return v;
      return num.tryParse('$v') ?? 0;
    }

    switch (_revenueCategory) {
      case 'Service Only':
        return n(json['serviceAmount']) > 0;
      case 'Lab Only':
        return n(json['labAmount'] ?? json['labTotal']) > 0;
      case 'Pharmacy Only':
        return n(json['pharmacyAmount'] ?? json['medicineTotal']) > 0;
      case 'Fees Only':
        return n(json['feesAmount']) > 0;
      default:
        return true;
    }
  }

  String _revenueChipLabel() {
    if (_revenueCategory == 'All' ||
        _revenueCategory == 'All Revenue Types') {
      return _revenueFilterKey;
    }
    return _revenueCategory;
  }

  bool get _hasRevenueFilter {
    return _revenueCategory != 'All' &&
        _revenueCategory != 'All Revenue Types';
  }

  Future<void> _pickRevenueFilter() async {
    final selectedLabel = _revenueCategory == 'All'
        ? 'All Revenue Types'
        : _revenueCategory;
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Revenue Type',
      subtitle: 'Filter bookings by revenue category',
      icon: Icons.account_balance_wallet_rounded,
      items: _revenueLabels,
      selected: selectedLabel,
      dotColorBuilder: (item) {
        switch (item) {
          case 'Service Only':
            return const Color(0xFF2563EB);
          case 'Lab Only':
            return const Color(0xFF7C3AED);
          case 'Pharmacy Only':
            return const Color(0xFF059669);
          case 'Fees Only':
            return const Color(0xFFD97706);
          default:
            return const Color(0xFF64748B);
        }
      },
    );
    if (!mounted || picked == null) return;
    setState(() {
      _revenueCategory =
          picked == 'All Revenue Types' ? 'All' : picked;
      _applyTabBreakdown();
    });
  }

  void _clearRevenueFilter() {
    if (!_hasRevenueFilter) return;
    setState(() {
      _revenueCategory = 'All';
      _applyTabBreakdown();
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: portalText(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool get _hasCustomRange =>
      (_timeFilter == _dateFilterKey || _timeFilter == _monthFilterKey) &&
      _customFrom != null &&
      _customTo != null;

  (String?, String?) _resolveDateRange() {
    if (_hasCustomRange) {
      return (
        PortalFilterPickers.ymd(_customFrom!),
        PortalFilterPickers.ymd(_customTo!),
      );
    }
    return OpWalkinDateRange.forPeriod(_timeFilter);
  }

  Future<void> _pickPeriodFilter() async {
    final current =
        _periodOptions.contains(_timeFilter) ? _timeFilter : 'Today';
    final picked = await PortalFilterPickers.showOptions(
      context: context,
      title: 'Time Period',
      subtitle: 'Filter customer bookings by period',
      icon: Icons.schedule_rounded,
      items: _periodOptions,
      selected: current,
    );
    if (!mounted || picked == null) return;
    if (_timeFilter == picked && !_isLoading) return;
    setState(() {
      _timeFilter = picked;
      _customFrom = null;
      _customTo = null;
    });
    await _loadBookings();
  }

  Future<void> _pickCustomDateRange() async {
    final range = await PortalFilterPickers.showDateRange(
      context: context,
      initialStart: _timeFilter == _dateFilterKey ? _customFrom : null,
      initialEnd: _timeFilter == _dateFilterKey ? _customTo : null,
      lockToCurrentMonth: true,
    );
    if (!mounted || range == null) return;
    setState(() {
      _timeFilter = _dateFilterKey;
      _customFrom = range.start;
      _customTo = range.end;
    });
    await _loadBookings();
  }

  Future<void> _pickMonthFilter() async {
    final now = DateTime.now();
    final selectedName = _timeFilter == _monthFilterKey && _customFrom != null
        ? PortalFilterPickers.monthNames[_customFrom!.month - 1]
        : PortalFilterPickers.monthNames[now.month - 1];

    final picked = await PortalFilterPickers.showGrid(
      context: context,
      title: 'Select Month',
      subtitle: 'Pick a month to filter customer bookings',
      icon: Icons.calendar_month_rounded,
      allLabel: 'All Months',
      items: PortalFilterPickers.monthNames,
      selected: selectedName,
      highlightItem: PortalFilterPickers.monthNames[now.month - 1],
    );
    if (!mounted || picked == null) return;

    if (picked == 'All Months') {
      setState(() {
        _timeFilter = 'All';
        _customFrom = null;
        _customTo = null;
      });
      await _loadBookings();
      return;
    }

    final monthIndex = PortalFilterPickers.monthNames.indexOf(picked);
    if (monthIndex < 0) return;
    final month = monthIndex + 1;
    final year = now.year;
    setState(() {
      _timeFilter = _monthFilterKey;
      _customFrom = DateTime(year, month, 1);
      _customTo = DateTime(year, month + 1, 0);
    });
    await _loadBookings();
  }

  void _clearCustomFilter() {
    setState(() {
      _timeFilter = 'Today';
      _customFrom = null;
      _customTo = null;
    });
    _loadBookings();
  }

  String _dateChipLabel() {
    if (_timeFilter != _dateFilterKey ||
        _customFrom == null ||
        _customTo == null) {
      return _dateFilterKey;
    }
    return '${PortalFilterPickers.chipDate(_customFrom!)}-${PortalFilterPickers.chipDate(_customTo!)}';
  }

  String _monthChipLabel() {
    if (_timeFilter != _monthFilterKey || _customFrom == null) {
      return _monthFilterKey;
    }
    return PortalFilterPickers.monthAbbr(_customFrom!.month);
  }

  Future<List<Map<String, dynamic>>> _fetchContactJsons({
    required String type,
    required String status,
  }) async {
    try {
      final resp = await _remote.getReferralContacts(
        type: type,
        limit: 500,
        status: status,
      );
      return resp.contacts.map((c) => c.json).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _ensureReferralContactsLoaded() async {
    if (_contactsById.isNotEmpty) return;
    try {
      const specs = [
        (type: 'customer', status: 'active'),
        (type: 'doctor', status: 'active'),
        (type: 'customer', status: 'inactive'),
        (type: 'doctor', status: 'inactive'),
      ];
      final lists = await Future.wait(
        specs.map((s) => _fetchContactJsons(type: s.type, status: s.status)),
      );
      final byId = <String, Map<String, dynamic>>{};
      final byName = <String, Map<String, dynamic>>{};
      for (final contacts in lists) {
        for (final json in contacts) {
          final id = (json['_id'] ?? '').toString().trim();
          if (id.isNotEmpty) byId[id] = json;
          final type =
              (json['referralType'] ?? '').toString().trim().toLowerCase();
          final name =
              (json['customerName'] ?? json['doctorName'] ?? json['name'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
          if (name.isNotEmpty) {
            byName['$type|$name'] = json;
            byName.putIfAbsent('|$name', () => json);
          }
        }
      }
      _contactsById = byId;
      _contactsByNameKey = byName;
    } catch (_) {
      // Non-fatal: bookings still render with embedded referralContactDetails.
    }
  }

  Map<String, dynamic> _enrichBookingWithContact(
    Map<String, dynamic> booking,
  ) {
    final existingContact = booking['referralContactDetails'] is Map
        ? Map<String, dynamic>.from(booking['referralContactDetails'] as Map)
        : <String, dynamic>{};
    final contactId = (booking['referralContactId'] ??
            booking['referralCustomerId'] ??
            booking['referralDoctorId'] ??
            existingContact['_id'] ??
            '')
        .toString()
        .trim();
    final type = (booking['referralType'] ??
            existingContact['referralType'] ??
            'customer')
        .toString()
        .trim()
        .toLowerCase();
    final name = (booking['referredByCustomer'] ??
            booking['referredByDoctor'] ??
            booking['referredBy'] ??
            existingContact['name'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();

    final matched = _contactsById[contactId] ??
        _contactsByNameKey['$type|$name'] ??
        _contactsByNameKey['|$name'];
    if (matched == null) return booking;

    final mergedContact = Map<String, dynamic>.from(existingContact);
    void fillIfEmpty(String targetKey, List<String> sourceKeys) {
      final current = (mergedContact[targetKey] ?? '').toString().trim();
      if (current.isNotEmpty && current != 'null') return;
      for (final src in sourceKeys) {
        final v = (matched[src] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null') {
          mergedContact[targetKey] = v;
          return;
        }
      }
    }

    fillIfEmpty('customerOrganization', [
      'customerOrganization',
      'organization',
    ]);
    fillIfEmpty('doctorOrganization', [
      'doctorOrganization',
      'organization',
      'clinicName',
    ]);
    fillIfEmpty('organization', [
      'customerOrganization',
      'doctorOrganization',
      'organization',
    ]);
    fillIfEmpty('customerAddress', ['customerAddress', 'address', 'location']);
    fillIfEmpty('doctorAddress', ['doctorAddress', 'address', 'location']);
    fillIfEmpty('address', [
      'customerAddress',
      'doctorAddress',
      'address',
      'location',
    ]);
    fillIfEmpty('phone', ['customerPhone', 'doctorPhone', 'phone']);
    fillIfEmpty('paymentQrImage', ['paymentQrImage']);

    return {
      ...booking,
      'referralContactDetails': mergedContact,
    };
  }

  Future<void> _loadBookings({bool showLoading = true}) async {
    final requestId = ++_requestId;
    if (showLoading && mounted) setState(() => _isLoading = true);
    final (from, to) = _resolveDateRange();
    try {
      final bookingsFuture = _remote.getAllReferralBookings(
        apptFrom: from,
        apptTo: to,
      );
      await _ensureReferralContactsLoaded();
      final response = await bookingsFuture;
      if (!mounted || requestId != _requestId) return;
      final enriched = response.bookings
          .map(_enrichBookingWithContact)
          .toList(growable: false);
      setState(() {
        _rawBookings = enriched;
        _bookings = enriched
            .map(OpCustomerBookingUi.fromJson)
            .toList(growable: false);
        _isLoading = false;
        _applyTabBreakdown();
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _isLoading = false);
      _snack('Unable to load customer bookings');
    }
  }

  void _applyTabBreakdown() {
    final isCustomer = _selectedTab == 0;
    final subset = _rawBookings.where((json) {
      final contact = json['referralContactDetails'];
      final type = (json['referralType'] ??
              (contact is Map ? contact['referralType'] : null) ??
              'customer')
          .toString()
          .toLowerCase();
      final customer = type != 'doctor';
      if (customer != isCustomer) return false;
      return _matchesRevenueRaw(json);
    }).toList();
    final agg = OpCustomerBookingsResponse.aggregate(subset);
    _stats = agg.stats;
    _serviceStat = agg.service;
    _labStat = agg.lab;
    _pharmacyStat = agg.pharmacy;
    _feesStat = agg.fees;
  }

  String _inr(num value) {
    final rounded =
        value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
    return '₹$rounded';
  }

  String _pct(num value) {
    final rounded =
        value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
    return '$rounded%';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredBookings;

    final totalBookings = filtered.length;
    final uniqueCount =
        filtered.map((b) => b.referredByName.trim().toLowerCase()).toSet().length;
    final paidCount =
        filtered.where((b) => b.paymentStatus == 'PAID').length;
    final partialCount =
        filtered.where((b) => b.paymentStatus == 'PARTIAL').length;
    final pendingCount = filtered
        .where((b) => b.paymentStatus != 'PAID' && b.paymentStatus != 'PARTIAL')
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      resizeToAvoidBottomInset: false,
      body: PortalSafeArea(
        bottom: false,
        statusBarColor: const Color(0xFF26204A),
        child: Column(
          children: [
            _buildTopAppBar(),

            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF26204A),
                onRefresh: () => _loadBookings(showLoading: true),
                child: ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _buildSegmentedTabs(),
                    const SizedBox(height: 14),

                    _buildSearchBar(),
                    const SizedBox(height: 12),

                    _buildTimeFilterChips(),
                    const SizedBox(height: 14),

                    _buildRevenueBreakdownCard(
                      bookingCount: _stats.totalPatients,
                    ),
                    const SizedBox(height: 14),

                    _buildKpiRow(
                      total: totalBookings,
                      count: uniqueCount > 0 ? uniqueCount : totalBookings,
                      paid: paidCount,
                      partial: partialCount,
                      pending: pendingCount,
                    ),
                    const SizedBox(height: 12),
                    _buildExportButton(),
                    const SizedBox(height: 14),

                    _buildBookingsHeader(),
                    const SizedBox(height: 12),

                    if (_isLoading)
                      const _CustomerBookingsShimmer()
                    else ...[
                      for (final booking in filtered) ...[
                        _buildBookingCard(booking),
                        const SizedBox(height: 8),
                      ],
                      if (filtered.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            'Showing ${filtered.length} of ${_bookings.where((b) => b.isCustomerReferral == (_selectedTab == 0) && _matchesRevenueUi(b)).length} customer bookings',
                            style: portalText(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (filtered.isEmpty) _buildEmptyState(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    final isCustomer = _selectedTab == 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF26204A),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onMenuTap ??
                () => Scaffold.maybeOf(context)?.openDrawer(),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDF0),
                borderRadius: BorderRadius.circular(11),
              ),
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
              children: [
                Text(
                  isCustomer ? 'Customer Bookings' : 'Doctor Bookings',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  isCustomer
                      ? 'Customer referred OP bookings'
                      : 'Doctor referred OP bookings',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.75),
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

  Widget _buildSegmentedTabs() {
    final customerCount =
        _bookings.where((b) => b.isCustomerReferral).length;
    final doctorCount =
        _bookings.where((b) => !b.isCustomerReferral).length;

    return Container(
      height: 48,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedTab = 0;
                _applyTabBreakdown();
              }),
              behavior: HitTestBehavior.opaque,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: _selectedTab == 0
                      ? const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: _selectedTab == 0
                          ? const Color(0xFF1E1B4B)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Customer',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: _selectedTab == 0
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: _selectedTab == 0
                            ? const Color(0xFF1E1B4B)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedTab == 0
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$customerCount',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _selectedTab == 0
                              ? const Color(0xFF1E1B4B)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedTab = 1;
                _applyTabBreakdown();
              }),
              behavior: HitTestBehavior.opaque,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: _selectedTab == 1
                      ? const [
                          BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      size: 16,
                      color: _selectedTab == 1
                          ? const Color(0xFF1E1B4B)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Doctor',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: _selectedTab == 1
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: _selectedTab == 1
                            ? const Color(0xFF1E1B4B)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedTab == 1
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$doctorCount',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _selectedTab == 1
                              ? const Color(0xFF1E1B4B)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 16,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: portalText(
                fontSize: 12,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search PID, Name, Doctor...',
                hintStyle: portalText(
                  fontSize: 12,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {});
              },
              child: const Icon(
                Icons.clear_rounded,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeFilterChips() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - (3 * 6)) / 4;
        final periodSelected = _periodOptions.contains(_timeFilter);
        final periodLabel = periodSelected ? _timeFilter : 'Period';
        final extraFilters = [
          _revenueFilterKey,
          _dateFilterKey,
          _monthFilterKey,
        ];

        Widget chip({
          required bool selected,
          required String label,
          required IconData icon,
          required VoidCallback onTap,
          VoidCallback? onClear,
          bool showClear = false,
        }) {
          return GestureDetector(
            onTap: onTap,
            child: Container(
              width: itemWidth,
              height: 32,
              padding: EdgeInsets.only(
                left: 6,
                right: showClear ? 4 : 6,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF26204A) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF26204A)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 13,
                    color: selected ? Colors.white : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  if (showClear) ...[
                    const SizedBox(width: 2),
                    GestureDetector(
                      onTap: onClear,
                      behavior: HitTestBehavior.opaque,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ] else ...[
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color:
                          selected ? Colors.white : const Color(0xFF64748B),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return SizedBox(
          height: 32,
          width: constraints.maxWidth,
          child: Row(
            children: [
              chip(
                selected: periodSelected,
                label: periodLabel,
                icon: Icons.schedule_rounded,
                onTap: _pickPeriodFilter,
              ),
              for (final option in extraFilters) ...[
                const SizedBox(width: 6),
                Builder(
                  builder: (_) {
                    final isDate = option == _dateFilterKey;
                    final isMonth = option == _monthFilterKey;
                    final isRevenue = option == _revenueFilterKey;
                    final isSelected = isRevenue
                        ? _hasRevenueFilter
                        : _timeFilter == option;
                    final showClear = isRevenue
                        ? _hasRevenueFilter
                        : (isSelected &&
                            ((isDate &&
                                    _customFrom != null &&
                                    _customTo != null) ||
                                (isMonth && _customFrom != null)));
                    final label = isDate
                        ? _dateChipLabel()
                        : (isMonth
                            ? _monthChipLabel()
                            : (isRevenue ? _revenueChipLabel() : option));
                    return chip(
                      selected: isSelected,
                      label: label,
                      icon: isDate
                          ? Icons.date_range_rounded
                          : (isMonth
                              ? Icons.calendar_month_rounded
                              : Icons.account_balance_wallet_outlined),
                      showClear: showClear,
                      onClear: isRevenue
                          ? _clearRevenueFilter
                          : _clearCustomFilter,
                      onTap: () async {
                        if (isRevenue) {
                          await _pickRevenueFilter();
                          return;
                        }
                        if (isDate) {
                          await _pickCustomDateRange();
                          return;
                        }
                        if (isMonth) await _pickMonthFilter();
                      },
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildRevenueBreakdownCard({required int bookingCount}) {
    final totalFootfall = _serviceStat.footFall +
        _labStat.footFall +
        _pharmacyStat.footFall +
        _feesStat.footFall;
    return Container(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF26204A).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.credit_card_rounded,
                  size: 15,
                  color: Color(0xFF26204A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REVENUE BREAKDOWN',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                        letterSpacing: 0.25,
                      ),
                    ),
                    Text(
                      '(based on current filters)',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE0E7FF)),
                ),
                child: Text(
                  '$bookingCount bookings',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF26204A),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => setState(() => _isBreakdownExpanded = !_isBreakdownExpanded),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isBreakdownExpanded ? 'Hide' : 'Show',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      Icon(
                        _isBreakdownExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: const Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isBreakdownExpanded) ...[
            const SizedBox(height: 12),
            _channelCard(
              title: 'SERVICE REVENUE',
              icon: Icons.layers_outlined,
              footfall: '${_serviceStat.footFall.toInt()}',
              amount: _inr(_serviceStat.total),
              bg: const Color(0xFFEFF6FF),
              accent: const Color(0xFF1D4ED8),
              lines: [
                ('Cash', _inr(_serviceStat.cash), const Color(0xFF047857)),
                ('Online', _inr(_serviceStat.online), const Color(0xFF4338CA)),
                ('Wallet', _inr(_serviceStat.wallet), const Color(0xFF64748B)),
                ('Pending', _inr(_serviceStat.pending), const Color(0xFFE11D48)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'LAB REVENUE',
              icon: Icons.science_outlined,
              footfall: '${_labStat.footFall.toInt()}',
              amount: _inr(_labStat.total),
              bg: const Color(0xFFFAF5FF),
              accent: const Color(0xFF6D28D9),
              lines: [
                ('Cash', _inr(_labStat.cash), const Color(0xFF047857)),
                ('Online', _inr(_labStat.online), const Color(0xFF4338CA)),
                ('Wallet', _inr(_labStat.wallet), const Color(0xFF64748B)),
                ('Pending', _inr(_labStat.pending), const Color(0xFFE11D48)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'PHARMACY REVENUE',
              icon: Icons.local_pharmacy_outlined,
              footfall: '${_pharmacyStat.footFall.toInt()}',
              amount: _inr(_pharmacyStat.total),
              bg: const Color(0xFFECFDF5),
              accent: const Color(0xFF047857),
              lines: [
                ('Cash', _inr(_pharmacyStat.cash), const Color(0xFF047857)),
                ('Online', _inr(_pharmacyStat.online), const Color(0xFF4338CA)),
                ('Wallet', _inr(_pharmacyStat.wallet), const Color(0xFF64748B)),
                ('Pending', _inr(_pharmacyStat.pending), const Color(0xFFE11D48)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'FEES REVENUE',
              icon: Icons.receipt_long_outlined,
              footfall: '${_feesStat.footFall.toInt()}',
              amount: _inr(_feesStat.total),
              bg: const Color(0xFFFFFBEB),
              accent: const Color(0xFFD97706),
              lines: [
                ('Cash', _inr(_feesStat.cash), const Color(0xFF047857)),
                ('Online', _inr(_feesStat.online), const Color(0xFF4338CA)),
                ('Wallet', _inr(_feesStat.wallet), const Color(0xFF64748B)),
                ('Pending', _inr(_feesStat.pending), const Color(0xFFE11D48)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'TOTAL REVENUE',
              icon: Icons.currency_rupee_rounded,
              footfall: '${totalFootfall.toInt()}',
              amount: _inr(_stats.totalRevenue),
              bg: const Color(0xFFF8FAFC),
              accent: const Color(0xFF1E293B),
              isTotal: true,
              lines: [
                ('Svc', _inr(_serviceStat.total), const Color(0xFF1D4ED8)),
                ('Lab', _inr(_labStat.total), const Color(0xFF6D28D9)),
                ('Pharm', _inr(_pharmacyStat.total), const Color(0xFF047857)),
                ('Fees', _inr(_feesStat.total), const Color(0xFFD97706)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'TOTAL PAYABLE',
              icon: Icons.call_made_rounded,
              footfall: 'Payout',
              amount: _inr(_stats.totalReferralPayable),
              bg: const Color(0xFFFFF1F2),
              accent: const Color(0xFFE11D48),
              isTotal: true,
              lines: [
                ('Svc', _inr(_serviceStat.referralPayable), const Color(0xFF1D4ED8)),
                ('Lab', _inr(_labStat.referralPayable), const Color(0xFF6D28D9)),
                ('Pharm', _inr(_pharmacyStat.referralPayable), const Color(0xFF047857)),
                ('Fees', _inr(_feesStat.referralPayable), const Color(0xFFD97706)),
              ],
            ),
            const SizedBox(height: 8),
            _channelCard(
              title: 'REFERRAL PAYOUT %',
              icon: Icons.percent_rounded,
              footfall: 'of Revenue',
              amount: _pct(_stats.referralPayoutPct),
              bg: const Color(0xFFFDF4FF),
              accent: const Color(0xFFC026D3),
              lines: [
                ('Booking', _inr(_stats.totalRevenue), const Color(0xFF1E293B)),
                (
                  'Payable',
                  _inr(_stats.totalReferralPayable),
                  const Color(0xFFE11D48),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _channelCard({
    required String title,
    required IconData icon,
    required String footfall,
    required String amount,
    required Color bg,
    required Color accent,
    bool isTotal = false,
    required List<(String, String, Color)> lines,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTotal
              ? const Color(0xFFE2E8F0)
              : accent.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    letterSpacing: 0.25,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    footfall.startsWith('of') || footfall == 'Payout'
                        ? footfall
                        : 'FootFall: $footfall',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: accent.withValues(alpha: 0.8),
                    ),
                  ),
                  Text(
                    amount,
                    style: portalText(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: accent,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: accent.withValues(alpha: 0.12)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final line in lines)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${line.$1}: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: line.$3,
                        ),
                      ),
                      TextSpan(
                        text: line.$2,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: line.$3,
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

  Widget _buildKpiRow({
    required int total,
    required int count,
    required int paid,
    required int partial,
    required int pending,
  }) {
    final isCustomer = _selectedTab == 0;
    return Row(
      children: [
        Expanded(
          child: _kpiCard(
            title: isCustomer ? 'TOTAL CUSTOMERS' : 'TOTAL DOCTORS',
            value: '$count',
            sub: '$total bookings',
            icon: isCustomer
                ? Icons.groups_2_outlined
                : Icons.medical_services_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kpiCard(
            title: 'PAID',
            value: '$paid',
            sub: 'completed payments',
            subColor: const Color(0xFF94A3B8),
            icon: Icons.check_circle_outline_rounded,
            iconBg: const Color(0xFFECFDF5),
            iconColor: const Color(0xFF10B981),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kpiCard(
            title: 'PARTIAL',
            value: '$partial',
            sub: 'partially paid',
            subColor: const Color(0xFF94A3B8),
            icon: Icons.pie_chart_rounded,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kpiCard(
            title: 'PENDING',
            value: '$pending',
            sub: 'pending payments',
            subColor: const Color(0xFF94A3B8),
            icon: Icons.cancel_outlined,
            iconBg: const Color(0xFFFFF7ED),
            iconColor: const Color(0xFFF97316),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String sub,
    Color? subColor,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 12, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: portalText(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF0F172A),
              height: 1.1,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
              color: subColor ?? const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBookings() async {
    final isCustomer = _selectedTab == 0;
    final filtered = _filteredBookings;
    if (filtered.isEmpty) {
      _snack(
        isCustomer
            ? 'No customer customer bookings to export'
            : 'No doctor customer bookings to export',
      );
      return;
    }

    final action = await OpCsvDelivery.showActionSheet(
      context: context,
      title: isCustomer
          ? 'Export Customer Bookings'
          : 'Export Doctor Bookings',
      subtitle: isCustomer
          ? 'Download or share customer booking records CSV file'
          : 'Download or share doctor booking records CSV file',
    );
    if (action == null || !mounted) return;

    try {
      final path = isCustomer
          ? await OpCustomerExport.exportCustomerBookings(
              bookings: filtered,
              action: action,
            )
          : await OpCustomerExport.exportDoctorBookings(
              bookings: filtered,
              action: action,
            );

      if (!mounted) return;
      if (action == OpCsvAction.share) {
        _snack(
          isCustomer
              ? 'Customer customer bookings CSV shared'
              : 'Doctor customer bookings CSV shared',
        );
      } else {
        _snack(
          path == null || path.isEmpty
              ? (isCustomer
                  ? 'Customer customer bookings CSV downloaded'
                  : 'Doctor customer bookings CSV downloaded')
              : 'Saved: ${path.split('/').last}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to export: $e');
    }
  }

  Widget _buildExportButton() {
    return GestureDetector(
      onTap: _exportBookings,
      child: Container(
        width: double.infinity,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.file_download_outlined,
              size: 16,
              color: Color(0xFF059669),
            ),
            const SizedBox(width: 6),
            Text(
              'Export CSV',
              style: portalText(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF059669),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingsHeader() {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: const Color(0xFF26204A).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.assignment_outlined,
            size: 14,
            color: Color(0xFF26204A),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          'CUSTOMER BOOKINGS',
          style: portalText(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E293B),
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildBookingCard(OpCustomerBookingUi b) {
    final isFreeRevisitZero = b.isFreeRevisitZero;
    final payStatus = b.paymentStatus == 'UNPAID' ? 'PENDING' : b.paymentStatus;
    final isPaid = isFreeRevisitZero || payStatus == 'PAID';
    final isPartial = !isFreeRevisitZero && payStatus == 'PARTIAL';
    final badgeLabel = isFreeRevisitZero ? 'FREE REVISIT' : payStatus;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  b.id,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFECFDF5)
                      : (isPartial
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFFEF2F2)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isPaid
                        ? const Color(0xFFD1FAE5)
                        : (isPartial
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFFECACA)),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isFreeRevisitZero)
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 11,
                        color: Color(0xFF059669),
                      )
                    else
                      Container(
                        width: 5.5,
                        height: 5.5,
                        decoration: BoxDecoration(
                          color: isPaid
                              ? const Color(0xFF10B981)
                              : (isPartial
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFFEF4444)),
                          shape: BoxShape.circle,
                        ),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      badgeLabel,
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: isPaid
                            ? const Color(0xFF059669)
                            : (isPartial
                                ? const Color(0xFFB45309)
                                : const Color(0xFFDC2626)),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.isCustomerReferral
                            ? 'REFERRED BY CUSTOMER'
                            : 'REFERRED BY DOCTOR',
                        style: portalText(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: !b.isCustomerReferral
                                  ? const Color(0xFF8B5CF6)
                                  : const Color(0xFF26204A),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              !b.isCustomerReferral
                                  ? 'D'
                                  : (b.referredByName.isNotEmpty
                                      ? b.referredByName[0].toUpperCase()
                                      : 'R'),
                              style: portalText(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.referredByName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  !b.isCustomerReferral && b.orgName.isNotEmpty
                                      ? b.orgName
                                      : b.referredByPhone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 48,
                  color: const Color(0xFFE2E8F0),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PATIENT DETAILS',
                        style: portalText(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        b.patientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        b.patientAgeGender,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        b.patientPhone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 10,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFDCFCE7)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Text(
                    b.bookingType,
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF047857),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    b.slotTime,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF047857),
                    ),
                  ),
                ),
                Text(
                  'Total: ${b.totalAmount}',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),

          if (b.labAmount.isNotEmpty ||
              b.pharmacyAmount.isNotEmpty ||
              b.feesAmount.isNotEmpty ||
              b.serviceAmount.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (b.labAmount.isNotEmpty) ...[
                  _tag(
                    'Lab: ${b.labAmount}',
                    const Color(0xFFFAF5FF),
                    const Color(0xFFE9D5FF),
                    const Color(0xFF7E22CE),
                  ),
                  const SizedBox(width: 6),
                ],
                if (b.serviceAmount.isNotEmpty) ...[
                  _tag(
                    'Service: ${b.serviceAmount}',
                    const Color(0xFFEFF6FF),
                    const Color(0xFFBFDBFE),
                    const Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 6),
                ],
                if (b.pharmacyAmount.isNotEmpty) ...[
                  _tag(
                    'Pharmacy: ${b.pharmacyAmount}',
                    const Color(0xFFECFDF5),
                    const Color(0xFFA7F3D0),
                    const Color(0xFF059669),
                  ),
                  const SizedBox(width: 6),
                ],
                if (b.feesAmount.isNotEmpty) ...[
                  _tag(
                    'Fees: ${b.feesAmount}',
                    const Color(0xFFFFF7ED),
                    const Color(0xFFFED7AA),
                    const Color(0xFFEA580C),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 10),

          if (!b.isCustomerReferral && b.isWithin48Hours) ...[
            _buildDoctor48HoursStrip(),
          ] else ...[
            if (b.breakdownText.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  b.breakdownText,
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  b.isCustomerReferral
                      ? 'Customer Payable (Total):'
                      : 'Receivables (Total):',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  b.customerPayable,
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),
          _buildCardPayoutBar(b),

          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  b.bookingDate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!b.isCustomerReferral) ...[
                    GestureDetector(
                      onTap: () => _downloadDoctorBooking(b),
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFA7F3D0),
                            width: 0.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.file_download_outlined,
                          size: 17,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  GestureDetector(
                    onTap: () => _showBookingDetails(b),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.visibility_outlined,
                        size: 17,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _showUpdatePaymentSheet(b),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 17,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _downloadDoctorBooking(OpCustomerBookingUi b) async {
    if (b.isWithin48Hours) {
      _snack('Download will be available after 48 hours');
      return;
    }
    final action = await OpCsvDelivery.showActionSheet(
      context: context,
      title: 'Download Doctor Receivables',
      subtitle: 'Download or share receivables CSV for ${b.id}',
    );
    if (action == null || !mounted) return;
    try {
      final path = await OpCustomerExport.exportDoctorBookings(
        bookings: [b],
        action: action,
      );
      if (!mounted) return;
      if (action == OpCsvAction.share) {
        _snack('Doctor receivables CSV shared');
      } else {
        _snack(
          path == null || path.isEmpty
              ? 'Doctor receivables CSV downloaded'
              : 'Saved: ${path.split('/').last}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to download: $e');
    }
  }

  Widget _buildDoctor48HoursStrip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 13.5,
            color: Color(0xFFB45309),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Consolidation will update in 48hrs',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFB45309),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              'Receivables',
              style: portalText(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardPayoutBar(OpCustomerBookingUi b) {
    final isFreeZero = b.isTotalPayableZero && b.isFreeRevisit;
    final isDiscZero = b.isTotalPayableZero && b.isDiscountAdjusted;
    final isFirstUpdate =
        b.isTotalPayableZero && !isFreeZero && !isDiscZero;

    final (bg, border, textColor) = b.isSettled
        ? (
            const Color(0xFFECFDF5),
            const Color(0xFFA7F3D0),
            const Color(0xFF065F46),
          )
        : isFreeZero
            ? (
                const Color(0xFFECFDF5),
                const Color(0xFFA7F3D0),
                const Color(0xFF047857),
              )
            : isDiscZero
                ? (
                    const Color(0xFFF8FAFC),
                    const Color(0xFFCBD5E1),
                    const Color(0xFF475569),
                  )
                : isFirstUpdate
                    ? (
                        const Color(0xFFEEF2FF),
                        const Color(0xFFC7D2FE),
                        const Color(0xFF4338CA),
                      )
                    : (
                        const Color(0xFFFEF2F2),
                        const Color(0xFFFECACA),
                        const Color(0xFFDC2626),
                      );

    final Widget leftContent;
    if (b.isSettled) {
      leftContent = Text(
        'Paid at: ${b.settledAt}',
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      );
    } else if (isDiscZero) {
      leftContent = Text(
        '₹0 · Discount adjusted',
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      );
    } else if (isFreeZero) {
      leftContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Free Revisit · No payment needed',
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          if (b.freeRevisitTill.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              'Validity active till ${b.freeRevisitTill}',
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF059669),
              ),
            ),
          ],
        ],
      );
    } else if (isFirstUpdate) {
      leftContent = Text(
        !b.isCustomerReferral && b.isWithin48Hours
            ? 'Receivables updating in 48hrs'
            : 'First Update ${b.isCustomerReferral ? 'Customer' : 'Doctor'}',
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      );
    } else {
      leftContent = Text(
        'To Pay: ${b.customerPayable}',
        style: portalText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(child: leftContent),
          const SizedBox(width: 8),
          if (b.isSettled) ...[
            const Icon(
              Icons.check_circle_rounded,
              size: 13,
              color: Color(0xFF059669),
            ),
            const SizedBox(width: 3),
            Text(
              'Settled',
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF059669),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _showUpdatePaymentSheet(b),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF059669),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Paid',
                  style: portalText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ] else if (b.isNoPayable)
            GestureDetector(
              onTap: () => _showUpdatePaymentSheet(b),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 12,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'NO PAYABLE',
                      style: portalText(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            GestureDetector(
              onTap: () => _showUpdatePaymentSheet(b),
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pending_outlined,
                    size: 13,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'PENDING',
                    style: portalText(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tag(String label, Color bg, Color border, Color textCol) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Text(
        label,
        style: portalText(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: textCol,
        ),
      ),
    );
  }

  void _showBookingDetails(OpCustomerBookingUi b) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 25,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4F46E5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      b.isCustomerReferral
                          ? Icons.person_rounded
                          : Icons.medical_services_rounded,
                      size: 22,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.isCustomerReferral
                              ? 'Customer Details'
                              : 'Doctor Details',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ID: 6ac07d881dc001ab294c6c04',
                          style: portalText(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    color: const Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4F46E5),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              !b.isCustomerReferral
                                  ? 'D'
                                  : (b.referredByName.isNotEmpty
                                      ? b.referredByName[0].toUpperCase()
                                      : 'K'),
                              style: portalText(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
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
                                  b.referredByName,
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_outlined,
                                      size: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      !b.isCustomerReferral && b.orgName.isNotEmpty
                                          ? b.orgName
                                          : b.referredByPhone,
                                      style: portalText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF64748B),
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
                    const SizedBox(height: 16),

                    Text(
                      '₹ ${b.isCustomerReferral ? 'CUSTOMER' : 'DOCTOR'} WISE TOTAL AMOUNT RECEIVED',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFDBEAFE)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.change_history_rounded,
                                      size: 13,
                                      color: Color(0xFF2563EB),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'SERVICE',
                                      style: portalText(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF1D4ED8),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFBFDBFE),
                                        ),
                                      ),
                                      child: Text(
                                        '10%',
                                        style: portalText(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF2563EB),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  b.serviceReceived,
                                  style: portalText(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFDCFCE7)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.medication_outlined,
                                      size: 13,
                                      color: Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'PHARMACY',
                                      style: portalText(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF047857),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFA7F3D0),
                                        ),
                                      ),
                                      child: Text(
                                        '10%',
                                        style: portalText(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF059669),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  b.pharmacyReceived,
                                  style: portalText(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF5FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFF3E8FF)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.science_outlined,
                                      size: 13,
                                      color: Color(0xFF7E22CE),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'LAB',
                                      style: portalText(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF6B21A8),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFE9D5FF),
                                        ),
                                      ),
                                      child: Text(
                                        !b.isCustomerReferral
                                            ? b.payoutPercentage
                                            : '20%',
                                        style: portalText(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF7E22CE),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  b.labReceived,
                                  style: portalText(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF7E22CE),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFEF3C7)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.confirmation_number_outlined,
                                      size: 13,
                                      color: Color(0xFFD97706),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'FEES',
                                      style: portalText(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF92400E),
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFFDE68A),
                                        ),
                                      ),
                                      child: Text(
                                        '₹150',
                                        style: portalText(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFD97706),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  b.feesReceived,
                                  style: portalText(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFD97706),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFC7D2FE)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.military_tech_outlined,
                            size: 18,
                            color: Color(0xFF4F46E5),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'TOTAL ${b.isCustomerReferral ? 'CUSTOMER' : 'DOCTOR'} PAYABLE',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF3730A3),
                              letterSpacing: 0.3,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            b.totalPayableAll,
                            style: portalText(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF1E1B4B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFDCFCE7)),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Text(
                                  'ALREADY PAID',
                                  style: portalText(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF059669),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  b.alreadyPaid,
                                  style: portalText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFEE2E2)),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                Text(
                                  'REMAINING TO PAY',
                                  style: portalText(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  b.remainingToPay,
                                  style: portalText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'SELECTED BOOKING DETAILS',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          _modalRow('PID:', b.id),
                          _modalRow('Created At:', b.bookingDate),
                          _modalRow('Patient:', b.patientName),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Booking Type:',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: const Color(0xFFA7F3D0),
                                    ),
                                  ),
                                  child: Text(
                                    b.bookingType,
                                    style: portalText(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _modalRow('Appt. Date:', '18/11/26'),
                          _modalRow('Total Amount:', b.totalAmount),
                          _modalRow('Payout:', b.payoutPercentage),
                          _modalRow(
                            'To Pay:',
                            b.isTotalPayableZero && b.isFreeRevisit
                                ? 'Free Revisit · No payment needed'
                                : (b.isTotalPayableZero && b.isDiscountAdjusted
                                    ? '₹0 · Discount adjusted'
                                    : b.customerPayable),
                          ),
                          if (b.isFreeRevisit && b.freeRevisitTill.isNotEmpty)
                            _modalRow(
                              'Validity:',
                              'Active till ${b.freeRevisitTill}',
                            ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  b.isCustomerReferral
                                      ? 'Customer Payment:'
                                      : 'Doctor Payment:',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (b.payoutStatus == 'PAID' ||
                                            b.isNoPayable)
                                        ? const Color(0xFFECFDF5)
                                        : const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: (b.payoutStatus == 'PAID' ||
                                              b.isNoPayable)
                                          ? const Color(0xFFA7F3D0)
                                          : const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Text(
                                    b.isNoPayable
                                        ? 'NO PAYABLE'
                                        : b.payoutStatus,
                                    style: portalText(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: (b.payoutStatus == 'PAID' ||
                                              b.isNoPayable)
                                          ? const Color(0xFF059669)
                                          : const Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'SERVICE-WISE COMMISSION',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            color: const Color(0xFFF8FAFC),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'SERVICE',
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'CATEGORY',
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'PRICE',
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'RATE',
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'PAYABLE',
                                    textAlign: TextAlign.right,
                                    style: portalText(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    b.isCustomerReferral
                                        ? 'Doctor Consultation Fees'
                                        : 'Lab Services',
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: b.isCustomerReferral
                                            ? const Color(0xFFFFFBEB)
                                            : const Color(0xFFFAF5FF),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: b.isCustomerReferral
                                              ? const Color(0xFFFDE68A)
                                              : const Color(0xFFE9D5FF),
                                        ),
                                      ),
                                      child: Text(
                                        b.isCustomerReferral ? 'FEES' : 'LAB',
                                        style: portalText(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          color: b.isCustomerReferral
                                              ? const Color(0xFFD97706)
                                              : const Color(0xFF7E22CE),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    b.totalAmount,
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    b.isCustomerReferral
                                        ? '₹150'
                                        : b.payoutPercentage,
                                    style: portalText(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    b.customerPayable,
                                    textAlign: TextAlign.right,
                                    style: portalText(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF2563EB),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            color: const Color(0xFFEEF2FF),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Total ${b.isCustomerReferral ? 'Customer' : 'Doctor'} Payable',
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF3730A3),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  b.customerPayable,
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFF2563EB),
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
            ),

            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showUpdatePaymentSheet(b);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        backgroundColor: const Color(0xFFF8FAFC),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 15,
                        color: Color(0xFF2563EB),
                      ),
                      label: Text(
                        'Update Payment',
                        style: portalText(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 11,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Close',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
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

  String _paymentQrUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    if (path.isEmpty) return '';
    return path.startsWith('/')
        ? 'https://api.timelyhealth.in$path'
        : 'https://api.timelyhealth.in/$path';
  }

  Future<void> _downloadPaymentQr(String qrPath) async {
    final url = _paymentQrUrl(qrPath);
    if (url.isEmpty) {
      _snack('QR image not available');
      return;
    }
    try {
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      if (res.statusCode < 200 ||
          res.statusCode >= 300 ||
          res.bodyBytes.isEmpty) {
        _snack('Unable to download QR');
        return;
      }
      final name =
          'payment-qr-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await DownloadNotification.saveFileAndNotify(
        bytes: res.bodyBytes,
        fileName: name,
        mimeType: 'image/jpeg',
      );
      if (saved != null) {
        if (mounted) _snack('QR downloaded');
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(res.bodyBytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/jpeg', name: name)],
          subject: 'Payment QR',
        ),
      );
      if (mounted) _snack('QR ready to save/share');
    } catch (_) {
      if (mounted) _snack('Unable to download QR');
    }
  }

  String _apiPaymentType(String ui) {
    final v = ui.trim().toLowerCase();
    if (v.contains('wallet')) return 'wallet';
    if (v.contains('online') || v.contains('upi')) return 'online';
    return 'cash';
  }

  String _apiPaymentStatus(String ui) {
    final v = ui.trim().toLowerCase();
    if (v == 'paid') return 'Paid';
    if (v == 'partial') return 'Partial';
    return 'Due'; // Pending / Due
  }

  static const String _selectPaymentTypeLabel = 'Select Payment Type';
  static const String _selectPaymentStatusLabel = 'Select Payment Status';
  static const List<String> _paymentTypeOptions = [
    _selectPaymentTypeLabel,
    'Cash',
    'Online',
    'Wallet',
  ];
  static const List<String> _paymentStatusOptions = [
    _selectPaymentStatusLabel,
    'Pending',
    'Partial',
    'Paid',
  ];

  Future<void> _pickPaymentOption({
    required BuildContext sheetContext,
    required String title,
    required List<String> items,
    required String selected,
    required ValueChanged<String> onPicked,
  }) async {
    final picked = await PortalFilterPickers.showOptions(
      context: sheetContext,
      title: title,
      subtitle: 'Select an option',
      icon: Icons.tune_rounded,
      items: items,
      selected: selected,
    );
    if (picked != null) onPicked(picked);
  }

  Widget _buildPaymentDropdownField({
    required String label,
    required String value,
    required String placeholder,
    required bool hasError,
    required VoidCallback onTap,
  }) {
    final isPlaceholder = value == placeholder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 14,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasError
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: isPlaceholder
                              ? FontWeight.w500
                              : FontWeight.w600,
                          color: isPlaceholder
                              ? const Color(0xFF64748B)
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentHeaderMeta(OpCustomerBookingUi b) {
    final phone = b.referredByPhone.trim();
    final org = b.orgName.replaceAll(RegExp(r'\s+'), ' ').trim();
    final addr = b.address.replaceAll(RegExp(r'\s+'), ' ').trim();
    final showPhone = phone.isNotEmpty && phone != 'N/A';
    final showOrg = org.isNotEmpty;
    final showAddr =
        addr.isNotEmpty && addr.toLowerCase() != org.toLowerCase();

    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          b.referredByName,
          style: portalText(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF4F46E5),
          ),
        ),
        if (showPhone) _paymentMetaChip(Icons.phone_outlined, phone),
        if (showOrg) _paymentMetaChip(Icons.apartment_rounded, org),
        if (showAddr) _paymentMetaChip(Icons.location_on_outlined, addr),
      ],
    );
  }

  Widget _paymentMetaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: const Color(0xFF64748B)),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            text,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentStatusBanner(OpCustomerBookingUi b) {
    final isPaid = b.isSettled || b.payoutStatus == 'PAID';
    final isNoPayable = b.isNoPayable;
    final isPartial = !isPaid && !isNoPayable && b.payoutStatus == 'PARTIAL';
    final isGreen = isPaid || isNoPayable;
    final bg = isGreen
        ? const Color(0xFFECFDF5)
        : (isPartial ? const Color(0xFFFFFBEB) : const Color(0xFFFEF2F2));
    final border = isGreen
        ? const Color(0xFFA7F3D0)
        : (isPartial ? const Color(0xFFFDE68A) : const Color(0xFFFECACA));
    final accent = isGreen
        ? const Color(0xFF059669)
        : (isPartial ? const Color(0xFFD97706) : const Color(0xFFDC2626));
    final icon = isGreen
        ? Icons.verified_rounded
        : (isPartial ? Icons.timelapse_rounded : Icons.error_outline_rounded);
    final statusText = isPaid
        ? 'Payment Settled'
        : isNoPayable
            ? (b.isFreeRevisitZero
                ? 'Free Revisit · No Payable'
                : 'No Payable')
            : (isPartial ? 'Partial Payment' : 'Pending Payment');
    final rightLabel = isPaid
        ? (b.settledAt.isNotEmpty ? b.settledAt : 'Paid: ${b.alreadyPaid}')
        : isNoPayable
            ? (b.isFreeRevisit && b.freeRevisitTill.isNotEmpty
                ? 'Validity till ${b.freeRevisitTill}'
                : '₹0 Payable')
            : 'Remaining: ${b.remainingToPay}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 14, color: accent),
          ),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Text(
              rightLabel,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrPlaceholderBox({required bool isOnlineSelected}) {
    return CustomPaint(
      foregroundPainter: const OpDashedRRectPainter(
        color: Color(0xFFCBD5E1),
        radius: 12,
        strokeWidth: 1.3,
        dash: 5,
        gap: 4,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: isOnlineSelected
            ? Text(
                'Referral QR code is not available.',
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              )
            : Text.rich(
                TextSpan(
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: 'Select the Payment Type '),
                    TextSpan(
                      text: '"Online"',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0891B2),
                      ),
                    ),
                    const TextSpan(text: ' to view the referral QR code.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
      ),
    );
  }

  Widget _buildSummaryBreakdownRow({
    required String category,
    required String label,
    required String rateText,
    required String amountText,
    required String payableText,
  }) {
    final (bg, border, accent, icon) = switch (category) {
      'service' => (
          const Color(0xFFEFF6FF),
          const Color(0xFFBFDBFE),
          const Color(0xFF1D4ED8),
          Icons.design_services_outlined,
        ),
      'pharmacy' => (
          const Color(0xFFF0FDF4),
          const Color(0xFFBBF7D0),
          const Color(0xFF15803D),
          Icons.medication_outlined,
        ),
      'lab' => (
          const Color(0xFFFAF5FF),
          const Color(0xFFE9D5FF),
          const Color(0xFF7E22CE),
          Icons.science_outlined,
        ),
      _ => (
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFB45309),
          Icons.payments_outlined,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 13.5, color: accent),
          const SizedBox(width: 5),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  TextSpan(
                    text: '($rateText)',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$amountText → ',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent.withValues(alpha: 0.8),
                  ),
                ),
                TextSpan(
                  text: payableText,
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdatePaymentSummaryCard(OpCustomerBookingUi b) {
    final isCustomer = b.isCustomerReferral;
    final cardBg =
        isCustomer ? const Color(0xFFF3F6FF) : const Color(0xFFFAF5FF);
    final cardBorder =
        isCustomer ? const Color(0xFFC7D2FE) : const Color(0xFFE9D5FF);
    final labelColor =
        isCustomer ? const Color(0xFF4F46E5) : const Color(0xFF7E22CE);
    final amountColor =
        isCustomer ? const Color(0xFF4338CA) : const Color(0xFF7E22CE);
    final totalBg =
        isCustomer ? const Color(0xFFEEF2FF) : const Color(0xFFFAF5FF);
    final totalBorder =
        isCustomer ? const Color(0xFFC7D2FE) : const Color(0xFFE9D5FF);

    num n(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
    String trimNum(num v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);

    final raw = b.rawJson;
    final rows = <Widget>[];
    if (raw != null) {
      const specs = [
        (key: 'service', label: 'Service', altAmtKey: null),
        (key: 'pharmacy', label: 'Pharmacy', altAmtKey: 'medicineTotal'),
        (key: 'lab', label: 'Lab', altAmtKey: 'labTotal'),
        (key: 'fees', label: 'Fees', altAmtKey: null),
      ];
      for (final spec in specs) {
        final k = spec.key;
        final amt = n(
          raw['${k}Amount'] ??
              (spec.altAmtKey != null ? raw[spec.altAmtKey] : null),
        );
        final pay = n(raw['${k}Payable']);
        if (amt <= 0 && pay <= 0) continue;
        final gross = raw['${k}Gross'] != null ? n(raw['${k}Gross']) : amt;
        final disc = n(raw['${k}DiscountGiven']);
        final pctVal = trimNum(n(raw['${k}CommissionPct']));
        final pctType = (raw['${k}CommissionType'] ?? '%').toString();
        final rateText = pctType == '₹' ? '₹$pctVal' : '$pctVal%';
        final amountText =
            '₹${trimNum(gross)}${disc > 0 ? ' − ₹${trimNum(disc)} disc' : ''}';
        rows.add(
          _buildSummaryBreakdownRow(
            category: k,
            label: spec.label,
            rateText: rateText,
            amountText: amountText,
            payableText: '₹${trimNum(pay)}',
          ),
        );
      }
    }

    final breakdownLines = b.breakdownText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PATIENT',
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: labelColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      b.patientName,
                      style: portalText(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isCustomer ? 'CUSTOMER PAYABLE' : 'DOCTOR PAYABLE',
                    style: portalText(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: labelColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    b.customerPayable,
                    style: portalText(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: amountColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                if (rows.isNotEmpty)
                  for (final row in rows) ...[
                    row,
                    const SizedBox(height: 6),
                  ]
                else if (breakdownLines.isNotEmpty)
                  for (final line in breakdownLines) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Text(
                        line,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ]
                else if (b.serviceAmount.isNotEmpty) ...[
                  _buildSummaryBreakdownRow(
                    category: 'service',
                    label: 'Service',
                    rateText: b.payoutPercentage,
                    amountText: b.serviceAmount,
                    payableText: b.serviceReceived,
                  ),
                  const SizedBox(height: 6),
                ],
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: totalBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: totalBorder),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'TOTAL:',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: amountColor,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        b.customerPayable,
                        style: portalText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: amountColor,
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
    );
  }

  void _showUpdatePaymentSheet(OpCustomerBookingUi b) {
    final remainingRaw =
        b.remainingToPay.replaceAll('₹', '').replaceAll(',', '').trim();
    final payAmountController = TextEditingController(
      text: remainingRaw.isEmpty || remainingRaw == '0'
          ? b.customerPayable.replaceAll('₹', '').replaceAll(',', '').trim()
          : remainingRaw,
    );
    String selectedPayType = _selectPaymentTypeLabel;
    String selectedPayStatus = _selectPaymentStatusLabel;
    String? validationError;
    bool isSubmitting = false;
    final qrPath = b.paymentQrImage.trim();
    final qrUrl = _paymentQrUrl(qrPath);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isOnlineSelected = selectedPayType == 'Online';
          final showQr = isOnlineSelected && qrUrl.isNotEmpty;
          final viewInsets = MediaQuery.viewInsetsOf(ctx);
          final maxH = MediaQuery.sizeOf(ctx).height * 0.88 -
              viewInsets.bottom;

          return AnimatedPadding(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: viewInsets.bottom),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                constraints: BoxConstraints(
                  maxHeight: maxH.clamp(320.0, 900.0),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 25,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4F46E5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.payments_outlined,
                              size: 22,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Update Payment',
                                  style: portalText(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                _buildPaymentHeaderMeta(b),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            color: const Color(0xFF94A3B8),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F5F9),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildUpdatePaymentSummaryCard(b),
                            const SizedBox(height: 12),
                            _buildPaymentStatusBanner(b),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 10,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        height: 14,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              'PAYMENT NEED TO PAY (₹)',
                                              style: portalText(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        alignment: Alignment.centerLeft,
                                        child: TextField(
                                          controller: payAmountController,
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) =>
                                              setSheetState(() {}),
                                          style: portalText(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF0F172A),
                                          ),
                                          decoration: const InputDecoration(
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Pending: ${b.remainingToPay}',
                                        style: portalText(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  flex: 11,
                                  child: _buildPaymentDropdownField(
                                    label: 'PAYMENT TYPE',
                                    value: selectedPayType,
                                    placeholder: _selectPaymentTypeLabel,
                                    hasError: validationError != null &&
                                        selectedPayType ==
                                            _selectPaymentTypeLabel,
                                    onTap: () => _pickPaymentOption(
                                      sheetContext: ctx,
                                      title: _selectPaymentTypeLabel,
                                      items: _paymentTypeOptions,
                                      selected: selectedPayType,
                                      onPicked: (v) => setSheetState(() {
                                        selectedPayType = v;
                                        validationError = null;
                                      }),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  flex: 11,
                                  child: _buildPaymentDropdownField(
                                    label: 'PAYMENT STATUS',
                                    value: selectedPayStatus,
                                    placeholder: _selectPaymentStatusLabel,
                                    hasError: validationError != null &&
                                        selectedPayStatus ==
                                            _selectPaymentStatusLabel,
                                    onTap: () => _pickPaymentOption(
                                      sheetContext: ctx,
                                      title: _selectPaymentStatusLabel,
                                      items: _paymentStatusOptions,
                                      selected: selectedPayStatus,
                                      onPicked: (v) => setSheetState(() {
                                        selectedPayStatus = v;
                                        validationError = null;
                                      }),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        const SizedBox(height: 14),
                        if (showQr) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F9FF),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF93C5FD),
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 16,
                                      color: Color(0xFF1D4ED8),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'SCAN TO PAY ONLINE',
                                      style: portalText(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF1D4ED8),
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          qrUrl,
                                          height: 180,
                                          width: 180,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const SizedBox(
                                            height: 120,
                                            child: Center(
                                              child: Icon(
                                                Icons.broken_image_outlined,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        b.referredByName,
                                        textAlign: TextAlign.center,
                                        style: portalText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () => _downloadPaymentQr(qrPath),
                                  child: Container(
                                    height: 38,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFBFDBFE),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.download_rounded,
                                          size: 16,
                                          color: Color(0xFF2563EB),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Download QR',
                                          style: portalText(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF2563EB),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          _buildQrPlaceholderBox(
                            isOnlineSelected: isOnlineSelected,
                          ),
                        ],
                        if (validationError != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 15,
                                color: Color(0xFFDC2626),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  validationError!,
                                  style: portalText(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                          ],
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F5F9),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (selectedPayType ==
                                        _selectPaymentTypeLabel) {
                                      setSheetState(
                                        () => validationError =
                                            'Please select Payment Type',
                                      );
                                      return;
                                    }
                                    if (selectedPayStatus ==
                                        _selectPaymentStatusLabel) {
                                      setSheetState(
                                        () => validationError =
                                            'Please select Payment Status',
                                      );
                                      return;
                                    }
                                    final amtText =
                                        payAmountController.text.trim();
                                    final amt = num.tryParse(amtText) ?? 0;
                                    final bookingId = b.apiBookingId.isNotEmpty
                                        ? b.apiBookingId
                                        : b.id;
                                    final status =
                                        _apiPaymentStatus(selectedPayStatus);
                                    final type =
                                        _apiPaymentType(selectedPayType);
                                    setSheetState(() {
                                      validationError = null;
                                      isSubmitting = true;
                                    });
                                    try {
                                      if (b.isCustomerReferral) {
                                        await _remote.updateCustomerPayment(
                                          bookingId: bookingId,
                                          customerPaymentStatus: status,
                                          customerReferralPaidAmount: amt,
                                          paymentType: type,
                                        );
                                      } else {
                                        await _remote.updateDoctorPayment(
                                          bookingId: bookingId,
                                          doctorPaymentStatus: status,
                                          doctorReferralPaidAmount: amt,
                                          paymentType: type,
                                        );
                                      }
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      _snack(
                                        'Payment of ₹$amtText saved successfully',
                                      );
                                      await _loadBookings(showLoading: false);
                                    } catch (_) {
                                      if (ctx.mounted) {
                                        setSheetState(
                                          () => isSubmitting = false,
                                        );
                                      }
                                      _snack('Unable to update payment');
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF26204A),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: isSubmitting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 16),
                            label: Text(
                              isSubmitting ? 'Saving...' : 'Save Payment',
                              style: portalText(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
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
    );
  }

  Widget _modalRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: portalText(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isCustomer = _selectedTab == 0;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFF26204A).withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              isCustomer
                  ? Icons.event_busy_rounded
                  : Icons.calendar_month_outlined,
              size: 30,
              color: const Color(0xFF26204A),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No customer bookings found',
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isCustomer
                ? 'No customer customer bookings for the selected filters.\nTry another date range or clear search.'
                : 'No doctor customer bookings for the selected filters.\nTry another date range or clear search.',
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerBookingsShimmer extends StatelessWidget {
  const _CustomerBookingsShimmer();

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      baseColor: Color(0xFFD8DBE4),
      highlightColor: Color(0xFFF4F5F8),
      child: Column(
        children: [
          _CustomerBookingShimmerCard(),
          SizedBox(height: 12),
          _CustomerBookingShimmerCard(),
          SizedBox(height: 12),
          _CustomerBookingShimmerCard(),
        ],
      ),
    );
  }
}

class _CustomerBookingShimmerCard extends StatelessWidget {
  const _CustomerBookingShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerBox(width: 42, height: 42, radius: 12),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 140, height: 14),
                    SizedBox(height: 8),
                    ShimmerBox(width: 100, height: 10),
                  ],
                ),
              ),
              ShimmerBox(width: 56, height: 22, radius: 20),
            ],
          ),
          SizedBox(height: 12),
          ShimmerBox(width: double.infinity, height: 56, radius: 10),
          SizedBox(height: 10),
          ShimmerBox(width: double.infinity, height: 40, radius: 10),
        ],
      ),
    );
  }
}
