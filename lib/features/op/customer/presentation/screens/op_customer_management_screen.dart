import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:timelay_health/core/theme/portal_colors.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/op/customer/data/datasources/op_customer_remote_datasource.dart';
import 'package:timelay_health/features/op/customer/data/models/op_customer_contacts_response.dart';
import 'package:timelay_health/features/op/customer/presentation/models/op_customer_ui.dart';
import 'package:timelay_health/features/op/customer/presentation/utils/op_customer_export.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';
import 'package:timelay_health/features/op/dashboard/presentation/screens/op_shell_navigator.dart';
import 'package:timelay_health/features/op/customer/presentation/screens/op_customer_booking_screen.dart';
import 'package:timelay_health/features/op/customer/presentation/widgets/op_payment_qr_upload_field.dart';

class OpCustomerManagementScreen extends StatefulWidget {
  const OpCustomerManagementScreen({super.key});

  @override
  State<OpCustomerManagementScreen> createState() =>
      _OpCustomerManagementScreenState();
}

class _OpCustomerManagementScreenState
    extends State<OpCustomerManagementScreen> {
  int _selectedTab = 0; // 0: Customers, 1: Doctors
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _statusFilter = 'Active'; // Active, Inactive
  String _monthFilter = 'All Months';
  late List<OpManagedCustomerUi> _customers;
  late List<OpManagedDoctorUi> _doctors;
  final OpCustomerRemoteDataSource _remoteDataSource =
      OpCustomerRemoteDataSource();
  OpCustomerContactStats _customerStats = const OpCustomerContactStats();
  OpCustomerContactStats _doctorStats = const OpCustomerContactStats();
  Timer? _searchDebounce;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  final Set<String> _updatingStatusIds = <String>{};
  int _requestId = 0;
  int _customerPage = 1;
  int _doctorPage = 1;
  int _customerTotal = 0;
  int _doctorTotal = 0;

  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _customers = List.of(OpCustomerMgmtData.demoCustomers);
    _doctors = List.of(OpCustomerMgmtData.demoDoctors);
    _scrollController.addListener(_onScroll);
    _loadReferrals();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  bool get _hasMoreReferrals {
    final count = _selectedTab == 0 ? _customers.length : _doctors.length;
    final total = _selectedTab == 0 ? _customerTotal : _doctorTotal;
    return total > count;
  }

  void _onScroll() {
    if (!_scrollController.hasClients || !_hasMoreReferrals || _isLoadingMore) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadReferrals(loadMore: true, showLoading: false);
    }
  }

  Future<void> _loadReferrals({
    bool showLoading = true,
    bool loadMore = false,
  }) async {
    if (loadMore && (!_hasMoreReferrals || _isLoadingMore)) return;
    final requestId = ++_requestId;
    final isCustomer = _selectedTab == 0;
    final type = isCustomer ? 'customer' : 'doctor';
    final page = loadMore ? (isCustomer ? _customerPage : _doctorPage) + 1 : 1;
    if (mounted) {
      setState(() {
        if (loadMore) {
          _isLoadingMore = true;
        } else if (showLoading) {
          _isLoading = true;
        }
      });
    }

    try {
      final response = await _remoteDataSource.getReferralContacts(
        type: type,
        page: page,
        limit: _pageSize,
        search: _searchController.text.trim(),
        status: _statusFilter.toLowerCase(),
        month: _apiMonth,
      );
      if (!mounted || requestId != _requestId) return;

      setState(() {
        if (type == 'customer') {
          final fetchedCustomers = response.contacts
              .map((contact) => OpManagedCustomerUi.fromJson(contact.json))
              .toList();
          _customers = loadMore
              ? [..._customers, ...fetchedCustomers]
              : fetchedCustomers;
          _customerStats = response.stats;
          _customerPage = page;
          _customerTotal = response.total;
        } else {
          final fetchedDoctors = response.contacts
              .map((contact) => OpManagedDoctorUi.fromJson(contact.json))
              .toList();
          _doctors = loadMore
              ? [..._doctors, ...fetchedDoctors]
              : fetchedDoctors;
          _doctorStats = response.stats;
          _doctorPage = page;
          _doctorTotal = response.total;
        }
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (mounted && requestId == _requestId) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
        _snack('Unable to refresh customer contacts');
      }
    }
  }

  String get _apiMonth {
    if (_monthFilter == 'All Months') return '';
    final parts = _monthFilter.split(' ');
    if (parts.length != 2) return '';
    const monthNumbers = {
      'Jan': '01',
      'Feb': '02',
      'Mar': '03',
      'Apr': '04',
      'May': '05',
      'Jun': '06',
      'Jul': '07',
      'Aug': '08',
      'Sep': '09',
      'Oct': '10',
      'Nov': '11',
      'Dec': '12',
    };
    final month = monthNumbers[parts.first];
    return month == null ? '' : '${parts.last}-$month';
  }

  void _selectTab(int tab) {
    if (_selectedTab == tab) return;
    setState(() => _selectedTab = tab);
    _loadReferrals();
  }

  Future<List<OpManagedCustomerUi>> _fetchAllCustomersForExport() async {
    final local = _filteredCustomers;
    try {
      final response = await _remoteDataSource.getReferralContacts(
        type: 'customer',
        page: 1,
        limit: 1000,
        search: _searchController.text.trim(),
        status: _statusFilter.toLowerCase(),
        month: _apiMonth,
      );
      if (response.contacts.isNotEmpty) {
        final apiCustomers = response.contacts
            .map((c) => OpManagedCustomerUi.fromJson(c.json))
            .where((c) => _matchesMonth(c.onboardDate))
            .toList();
        if (apiCustomers.isNotEmpty) return apiCustomers;
      }
    } catch (_) {}
    return local;
  }

  Future<List<OpManagedDoctorUi>> _fetchAllDoctorsForExport() async {
    final local = _filteredDoctors;
    try {
      final response = await _remoteDataSource.getReferralContacts(
        type: 'doctor',
        page: 1,
        limit: 1000,
        search: _searchController.text.trim(),
        status: _statusFilter.toLowerCase(),
        month: _apiMonth,
      );
      if (response.contacts.isNotEmpty) {
        final apiDoctors = response.contacts
            .map((c) => OpManagedDoctorUi.fromJson(c.json))
            .where((d) => _matchesMonth(d.onboardDate))
            .toList();
        if (apiDoctors.isNotEmpty) return apiDoctors;
      }
    } catch (_) {}
    return local;
  }

  Future<void> _exportReferrals() async {
    final isCustomerTab = _selectedTab == 0;
    final currentRows = isCustomerTab ? _filteredCustomers : _filteredDoctors;
    if (currentRows.isEmpty) {
      _snack(
        isCustomerTab
            ? 'No customer records to export'
            : 'No doctor records to export',
      );
      return;
    }

    final action = await OpCsvDelivery.showActionSheet(
      context: context,
      title: isCustomerTab
          ? 'Export Customers CSV'
          : 'Export Doctors CSV',
      subtitle: isCustomerTab
          ? 'Download or share customer records CSV file'
          : 'Download or share doctor records CSV file',
    );
    if (action == null || !mounted) return;

    try {
      String? path;
      if (isCustomerTab) {
        final records = await _fetchAllCustomersForExport();
        if (!mounted) return;
        path = await OpCustomerExport.exportCustomers(
          customers: records,
          action: action,
        );
      } else {
        final records = await _fetchAllDoctorsForExport();
        if (!mounted) return;
        path = await OpCustomerExport.exportDoctors(
          doctors: records,
          action: action,
        );
      }

      if (!mounted) return;
      if (action == OpCsvAction.share) {
        _snack(
          isCustomerTab
              ? 'Customer CSV shared'
              : 'Doctor CSV shared',
        );
      } else {
        _snack(
          path == null || path.isEmpty
              ? (isCustomerTab
                  ? 'Customer CSV downloaded'
                  : 'Doctor CSV downloaded')
              : 'Saved: ${path.split('/').last}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to export: $e');
    }
  }

  void _applyStatusFilter(String status) {
    if (_statusFilter == status) return;
    setState(() => _statusFilter = status);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _loadReferrals();
  }

  bool _matchesMonth(String onboardDate) {
    if (_monthFilter == 'All Months') return true;
    final parts = _monthFilter.split(' ');
    if (parts.length < 2) return true;
    final month = parts[0].toLowerCase();
    final year = parts[1];
    final d = onboardDate.toLowerCase();
    final mKey = (month == 'sep' || month == 'sept') ? 'sep' : month;
    return d.contains(mKey) && d.contains(year);
  }

  List<OpManagedCustomerUi> get _filteredCustomers {
    final query = _searchController.text.trim().toLowerCase();
    return _customers.where((c) {
      if (!_matchesMonth(c.onboardDate)) return false;
      if (query.isNotEmpty) {
        final matchesName = c.name.toLowerCase().contains(query);
        final matchesPhone = c.phone.toLowerCase().contains(query);
        final matchesOrg = c.organization.toLowerCase().contains(query);
        return matchesName || matchesPhone || matchesOrg;
      }
      return true;
    }).toList();
  }

  List<OpManagedDoctorUi> get _filteredDoctors {
    final query = _searchController.text.trim().toLowerCase();
    return _doctors.where((d) {
      if (!_matchesMonth(d.onboardDate)) return false;
      if (query.isNotEmpty) {
        final matchesName = d.name.toLowerCase().contains(query);
        final matchesPhone = d.phone.toLowerCase().contains(query);
        final matchesClinic = d.clinic.toLowerCase().contains(query);
        return matchesName || matchesPhone || matchesClinic;
      }
      return true;
    }).toList();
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

  Future<void> _toggleCustomerStatus(
    OpManagedCustomerUi customer,
    bool isActive,
  ) async {
    if (_updatingStatusIds.contains(customer.id)) return;
    final previousStatus = customer.isActive;
    setState(() {
      _updatingStatusIds.add(customer.id);
      final index = _customers.indexWhere((item) => item.id == customer.id);
      if (index != -1) {
        _customers[index] = customer.copyWith(isActive: isActive);
      }
    });

    try {
      await _remoteDataSource.updateReferralContactStatus(
        referralContactId: customer.id,
        status: isActive ? 'active' : 'inactive',
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          final index = _customers.indexWhere((item) => item.id == customer.id);
          if (index != -1) {
            _customers[index] = customer.copyWith(isActive: previousStatus);
          }
        });
        _snack('Unable to update customer status');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingStatusIds.remove(customer.id));
      }
    }
  }

  Future<void> _toggleDoctorStatus(
    OpManagedDoctorUi doctor,
    bool isActive,
  ) async {
    if (_updatingStatusIds.contains(doctor.id)) return;
    final previousStatus = doctor.isActive;
    setState(() {
      _updatingStatusIds.add(doctor.id);
      final index = _doctors.indexWhere((item) => item.id == doctor.id);
      if (index != -1) {
        _doctors[index] = doctor.copyWith(isActive: isActive);
      }
    });

    try {
      await _remoteDataSource.updateReferralContactStatus(
        referralContactId: doctor.id,
        status: isActive ? 'active' : 'inactive',
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          final index = _doctors.indexWhere((item) => item.id == doctor.id);
          if (index != -1) {
            _doctors[index] = doctor.copyWith(isActive: previousStatus);
          }
        });
        _snack('Unable to update doctor status');
      }
    } finally {
      if (mounted) {
        setState(() => _updatingStatusIds.remove(doctor.id));
      }
    }
  }

  String _paymentQrUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return 'https://api.timelyhealth.in$path';
  }

  void _showPaymentQr(String paymentQrImage) {
    if (paymentQrImage.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final screenSize = MediaQuery.sizeOf(ctx);
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 34,
          ),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SizedBox(
            width: screenSize.width - 36,
            height: screenSize.height * 0.72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment QR',
                              style: portalText(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Scan payment code',
                              style: portalText(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                        color: const Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: screenSize.width * 0.72,
                            maxHeight: screenSize.height * 0.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                _paymentQrUrl(paymentQrImage),
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      );
                                    },
                                errorBuilder: (_, error, stackTrace) =>
                                    const Center(
                                      child: Icon(
                                        Icons.qr_code_scanner_rounded,
                                        size: 72,
                                        color: Colors.white,
                                      ),
                                    ),
                              ),
                              IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      width: 3,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: ColoredBox(
                                  color: Color(0xB30F172A),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.qr_code_scanner_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'PAYMENT QR',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
          ),
        );
      },
    );
  }

  // Kept for future customer-referral creation; no customer add action is exposed.
  // ignore: unused_element
  String _commissionNumber(String raw) {
    final cleaned = raw.trim().replaceAll('%', '').replaceAll('₹', '').trim();
    if (cleaned.isEmpty) return '0';
    return num.tryParse(cleaned)?.toString() ?? '0';
  }

  String _commissionType(String raw, {String fallback = '%'}) {
    final t = raw.trim();
    if (t.contains('%')) return '%';
    if (t.contains('₹') || t.toLowerCase().contains('rs')) return '₹';
    return fallback;
  }

  String _apiOnboardDate(String display) {
    if (display == 'dd/mm/yyyy' || display.trim().isEmpty) {
      final now = DateTime.now();
      return '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
    }
    final parts = display.trim().split(RegExp(r'\s+'));
    if (parts.length != 3) return _apiOnboardDate('dd/mm/yyyy');
    const months = {
      'Jan': '01',
      'Feb': '02',
      'Mar': '03',
      'Apr': '04',
      'May': '05',
      'Jun': '06',
      'Jul': '07',
      'Aug': '08',
      'Sep': '09',
      'Oct': '10',
      'Nov': '11',
      'Dec': '12',
    };
    final month = months[parts[1]];
    final day = int.tryParse(parts[0])?.toString().padLeft(2, '0');
    final year = parts[2];
    if (month == null || day == null) return _apiOnboardDate('dd/mm/yyyy');
    return '$year-$month-$day';
  }

  Widget _buildSheetPrimaryButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    required List<Color> colors,
    bool loading = false,
  }) {
    return GestureDetector(
      onTap: loading ? null : onPressed,
      child: Container(
        height: 50,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: loading
                ? colors.map((c) => c.withValues(alpha: 0.55)).toList()
                : colors,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.last.withValues(alpha: 0.28),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            else
              Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: portalText(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCustomerSheet() {
    final nameCtrl = TextEditingController();
    final orgCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final specFeesCtrl = TextEditingController();
    final specLabCtrl = TextEditingController();
    final specPharmCtrl = TextEditingController();
    final serviceCtrl = TextEditingController();
    final pharmacyCtrl = TextEditingController();
    final labCtrl = TextEditingController();
    final feesCtrl = TextEditingController();
    Uint8List? paymentQrBytes;
    String onboardDateStr = 'dd/mm/yyyy';
    String statusValue = 'active';
    bool isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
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
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF26204A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_add_alt_1_rounded,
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
                            'Add Customer',
                            style: portalText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Fill in the customer details below',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BASIC INFORMATION',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'CUSTOMER NAME *',
                        controller: nameCtrl,
                        icon: Icons.person_outline_rounded,
                        hint: 'John Doe',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ORGANISATION NAME',
                        controller: orgCtrl,
                        icon: Icons.apartment_rounded,
                        hint: 'Organisation',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'PHONE NUMBER *',
                        controller: phoneCtrl,
                        icon: Icons.phone_outlined,
                        hint: '+91 9876543210',
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ADDRESS',
                        controller: locCtrl,
                        icon: Icons.location_on_outlined,
                        hint: "Customer's address",
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 16,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SPECIAL OFFERS (DISCOUNT)',
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFB45309),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'FEES',
                                    controller: specFeesCtrl,
                                    icon: Icons.confirmation_number_outlined,
                                    iconColor: const Color(0xFFEA580C),
                                    hint: '0',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'LAB',
                                    controller: specLabCtrl,
                                    icon: Icons.science_outlined,
                                    iconColor: const Color(0xFF7C3AED),
                                    hint: '0',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'PHARMACY',
                                    controller: specPharmCtrl,
                                    icon: Icons.local_pharmacy_outlined,
                                    iconColor: const Color(0xFF059669),
                                    hint: '0',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'SERVICE',
                              controller: serviceCtrl,
                              icon: Icons.design_services_outlined,
                              iconColor: const Color(0xFF2563EB),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'PHARMACY',
                              controller: pharmacyCtrl,
                              icon: Icons.local_pharmacy_outlined,
                              iconColor: const Color(0xFF059669),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'LAB',
                              controller: labCtrl,
                              icon: Icons.science_outlined,
                              iconColor: const Color(0xFF7C3AED),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'FEES',
                              controller: feesCtrl,
                              icon: Icons.confirmation_number_outlined,
                              iconColor: const Color(0xFFEA580C),
                              hint: '0',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'ADDITIONAL DETAILS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ONBOARD DATE',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      final months = [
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
                                      setModalState(() {
                                        onboardDateStr =
                                            '${picked.day.toString().padLeft(2, '0')} ${months[picked.month - 1]} ${picked.year}';
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            onboardDateStr,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  onboardDateStr == 'dd/mm/yyyy'
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: Color(0xFF64748B),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'STATUS',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: statusValue,
                                      isExpanded: true,
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: Color(0xFF64748B),
                                      ),
                                      style: portalText(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF0F172A),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'active',
                                          child: Text('active'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'inactive',
                                          child: Text('inactive'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(
                                            () => statusValue = val,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      OpPaymentQrUploadField(
                        imageBytes: paymentQrBytes,
                        isCustomer: true,
                        onChanged: (bytes) {
                          setModalState(() => paymentQrBytes = bytes);
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: _buildSheetPrimaryButton(
                  label: isSubmitting ? 'Saving Customer...' : 'Add Customer',
                  icon: Icons.person_add_alt_1_rounded,
                  loading: isSubmitting,
                  colors: PortalColors.brandGradient,
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      _snack('Please enter Customer Name');
                      return;
                    }
                    final phone = phoneCtrl.text.trim();
                    if (phone.isEmpty) {
                      _snack('Please enter Phone Number');
                      return;
                    }
                    final apiDate = _apiOnboardDate(onboardDateStr);
                    setModalState(() => isSubmitting = true);
                    try {
                      await _remoteDataSource.addReferralContact(
                        fields: {
                          'referralType': 'customer',
                          'customerName': name,
                          'customerPhone': phone,
                          'customerAddress': locCtrl.text.trim(),
                          'customerOrganization': orgCtrl.text.trim(),
                          'serviceCommission':
                              _commissionNumber(serviceCtrl.text),
                          'serviceCommissionType': '%',
                          'pharmacyCommission':
                              _commissionNumber(pharmacyCtrl.text),
                          'pharmacyCommissionType': '%',
                          'labCommission': _commissionNumber(labCtrl.text),
                          'labCommissionType': '%',
                          'feesCommission': _commissionNumber(feesCtrl.text),
                          'feesCommissionType': _commissionType(
                            feesCtrl.text,
                            fallback: '₹',
                          ),
                          'discountFees':
                              _commissionNumber(specFeesCtrl.text),
                          'discountFeesType': '%',
                          'discountLab': _commissionNumber(specLabCtrl.text),
                          'discountLabType': '%',
                          'discountPharmacy':
                              _commissionNumber(specPharmCtrl.text),
                          'discountPharmacyType': '%',
                          'onboardDate': apiDate,
                          'referralDate': apiDate,
                          'status': statusValue,
                        },
                        paymentQrBytes: paymentQrBytes,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _snack('Customer "$name" added successfully');
                      await _loadReferrals(showLoading: false);
                    } catch (_) {
                      if (ctx.mounted) {
                        setModalState(() => isSubmitting = false);
                      }
                      _snack('Unable to add customer');
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatusFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Status Filter',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                for (final s in ['Active', 'Inactive'])
                  ListTile(
                    title: Text(
                      s,
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _statusFilter == s
                            ? const Color(0xFF26204A)
                            : const Color(0xFF475569),
                      ),
                    ),
                    trailing: _statusFilter == s
                        ? const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF26204A),
                          )
                        : null,
                    onTap: () {
                      _applyStatusFilter(s);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCustomerDetail(OpManagedCustomerUi customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.share_rounded,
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
                            'Customer Details',
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${customer.id.length > 8 ? customer.id : '6af7e2220983f737bb8bf4bd'}',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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

              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: customer.avatarColor,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              customer.name.isNotEmpty
                                  ? customer.name[0].toUpperCase()
                                  : 'C',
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
                                  customer.name,
                                  style: portalText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  customer.phone,
                                  style: portalText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'ADDRESS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        customer.location,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _detailFeeBox(
                              'Service',
                              customer.serviceRate,
                              const Color(0xFFEFF6FF),
                              const Color(0xFFBFDBFE),
                              const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Pharmacy',
                              customer.pharmacyRate,
                              const Color(0xFFECFDF5),
                              const Color(0xFFA7F3D0),
                              const Color(0xFF059669),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Lab',
                              customer.labRate,
                              const Color(0xFFF5F3FF),
                              const Color(0xFFDDD6FE),
                              const Color(0xFF7C3AED),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Fees',
                              customer.fees,
                              const Color(0xFFFFF7ED),
                              const Color(0xFFFED7AA),
                              const Color(0xFFEA580C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'OP METRICS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE0E7FF),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'OP Count',
                                    style: portalText(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF4F46E5),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${customer.opCount}',
                                    style: portalText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF312E81),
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
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFD1FAE5),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Revenue',
                                    style: portalText(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF059669),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    customer.revenue,
                                    style: portalText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF065F46),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildDetailPaymentQrCard(
                        hasPaymentQr: customer.hasPaymentQr,
                        paymentQrImage: customer.paymentQrImage,
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'ONBOARD DATE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        customer.onboardDate,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _snack('Printing details for ${customer.name}...');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.print_outlined,
                              size: 16,
                              color: Color(0xFF334155),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Print',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        _showEditCustomerSheet(customer);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFC7D2FE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: Color(0xFF4F46E5),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF4F46E5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Close',
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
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

  Widget _detailFeeBox(
    String title,
    String val,
    Color bg,
    Color border,
    Color textCol,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: portalText(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textCol,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            val,
            style: portalText(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }

  // Retained for a future privileged customer-management flow.
  // ignore: unused_element
  void _showEditCustomerSheet(OpManagedCustomerUi customer) {
    final nameCtrl = TextEditingController(text: customer.name);
    final orgCtrl = TextEditingController(
      text: customer.organization == 'N/A' ? '' : customer.organization,
    );
    final phoneCtrl = TextEditingController(text: customer.phone);
    final locCtrl = TextEditingController(
      text: customer.location == 'N/A' ? '' : customer.location,
    );
    final specFeesCtrl = TextEditingController(text: customer.specialFees);
    final specLabCtrl = TextEditingController(text: customer.specialLab);
    final specPharmCtrl = TextEditingController(text: customer.specialPharmacy);
    final serviceCtrl = TextEditingController(
      text: customer.serviceRate.replaceAll('%', '').trim(),
    );
    final pharmacyCtrl = TextEditingController(
      text: customer.pharmacyRate.replaceAll('%', '').trim(),
    );
    final labCtrl = TextEditingController(
      text: customer.labRate.replaceAll('%', '').trim(),
    );
    final feesCtrl = TextEditingController(
      text: customer.fees.replaceAll('%', '').replaceAll('₹', '').trim(),
    );
    String editDate = customer.onboardDate;
    bool editIsActive = customer.isActive;
    Uint8List? paymentQrBytes;
    bool isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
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
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF26204A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_add_alt_1_rounded,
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
                            'Edit Customer',
                            style: portalText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Fill in the customer details below',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BASIC INFORMATION',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'CUSTOMER NAME *',
                        controller: nameCtrl,
                        icon: Icons.person_outline_rounded,
                        hint: 'Enter full name',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ORGANISATION NAME',
                        controller: orgCtrl,
                        icon: Icons.account_balance_rounded,
                        hint: 'Enter organization',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'PHONE NUMBER *',
                        controller: phoneCtrl,
                        icon: Icons.phone_outlined,
                        hint: '10-digit mobile number',
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ADDRESS',
                        controller: locCtrl,
                        icon: Icons.location_on_outlined,
                        hint: 'Enter address',
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 16,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SPECIAL OFFERS (DISCOUNT)',
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFB45309),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'FEES',
                                    controller: specFeesCtrl,
                                    icon: Icons.confirmation_number_outlined,
                                    iconColor: const Color(0xFFEA580C),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'LAB',
                                    controller: specLabCtrl,
                                    icon: Icons.science_outlined,
                                    iconColor: const Color(0xFF7C3AED),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'PHARMACY',
                                    controller: specPharmCtrl,
                                    icon: Icons.local_pharmacy_outlined,
                                    iconColor: const Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'SERVICE',
                              controller: serviceCtrl,
                              icon: Icons.design_services_outlined,
                              iconColor: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'PHARMACY',
                              controller: pharmacyCtrl,
                              icon: Icons.local_pharmacy_outlined,
                              iconColor: const Color(0xFF059669),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'LAB',
                              controller: labCtrl,
                              icon: Icons.science_outlined,
                              iconColor: const Color(0xFF7C3AED),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'FEES',
                              controller: feesCtrl,
                              icon: Icons.confirmation_number_outlined,
                              iconColor: const Color(0xFFEA580C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'ADDITIONAL DETAILS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ONBOARD DATE',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      final months = [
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
                                      setModalState(() {
                                        editDate =
                                            '${picked.day.toString().padLeft(2, '0')} ${months[picked.month - 1]} ${picked.year}';
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: Color(0xFF64748B),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            editDate,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0F172A),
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'STATUS',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () {
                                    setModalState(() {
                                      editIsActive = !editIsActive;
                                    });
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: editIsActive
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: editIsActive
                                            ? const Color(0xFFD1FAE5)
                                            : const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: editIsActive
                                                ? const Color(0xFF10B981)
                                                : const Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            editIsActive
                                                ? 'Active'
                                                : 'Inactive',
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: editIsActive
                                                  ? const Color(0xFF059669)
                                                  : const Color(0xFFDC2626),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.swap_horiz_rounded,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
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
                      const SizedBox(height: 14),
                      OpPaymentQrUploadField(
                        imageBytes: paymentQrBytes,
                        isCustomer: true,
                        existingImageUrl: customer.paymentQrImage.isEmpty
                            ? null
                            : _paymentQrUrl(customer.paymentQrImage),
                        onChanged: (bytes) {
                          setModalState(() => paymentQrBytes = bytes);
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: _buildSheetPrimaryButton(
                  label: isSubmitting
                      ? 'Updating Customer...'
                      : 'Update Customer',
                  icon: Icons.check_circle_rounded,
                  loading: isSubmitting,
                  colors: PortalColors.brandGradient,
                  onPressed: () async {
                    final updatedName = nameCtrl.text.trim();
                    if (updatedName.isEmpty) {
                      _snack('Please enter Customer Name');
                      return;
                    }
                    final apiDate = _apiOnboardDate(editDate);
                    setModalState(() => isSubmitting = true);
                    try {
                      await _remoteDataSource.updateReferralContact(
                        referralContactId: customer.id,
                        fields: {
                          'referralType': 'customer',
                          'customerName': updatedName,
                          'customerPhone': phoneCtrl.text.trim(),
                          'customerAddress': locCtrl.text.trim(),
                          'customerOrganization': orgCtrl.text.trim(),
                          'serviceCommission':
                              _commissionNumber(serviceCtrl.text),
                          'serviceCommissionType': '%',
                          'pharmacyCommission':
                              _commissionNumber(pharmacyCtrl.text),
                          'pharmacyCommissionType': '%',
                          'labCommission': _commissionNumber(labCtrl.text),
                          'labCommissionType': '%',
                          'feesCommission': _commissionNumber(feesCtrl.text),
                          'feesCommissionType': _commissionType(
                            feesCtrl.text,
                            fallback: '₹',
                          ),
                          'consultationFee':
                              _commissionNumber(feesCtrl.text),
                          'discountFees':
                              _commissionNumber(specFeesCtrl.text),
                          'discountFeesType': '%',
                          'discountLab': _commissionNumber(specLabCtrl.text),
                          'discountLabType': '%',
                          'discountPharmacy':
                              _commissionNumber(specPharmCtrl.text),
                          'discountPharmacyType': '%',
                          'onboardDate': apiDate,
                          'referralDate': apiDate,
                          'status': editIsActive ? 'active' : 'inactive',
                          'referralNotes': '',
                          'offers': '[]',
                        },
                        paymentQrBytes: paymentQrBytes,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _snack(
                        'Customer "$updatedName" updated successfully',
                      );
                      await _loadReferrals(showLoading: false);
                    } catch (_) {
                      if (ctx.mounted) {
                        setModalState(() => isSubmitting = false);
                      }
                      _snack('Unable to update customer');
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 8),
                child: Icon(icon, size: 16, color: const Color(0xFF94A3B8)),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboard,
                  style: portalText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF94A3B8),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuffixPillInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required Color iconColor,
    String hint = '0',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: iconColor),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: portalText(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: iconColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(7),
                    bottomRight: Radius.circular(7),
                  ),
                  border: Border(left: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Text(
                  '%',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDoctorDetail(OpManagedDoctorUi doc) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.share_rounded,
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
                            'Doctor Details',
                            style: portalText(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${doc.id}',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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

              Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: doc.avatarColor,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              doc.name.isNotEmpty
                                  ? doc.name[0].toUpperCase()
                                  : 'D',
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
                                  doc.name,
                                  style: portalText(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${doc.clinic} • ${doc.phone}',
                                  style: portalText(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'ADDRESS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doc.address,
                        style: portalText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'SPECIALIZATION',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doc.specialization,
                        style: portalText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _detailFeeBox(
                              'Service',
                              doc.serviceRate,
                              const Color(0xFFEFF6FF),
                              const Color(0xFFBFDBFE),
                              const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Pharmacy',
                              doc.pharmacyRate,
                              const Color(0xFFECFDF5),
                              const Color(0xFFA7F3D0),
                              const Color(0xFF059669),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Lab',
                              doc.labRate,
                              const Color(0xFFF5F3FF),
                              const Color(0xFFDDD6FE),
                              const Color(0xFF7C3AED),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _detailFeeBox(
                              'Fees',
                              doc.fees,
                              const Color(0xFFFFF7ED),
                              const Color(0xFFFED7AA),
                              const Color(0xFFEA580C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'OP METRICS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFE0E7FF),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'OP Count',
                                    style: portalText(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF4F46E5),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${doc.opCount}',
                                    style: portalText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF312E81),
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
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFD1FAE5),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Revenue',
                                    style: portalText(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF059669),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    doc.revenue,
                                    style: portalText(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF065F46),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildDetailPaymentQrCard(
                        hasPaymentQr: doc.hasPaymentQr,
                        paymentQrImage: doc.paymentQrImage,
                      ),
                      const SizedBox(height: 12),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF1F5F9),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        'ONBOARD DATE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doc.onboardDate,
                        style: portalText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _snack('Printing details for ${doc.name}...');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.print_outlined,
                              size: 16,
                              color: Color(0xFF334155),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Print',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF334155),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        _showEditDoctorSheet(doc);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFC7D2FE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: Color(0xFF4F46E5),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit',
                              style: portalText(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF4F46E5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Close',
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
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

  // Retained for a future privileged doctor-management flow.
  // ignore: unused_element
  void _showEditDoctorSheet(OpManagedDoctorUi doc) {
    final nameCtrl = TextEditingController(text: doc.name);
    final clinicCtrl = TextEditingController(text: doc.clinic);
    final phoneCtrl = TextEditingController(
      text: doc.phone == 'N/A' ? '' : doc.phone,
    );
    final locCtrl = TextEditingController(text: doc.location);
    final addrCtrl = TextEditingController(text: doc.address);
    final specCtrl = TextEditingController(text: doc.specialization);
    final specFeesCtrl = TextEditingController(text: doc.specialFees);
    final specLabCtrl = TextEditingController(text: doc.specialLab);
    final specPharmCtrl = TextEditingController(text: doc.specialPharmacy);
    final serviceCtrl = TextEditingController(
      text: doc.serviceRate.replaceAll('%', '').trim(),
    );
    final pharmacyCtrl = TextEditingController(
      text: doc.pharmacyRate.replaceAll('%', '').trim(),
    );
    final labCtrl = TextEditingController(
      text: doc.labRate.replaceAll('%', '').trim(),
    );
    final feesCtrl = TextEditingController(
      text: doc.fees.replaceAll('%', '').replaceAll('₹', '').trim(),
    );
    String editDate = doc.onboardDate;
    bool editIsActive = doc.isActive;
    Uint8List? paymentQrBytes;
    bool isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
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
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF26204A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.medical_services_outlined,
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
                            'Edit Doctor',
                            style: portalText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Fill in the doctor details below',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BASIC INFORMATION',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'DOCTOR NAME *',
                        controller: nameCtrl,
                        icon: Icons.person_outline_rounded,
                        hint: 'Enter doctor name',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ORGANISATION NAME *',
                        controller: clinicCtrl,
                        icon: Icons.account_balance_rounded,
                        hint: 'Enter clinic name',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'PHONE NUMBER',
                        controller: phoneCtrl,
                        icon: Icons.phone_outlined,
                        hint: '10-digit mobile number or N/A',
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'SPECIALIZATION',
                        controller: specCtrl,
                        icon: Icons.health_and_safety_outlined,
                        hint: 'e.g. FAMILY PHYSICIAN',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ADDRESS',
                        controller: addrCtrl,
                        icon: Icons.location_on_outlined,
                        hint: 'Enter clinic address',
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 16,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SPECIAL OFFERS (DISCOUNT)',
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFB45309),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'FEES',
                                    controller: specFeesCtrl,
                                    icon: Icons.confirmation_number_outlined,
                                    iconColor: const Color(0xFFEA580C),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'LAB',
                                    controller: specLabCtrl,
                                    icon: Icons.science_outlined,
                                    iconColor: const Color(0xFF7C3AED),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'PHARMACY',
                                    controller: specPharmCtrl,
                                    icon: Icons.local_pharmacy_outlined,
                                    iconColor: const Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'SERVICE',
                              controller: serviceCtrl,
                              icon: Icons.design_services_outlined,
                              iconColor: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'PHARMACY',
                              controller: pharmacyCtrl,
                              icon: Icons.local_pharmacy_outlined,
                              iconColor: const Color(0xFF059669),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'LAB',
                              controller: labCtrl,
                              icon: Icons.science_outlined,
                              iconColor: const Color(0xFF7C3AED),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'FEES',
                              controller: feesCtrl,
                              icon: Icons.confirmation_number_outlined,
                              iconColor: const Color(0xFFEA580C),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'ADDITIONAL DETAILS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ONBOARD DATE',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      final months = [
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
                                      setModalState(() {
                                        editDate =
                                            '${picked.day.toString().padLeft(2, '0')} ${months[picked.month - 1]} ${picked.year}';
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: Color(0xFF64748B),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            editDate,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0F172A),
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'STATUS',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () {
                                    setModalState(() {
                                      editIsActive = !editIsActive;
                                    });
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: editIsActive
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: editIsActive
                                            ? const Color(0xFFD1FAE5)
                                            : const Color(0xFFFECACA),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: editIsActive
                                                ? const Color(0xFF10B981)
                                                : const Color(0xFFEF4444),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            editIsActive
                                                ? 'active'
                                                : 'inactive',
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: editIsActive
                                                  ? const Color(0xFF059669)
                                                  : const Color(0xFFDC2626),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: Color(0xFF94A3B8),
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
                      const SizedBox(height: 14),
                      OpPaymentQrUploadField(
                        imageBytes: paymentQrBytes,
                        isCustomer: false,
                        existingImageUrl: doc.paymentQrImage.isEmpty
                            ? null
                            : _paymentQrUrl(doc.paymentQrImage),
                        onChanged: (bytes) {
                          setModalState(() => paymentQrBytes = bytes);
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: _buildSheetPrimaryButton(
                  label:
                      isSubmitting ? 'Updating Doctor...' : 'Update Doctor',
                  icon: Icons.check_circle_rounded,
                  loading: isSubmitting,
                  colors: PortalColors.brandGradient,
                  onPressed: () async {
                    final updatedName = nameCtrl.text.trim();
                    if (updatedName.isEmpty) {
                      _snack('Please enter Doctor Name');
                      return;
                    }
                    final apiDate = _apiOnboardDate(editDate);
                    setModalState(() => isSubmitting = true);
                    try {
                      await _remoteDataSource.updateReferralContact(
                        referralContactId: doc.id,
                        fields: {
                          'referralType': 'doctor',
                          'doctorName': updatedName,
                          'doctorPhone': phoneCtrl.text.trim(),
                          'doctorAddress': addrCtrl.text.trim().isEmpty
                              ? locCtrl.text.trim()
                              : addrCtrl.text.trim(),
                          'doctorOrganization': clinicCtrl.text.trim(),
                          'doctorSpecialization': specCtrl.text.trim(),
                          'serviceCommission':
                              _commissionNumber(serviceCtrl.text),
                          'serviceCommissionType': '%',
                          'pharmacyCommission':
                              _commissionNumber(pharmacyCtrl.text),
                          'pharmacyCommissionType': '%',
                          'labCommission': _commissionNumber(labCtrl.text),
                          'labCommissionType': '%',
                          'feesCommission': _commissionNumber(feesCtrl.text),
                          'feesCommissionType': _commissionType(
                            feesCtrl.text,
                            fallback: '₹',
                          ),
                          'consultationFee':
                              _commissionNumber(feesCtrl.text),
                          'discountFees':
                              _commissionNumber(specFeesCtrl.text),
                          'discountFeesType': '%',
                          'discountLab': _commissionNumber(specLabCtrl.text),
                          'discountLabType': '%',
                          'discountPharmacy':
                              _commissionNumber(specPharmCtrl.text),
                          'discountPharmacyType': '%',
                          'onboardDate': apiDate,
                          'referralDate': apiDate,
                          'status': editIsActive ? 'active' : 'inactive',
                          'referralNotes': '',
                          'offers': '[]',
                        },
                        paymentQrBytes: paymentQrBytes,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _snack('Doctor "$updatedName" updated successfully');
                      await _loadReferrals(showLoading: false);
                    } catch (_) {
                      if (ctx.mounted) {
                        setModalState(() => isSubmitting = false);
                      }
                      _snack('Unable to update doctor');
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddDoctorSheet() {
    final nameCtrl = TextEditingController();
    final clinicCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final specCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final specFeesCtrl = TextEditingController();
    final specLabCtrl = TextEditingController();
    final specPharmCtrl = TextEditingController();
    final serviceCtrl = TextEditingController();
    final pharmacyCtrl = TextEditingController();
    final labCtrl = TextEditingController();
    final feesCtrl = TextEditingController();
    Uint8List? paymentQrBytes;
    String onboardDateStr = 'dd/mm/yyyy';
    String statusValue = 'active';
    bool isSubmitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 24,
          ),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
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
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF26204A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.medical_services_outlined,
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
                            'Add Doctor',
                            style: portalText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Fill in the doctor details below',
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BASIC INFORMATION',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'DOCTOR NAME *',
                        controller: nameCtrl,
                        icon: Icons.badge_outlined,
                        hint: 'Dr. Jane Smith',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ORGANISATION NAME *',
                        controller: clinicCtrl,
                        icon: Icons.apartment_rounded,
                        hint: 'City Hospital',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'PHONE NUMBER',
                        controller: phoneCtrl,
                        icon: Icons.phone_outlined,
                        hint: '+91 9876543210',
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'SPECIALIZATION',
                        controller: specCtrl,
                        icon: Icons.person_search_outlined,
                        hint: 'Cardiologist',
                      ),
                      const SizedBox(height: 10),
                      _buildFormField(
                        label: 'ADDRESS',
                        controller: locCtrl,
                        icon: Icons.location_on_outlined,
                        hint: 'Clinic/Hospital full address',
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 16,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'SPECIAL OFFERS (DISCOUNT)',
                                  style: portalText(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFFB45309),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'FEES',
                                    controller: specFeesCtrl,
                                    icon: Icons.confirmation_number_outlined,
                                    iconColor: const Color(0xFFEA580C),
                                    hint: '0',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'LAB',
                                    controller: specLabCtrl,
                                    icon: Icons.science_outlined,
                                    iconColor: const Color(0xFF7C3AED),
                                    hint: '0',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildSuffixPillInput(
                                    label: 'PHARMACY',
                                    controller: specPharmCtrl,
                                    icon: Icons.local_pharmacy_outlined,
                                    iconColor: const Color(0xFF059669),
                                    hint: '0',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'CONSULTANT FEE',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'SERVICE',
                              controller: serviceCtrl,
                              icon: Icons.design_services_outlined,
                              iconColor: const Color(0xFF2563EB),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'PHARMACY',
                              controller: pharmacyCtrl,
                              icon: Icons.local_pharmacy_outlined,
                              iconColor: const Color(0xFF059669),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'LAB',
                              controller: labCtrl,
                              icon: Icons.science_outlined,
                              iconColor: const Color(0xFF7C3AED),
                              hint: '0',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSuffixPillInput(
                              label: 'FEES',
                              controller: feesCtrl,
                              icon: Icons.confirmation_number_outlined,
                              iconColor: const Color(0xFFEA580C),
                              hint: '0',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        'ADDITIONAL DETAILS',
                        style: portalText(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF94A3B8),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ONBOARD DATE',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                GestureDetector(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      final months = [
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
                                      setModalState(() {
                                        onboardDateStr =
                                            '${picked.day.toString().padLeft(2, '0')} ${months[picked.month - 1]} ${picked.year}';
                                      });
                                    }
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            onboardDateStr,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: portalText(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  onboardDateStr == 'dd/mm/yyyy'
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 14,
                                          color: Color(0xFF64748B),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'STATUS',
                                  style: portalText(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: statusValue,
                                      isExpanded: true,
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: Color(0xFF64748B),
                                      ),
                                      style: portalText(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF0F172A),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'active',
                                          child: Text('active'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'inactive',
                                          child: Text('inactive'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(
                                            () => statusValue = val,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      OpPaymentQrUploadField(
                        imageBytes: paymentQrBytes,
                        isCustomer: false,
                        onChanged: (bytes) {
                          setModalState(() => paymentQrBytes = bytes);
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: _buildSheetPrimaryButton(
                  label: isSubmitting ? 'Saving Doctor...' : 'Add Doctor',
                  icon: Icons.medical_services_rounded,
                  loading: isSubmitting,
                  colors: PortalColors.brandGradient,
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) {
                      _snack('Please enter Doctor Name');
                      return;
                    }
                    final clinic = clinicCtrl.text.trim();
                    if (clinic.isEmpty) {
                      _snack('Please enter Organisation Name');
                      return;
                    }
                    final apiDate = _apiOnboardDate(onboardDateStr);
                    setModalState(() => isSubmitting = true);
                    try {
                      await _remoteDataSource.addReferralContact(
                        fields: {
                          'referralType': 'doctor',
                          'doctorName': name,
                          'doctorPhone': phoneCtrl.text.trim(),
                          'doctorAddress': locCtrl.text.trim(),
                          'doctorOrganization': clinic,
                          'doctorSpecialization': specCtrl.text.trim(),
                          'serviceCommission':
                              _commissionNumber(serviceCtrl.text),
                          'serviceCommissionType': '%',
                          'pharmacyCommission':
                              _commissionNumber(pharmacyCtrl.text),
                          'pharmacyCommissionType': '%',
                          'labCommission': _commissionNumber(labCtrl.text),
                          'labCommissionType': '%',
                          'feesCommission': _commissionNumber(feesCtrl.text),
                          'feesCommissionType': _commissionType(
                            feesCtrl.text,
                            fallback: '₹',
                          ),
                          'discountFees':
                              _commissionNumber(specFeesCtrl.text),
                          'discountFeesType': '%',
                          'discountLab': _commissionNumber(specLabCtrl.text),
                          'discountLabType': '%',
                          'discountPharmacy':
                              _commissionNumber(specPharmCtrl.text),
                          'discountPharmacyType': '%',
                          'onboardDate': apiDate,
                          'referralDate': apiDate,
                          'status': statusValue,
                        },
                        paymentQrBytes: paymentQrBytes,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _snack('Doctor "$name" added successfully');
                      await _loadReferrals(showLoading: false);
                    } catch (_) {
                      if (ctx.mounted) {
                        setModalState(() => isSubmitting = false);
                      }
                      _snack('Unable to add doctor');
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCustomers = _filteredCustomers;
    final filteredDoctors = _filteredDoctors;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: PortalSafeArea(
        bottom: false,
        statusBarColor: Colors.white,
        child: Column(
          children: [
            _buildTopAppBar(),
            if (_isLoading)
              const LinearProgressIndicator(
                minHeight: 2.5,
                color: Color(0xFF26204A),
                backgroundColor: Color(0xFFE2E8F0),
              ),
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF26204A),
                onRefresh: () => _loadReferrals(showLoading: false),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _buildSegmentedTabs(),
                    const SizedBox(height: 14),
                    _buildActionButtons(),
                    const SizedBox(height: 14),
                    _buildKpiRow(),
                    const SizedBox(height: 14),
                    _buildSearchBar(),
                    const SizedBox(height: 10),
                    _buildFilterPillsRow(),
                    const SizedBox(height: 14),
                    _buildRecordsHeader(
                      _selectedTab == 0
                          ? filteredCustomers.length
                          : filteredDoctors.length,
                    ),
                    const SizedBox(height: 12),
                    if (_selectedTab == 0) ...[
                      for (final customer in filteredCustomers) ...[
                        _buildCustomerCard(customer),
                        const SizedBox(height: 12),
                      ],
                      if (filteredCustomers.isEmpty)
                        _buildEmptyState('No customers found'),
                    ] else ...[
                      for (final doc in filteredDoctors) ...[
                        _buildDoctorCard(doc),
                        const SizedBox(height: 12),
                      ],
                      if (filteredDoctors.isEmpty)
                        _buildEmptyState('No doctors found'),
                    ],
                    if (_hasMoreReferrals) ...[
                      const SizedBox(height: 4),
                      if (_isLoadingMore)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        border: const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          const SizedBox(width: 2),
          GestureDetector(
            onTap: () => Scaffold.maybeOf(context)?.openDrawer(),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFE2E8F0)),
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
                  _selectedTab == 0 ? 'Customers' : 'Doctors',
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E1B4B),
                    height: 1.15,
                  ),
                ),
                Text(
                  'Healthcare Partner Portal',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          _buildHeaderNotificationIcon(),
        ],
      ),
    );
  }

  Widget _buildHeaderNotificationIcon() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            size: 17,
            color: Color(0xFF64748B),
          ),
        ),
        Positioned(
          right: 7,
          top: 7,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: const Color(0xFFF43F5E),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentedTabs() {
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
              onTap: () => _selectTab(0),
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
                      'Customers',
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
                        '${_customers.length}',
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
              onTap: () => _selectTab(1),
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
                      'Doctors',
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
                        '${_doctors.length}',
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

  Widget _buildActionButtons() {
    final isCustomerTab = _selectedTab == 0;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              if (OpShellNavigator.openTab(6)) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OpCustomerBookingScreen(
                    initialTab: isCustomerTab ? 0 : 1,
                  ),
                ),
              );
            },
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDF0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFD5D2DC),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.local_hospital_outlined,
                    size: 17,
                    color: Color(0xFF26204A),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      isCustomerTab ? 'Referred OP' : 'Doctor Referred OP',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF26204A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: isCustomerTab ? _showAddCustomerSheet : _showAddDoctorSheet,
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF26204A),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3326204A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isCustomerTab ? 'Add Customer' : 'Add Doctor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiRow() {
    final isCustomerTab = _selectedTab == 0;
    final stats = isCustomerTab ? _customerStats : _doctorStats;
    final hasApiStats =
        stats.total > 0 || stats.active > 0 || stats.inactive > 0;
    final totalCount = hasApiStats
        ? stats.total
        : (isCustomerTab ? _customers.length : _doctors.length);
    final activeCount = hasApiStats
        ? stats.active
        : (isCustomerTab
              ? _customers.where((c) => c.isActive).length
              : _doctors.where((d) => d.isActive).length);
    final inactiveCount = hasApiStats
        ? stats.inactive
        : (isCustomerTab
              ? _customers.where((c) => !c.isActive).length
              : _doctors.where((d) => !d.isActive).length);

    return Row(
      children: [
        Expanded(
          child: _kpiCard(
            title: isCustomerTab ? 'TOTAL CUSTOMERS' : 'TOTAL DOCTORS',
            value: '$totalCount',
            sub: 'all referrals',
            icon: Icons.groups_2_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kpiCard(
            title: 'ACTIVE',
            value: '$activeCount',
            sub: 'active referrals',
            subColor: const Color(0xFF10B981),
            icon: Icons.person_outline_rounded,
            iconBg: const Color(0xFFECFDF5),
            iconColor: const Color(0xFF10B981),
            isSelected: _statusFilter == 'Active',
            selectedBorderColor: const Color(0xFF10B981),
            onTap: () => _applyStatusFilter('Active'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _kpiCard(
            title: 'INACTIVE',
            value: '$inactiveCount',
            sub: 'inactive referrals',
            icon: Icons.person_off_outlined,
            iconBg: const Color(0xFFFFF7ED),
            iconColor: const Color(0xFFF97316),
            isSelected: _statusFilter == 'Inactive',
            selectedBorderColor: const Color(0xFFF97316),
            onTap: () => _applyStatusFilter('Inactive'),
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
    VoidCallback? onTap,
    bool isSelected = false,
    Color? selectedBorderColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        decoration: BoxDecoration(
          color: isSelected
              ? (selectedBorderColor ?? const Color(0xFF2563EB)).withValues(
                  alpha: 0.035,
                )
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? selectedBorderColor ?? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 1.4 : 1,
          ),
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
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: portalText(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF64748B),
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 15, color: iconColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: portalText(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF0F172A),
                height: 1.1,
              ),
            ),
            Text(
              sub,
              style: portalText(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: subColor ?? const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 18, color: Color(0xFF94A3B8)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) {
                setState(() {});
                _searchDebounce?.cancel();
                _searchDebounce = Timer(
                  const Duration(milliseconds: 350),
                  _loadReferrals,
                );
              },
              style: portalText(fontSize: 12.5, color: const Color(0xFF0F172A)),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search Name, Phone...',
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
                _loadReferrals();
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

  void _showMonthFilterSheet() {
    final monthsList = [
      'All Months',
      'Jan 2026',
      'Feb 2026',
      'Mar 2026',
      'Apr 2026',
      'May 2026',
      'Jun 2026',
      'Jul 2026',
      'Aug 2026',
      'Sep 2026',
      'Oct 2026',
      'Nov 2026',
      'Dec 2026',
      'Jan 2025',
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Select Month',
                        style: portalText(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        color: const Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F5F9),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: monthsList.length,
                    itemBuilder: (context, idx) {
                      final m = monthsList[idx];
                      final isSelected = _monthFilter == m;
                      return ListTile(
                        dense: true,
                        title: Text(
                          m,
                          style: portalText(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF4F46E5)
                                : const Color(0xFF334155),
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF4F46E5),
                                size: 18,
                              )
                            : null,
                        onTap: () {
                          setState(() => _monthFilter = m);
                          Navigator.pop(ctx);
                          _loadReferrals();
                          if (m != 'All Months') {
                            _snack('Filtered by $m');
                          } else {
                            _snack('Showing all months');
                          }
                        },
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

  Widget _buildFilterPillsRow() {
    final isMonthFiltered = _monthFilter != 'All Months';
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: GestureDetector(
            onTap: _showMonthFilterSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: isMonthFiltered ? const Color(0xFFF5F3FF) : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isMonthFiltered
                      ? const Color(0xFF6366F1)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 13,
                    color: isMonthFiltered
                        ? const Color(0xFF6366F1)
                        : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _monthFilter == 'All Months' ? 'Month' : _monthFilter,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: isMonthFiltered
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isMonthFiltered
                            ? const Color(0xFF4F46E5)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                  if (isMonthFiltered)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _monthFilter = 'All Months';
                        });
                        _loadReferrals();
                      },
                      child: const Icon(
                        Icons.close_rounded,
                        size: 13,
                        color: Color(0xFF94A3B8),
                      ),
                    )
                  else
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 14,
                      color: Color(0xFF64748B),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: GestureDetector(
            onTap: _showStatusFilterSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _statusFilter != 'All'
                      ? const Color(0xFF6366F1)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      _statusFilter,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6366F1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: GestureDetector(
            onTap: _exportReferrals,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.file_download_outlined,
                    size: 14,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Export CSV',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecordsHeader(int count) {
    final isCustomer = _selectedTab == 0;
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: PortalColors.brandTint,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(
            isCustomer
                ? Icons.groups_rounded
                : Icons.medical_services_outlined,
            size: 15,
            color: PortalColors.brand,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            isCustomer
                ? 'CUSTOMER RECORDS ($count of ${_customers.length})'
                : 'DOCTOR RECORDS ($count of ${_doctors.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: portalText(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF64748B),
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerCard(OpManagedCustomerUi customer) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF26204A),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  customer.name.isNotEmpty
                      ? customer.name[0].toUpperCase()
                      : 'C',
                  style: portalText(
                    fontSize: 15,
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
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_rounded,
                          size: 12,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            customer.organization,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: customer.organization == 'N/A'
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                              fontStyle: customer.organization == 'N/A'
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              _buildStatusToggle(
                isActive: customer.isActive,
                isUpdating: _updatingStatusIds.contains(customer.id),
                onChanged: (value) {
                  _toggleCustomerStatus(customer, value);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 7),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.phone_outlined,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    customer.phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    customer.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: customer.location == 'N/A'
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF475569),
                      fontStyle: customer.location == 'N/A'
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 7),

          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Onboard: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      TextSpan(
                        text: customer.onboardDate,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showCustomerDetail(customer),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: Color(0xFF3B82F6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showEditCustomerSheet(customer),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusToggle({
    required bool isActive,
    required bool isUpdating,
    required ValueChanged<bool> onChanged,
  }) {
    final color = isActive ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1);
    return Semantics(
      label: isActive ? 'Active referral' : 'Inactive referral',
      toggled: isActive,
      child: GestureDetector(
        onTap: isUpdating ? null : () => onChanged(!isActive),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46,
          height: 27,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            boxShadow: isActive
                ? const [
                    BoxShadow(
                      color: Color(0x332563EB),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Align(
            alignment: isActive ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 21,
              height: 21,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: isUpdating
                  ? SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.8,
                        color: color,
                      ),
                    )
                  : Icon(
                      isActive ? Icons.check_rounded : Icons.close_rounded,
                      size: 13,
                      color: color,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailPaymentQrCard({
    required bool hasPaymentQr,
    required String paymentQrImage,
  }) {
    final hasQr = hasPaymentQr && paymentQrImage.isNotEmpty;
    return GestureDetector(
      onTap: hasQr ? () => _showPaymentQr(paymentQrImage) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: hasQr
                    ? const Color(0xFFEFF6FF)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: hasQr
                      ? const Color(0xFFBFDBFE)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Icon(
                Icons.qr_code_scanner_rounded,
                size: 18,
                color: hasQr
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAYMENT QR',
                    style: portalText(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF64748B),
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasQr ? 'Tap to scan payment QR' : 'QR not available',
                    style: portalText(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasQr
                          ? const Color(0xFF334155)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              hasQr
                  ? Icons.open_in_full_rounded
                  : Icons.qr_code_scanner_rounded,
              size: 16,
              color: hasQr ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorCard(OpManagedDoctorUi doc) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF26204A),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  doc.name.isNotEmpty ? doc.name[0].toUpperCase() : 'D',
                  style: portalText(
                    fontSize: 15,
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
                      doc.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_rounded,
                          size: 12,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${doc.clinic} • ${doc.specialization}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _buildStatusToggle(
                isActive: doc.isActive,
                isUpdating: _updatingStatusIds.contains(doc.id),
                onChanged: (value) {
                  _toggleDoctorStatus(doc, value);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 7),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.phone_outlined,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    doc.phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: doc.phone == 'N/A'
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF334155),
                      fontStyle: doc.phone == 'N/A'
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: Color(0xFF94A3B8),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    doc.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: portalText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: doc.location == 'N/A'
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF475569),
                      fontStyle: doc.location == 'N/A'
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 7),

          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Onboard: ',
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      TextSpan(
                        text: doc.onboardDate,
                        style: portalText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showDoctorDetail(doc),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: Color(0xFF3B82F6),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showEditDoctorSheet(doc),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFFF59E0B),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.folder_open_rounded,
              size: 36,
              color: Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 8),
            Text(
              msg,
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
