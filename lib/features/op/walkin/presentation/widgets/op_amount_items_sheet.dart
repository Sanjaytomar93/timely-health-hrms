import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/services/data/datasources/op_services_remote_datasource.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';

enum OpAmountItemKind { clinic, lab, pharmacy }

Future<OpWalkinPatientUi?> showOpAmountItemsSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  required OpAmountItemKind kind,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => OpAmountItemsSheet(patient: patient, kind: kind),
  );
}

class _ItemRow {
  _ItemRow({
    required this.name,
    required this.amount,
    this.discount = '0',
    this.discType = '₹',
    this.payment = '0',
    this.payType = '',
    this.status = 'Due',
    this.txnId = '',
    this.serviceId = '',
    this.wasPaid = false,
  });

  String name;
  String amount;
  String discount;
  String discType;
  String payment;
  String payType;
  String status;
  String txnId;
  String serviceId;
  bool wasPaid;

  double get amountNum => double.tryParse(amount) ?? 0;
  double get discountNum => double.tryParse(discount) ?? 0;
  double get paymentNum => double.tryParse(payment) ?? 0;

  double get discountAmt {
    if (discountNum <= 0) return 0;
    if (discType == '%') return amountNum * discountNum / 100;
    return discountNum;
  }

  double get net =>
      (amountNum - discountAmt).clamp(0, double.infinity).toDouble();

  double get dueNum => (net - paymentNum).clamp(0, double.infinity).toDouble();

  String _fmtAmt(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);

  void syncPaidOnFinancialChange({required double prevNet}) {
    final prevPaid = paymentNum;
    final wasFull = prevPaid <= 0 || prevPaid >= prevNet - 0.01;
    final nextPaid = wasFull ? net : (prevPaid > net ? net : prevPaid);
    payment = nextPaid <= 0 ? '0' : _fmtAmt(nextPaid);
    syncStatus();
  }

  void syncStatus() {
    if (paymentNum > net) payment = _fmtAmt(net);
    final hasMode =
        payType.trim().isNotEmpty && payType.trim().toLowerCase() != 'n/a';
    if (!hasMode || net <= 0 || paymentNum <= 0) {
      status = 'Due';
      return;
    }
    if (paymentNum >= net - 0.01) {
      status = 'Paid';
      payment = _fmtAmt(net);
    } else {
      status = 'Partial';
    }
  }

  Map<String, dynamic> toPayload(String category) => {
    'serviceId': serviceId,
    'name': name,
    'price': amountNum,
    'discount': discountNum,
    'discountType': discType,
    'paidAmount': paymentNum,
    'dueAmount': dueNum,
    'description': '',
    'category': category,
    'paymentMode': payType,
    'paymentStatus': status,
    'transactionId': txnId,
  };

  _ItemRow paymentPortion({
    required double amount,
    required String paymentMode,
    required String transactionId,
    required bool keepOriginalPaymentDetails,
  }) => _ItemRow(
    name: name,
    amount: _fmtAmt(amount),
    discount: '0',
    discType: '₹',
    payment: _fmtAmt(amount),
    payType: keepOriginalPaymentDetails ? payType : paymentMode,
    status: 'Paid',
    txnId: keepOriginalPaymentDetails ? txnId : transactionId,
    serviceId: serviceId,
    wasPaid: wasPaid,
  );
}

class _ClearDueChoice {
  const _ClearDueChoice({
    required this.paymentMode,
    required this.transactionId,
  });

  final String paymentMode;
  final String transactionId;
}

class OpAmountItemsSheet extends StatefulWidget {
  const OpAmountItemsSheet({
    super.key,
    required this.patient,
    required this.kind,
  });

  final OpWalkinPatientUi patient;
  final OpAmountItemKind kind;

  @override
  State<OpAmountItemsSheet> createState() => _OpAmountItemsSheetState();
}

class _OpAmountItemsSheetState extends State<OpAmountItemsSheet> {
  static const _navy = Color(0xFF231D46);
  static const _sheetBg = Color(0xFFF6F7FB);

  final _addName = TextEditingController();
  final _addAmount = TextEditingController();
  final _listScroll = ScrollController();
  final _remote = OpWalkinRemoteDataSource();
  final _servicesRemote = OpServicesRemoteDataSource();
  late final List<_ItemRow> _items;
  List<OpServiceUi> _catalog = const [];
  List<OpServiceUi> _suggestions = const [];
  bool _saving = false;
  bool _adding = false;
  bool _loadingServices = false;
  bool _showSuggestions = false;
  String _pendingServiceId = '';

  bool get _isClinic => widget.kind == OpAmountItemKind.clinic;

  bool get _isAdmin => AuthSession.currentEmployee?.isAdmin ?? false;

  String get _title => switch (widget.kind) {
    OpAmountItemKind.clinic => 'Clinic Services',
    OpAmountItemKind.lab => 'Lab Items',
    OpAmountItemKind.pharmacy => 'Pharmacy Items',
  };

  String get _addSectionTitle => switch (widget.kind) {
    OpAmountItemKind.clinic => '+ ADD NEW SERVICE',
    OpAmountItemKind.lab => '+ ADD NEW LAB AMOUNT',
    OpAmountItemKind.pharmacy => '+ ADD NEW MEDICINE AMOUNT',
  };

  String get _saveLabel => switch (widget.kind) {
    OpAmountItemKind.clinic => 'Save Clinic',
    OpAmountItemKind.lab => 'Save Lab',
    OpAmountItemKind.pharmacy => 'Save Pharmacy',
  };

  IconData get _icon => switch (widget.kind) {
    OpAmountItemKind.clinic => Icons.local_hospital_outlined,
    OpAmountItemKind.lab => Icons.science_outlined,
    OpAmountItemKind.pharmacy => Icons.medication_outlined,
  };

  Color get _accent => switch (widget.kind) {
    OpAmountItemKind.clinic => OpColors.blue,
    OpAmountItemKind.lab => OpColors.purple,
    OpAmountItemKind.pharmacy => OpColors.green,
  };

  String get _category => switch (widget.kind) {
    OpAmountItemKind.clinic => 'clinic',
    OpAmountItemKind.lab => 'lab',
    OpAmountItemKind.pharmacy => 'pharmacy',
  };

  @override
  void initState() {
    super.initState();
    _items = _loadItems();
    if (_isClinic) _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() => _loadingServices = true);
    try {
      final res = await _servicesRemote.getAllServices();
      final list = res.services
          .map(OpServiceUi.fromJson)
          .where((e) => e.name.trim().isNotEmpty)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _catalog = list;
        _loadingServices = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingServices = false);
    }
  }

  void _onClinicSearchChanged(String q) {
    final query = q.trim().toLowerCase();
    _pendingServiceId = '';
    if (query.isEmpty) {
      setState(() {
        _suggestions = const [];
        _showSuggestions = false;
      });
      return;
    }
    final matched = _catalog
        .where((s) => s.name.toLowerCase().contains(query))
        .take(8)
        .toList(growable: false);
    setState(() {
      _suggestions = matched;
      _showSuggestions = matched.isNotEmpty;
    });
  }

  void _fillFromSuggestion(OpServiceUi svc) {
    _addName.text = svc.name;
    _addAmount.text = '${svc.price}';
    setState(() {
      _pendingServiceId = svc.id;
      _suggestions = const [];
      _showSuggestions = false;
    });
  }

  void _commitClinicRow({
    required String name,
    required String amount,
    String serviceId = '',
  }) {
    setState(() {
      final row = _ItemRow(
        name: name,
        amount: amount,
        payment: amount,
        status: 'Due',
        serviceId: serviceId,
      );
      row.syncStatus();
      _items.add(row);
      _addName.clear();
      _addAmount.clear();
      _pendingServiceId = '';
      _suggestions = const [];
      _showSuggestions = false;
    });
    _jumpToAddedItem();
  }

  List<_ItemRow> _loadItems() {
    final b = widget.patient.bookingData;
    final List raw = switch (widget.kind) {
      OpAmountItemKind.clinic => () {
        final services = b['services'] ?? b['serviceItems'];
        if (services is! List) return <dynamic>[];
        return services.where((s) {
          if (s is! Map) return false;
          final cat = (s['category'] ?? '').toString().toLowerCase();
          if (cat == 'lab' || cat == 'pharmacy') return false;
          return true;
        }).toList();
      }(),
      OpAmountItemKind.lab =>
        b['labItems'] is List ? List.from(b['labItems'] as List) : <dynamic>[],
      OpAmountItemKind.pharmacy =>
        b['medicineItems'] is List
            ? List.from(b['medicineItems'] as List)
            : <dynamic>[],
    };

    if (raw.isEmpty) {
      final totalKey = switch (widget.kind) {
        OpAmountItemKind.clinic => null,
        OpAmountItemKind.lab => 'labTotal',
        OpAmountItemKind.pharmacy => 'medicineTotal',
      };
      if (totalKey != null) {
        final t = double.tryParse('${b[totalKey] ?? 0}') ?? 0;
        if (t > 0) {
          return [
            _ItemRow(
              name: switch (widget.kind) {
                OpAmountItemKind.lab => 'Lab Test 1',
                OpAmountItemKind.pharmacy => 'Medicine 1',
                _ => 'Item 1',
              },
              amount: t == t.roundToDouble() ? '${t.toInt()}' : '$t',
              payment: '0',
              status: 'Due',
            ),
          ];
        }
      }
      return [];
    }

    final bookDisc = double.tryParse('${b['discount'] ?? 0}') ?? 0;
    final bookDiscType = (b['discountType'] ?? '₹').toString().contains('%')
        ? '%'
        : '₹';
    final maps = <Map<String, dynamic>>[
      for (final r in raw)
        if (r is Map) Map<String, dynamic>.from(r),
    ];
    final anyItemDisc = maps.any(
      (s) => (double.tryParse('${s['discount'] ?? 0}') ?? 0) > 0,
    );
    final distributeBookDisc =
        widget.kind == OpAmountItemKind.clinic &&
        bookDisc > 0 &&
        !anyItemDisc &&
        maps.isNotEmpty;
    final prices = maps
        .map((s) => double.tryParse('${s['price'] ?? 0}') ?? 0)
        .toList();
    final sumPrice = prices.fold<double>(0, (a, p) => a + p);
    var remainingBookDisc = bookDiscType == '%' ? 0.0 : bookDisc;

    return [
      for (var i = 0; i < maps.length; i++)
        () {
          final s = maps[i];
          final price = prices[i];
          var discount = double.tryParse('${s['discount'] ?? 0}') ?? 0;
          var dType = (s['discountType'] ?? '₹').toString().contains('%')
              ? '%'
              : '₹';
          if (distributeBookDisc && sumPrice > 0) {
            if (bookDiscType == '%') {
              discount = bookDisc;
              dType = '%';
            } else {
              final share = i == maps.length - 1
                  ? remainingBookDisc
                  : ((bookDisc * price) / sumPrice * 100).round() / 100;
              remainingBookDisc =
                  ((remainingBookDisc - share) * 100).round() / 100;
              discount = share;
              dType = '₹';
            }
          }
          final discAmt = dType == '%' ? price * discount / 100 : discount;
          final net = (price - discAmt).clamp(0, double.infinity).toDouble();
          var paid = double.tryParse('${s['paidAmount'] ?? 0}') ?? 0;
          final ps = (s['paymentStatus'] ?? '').toString();
          final wasPaid = ps.toLowerCase() == 'paid';
          if (wasPaid && paid <= 0) paid = net;
          final row = _ItemRow(
            name: (s['name'] ?? '').toString().trim().isEmpty
                ? '${widget.kind == OpAmountItemKind.lab
                      ? 'Lab Test'
                      : widget.kind == OpAmountItemKind.pharmacy
                      ? 'Medicine'
                      : 'Service'} ${i + 1}'
                : (s['name'] ?? '').toString(),
            amount: price == price.roundToDouble()
                ? '${price.toInt()}'
                : '$price',
            discount: discount == discount.roundToDouble()
                ? '${discount.toInt()}'
                : '$discount',
            discType: dType,
            payment: paid == paid.roundToDouble() ? '${paid.toInt()}' : '$paid',
            payType: (s['paymentMode'] ?? '').toString() == 'N/A'
                ? ''
                : (s['paymentMode'] ?? '').toString(),
            status: ps.isEmpty
                ? (paid >= net - 0.01 && paid > 0
                      ? 'Paid'
                      : paid > 0
                      ? 'Partial'
                      : 'Due')
                : ps,
            txnId: (s['transactionId'] ?? '').toString(),
            serviceId: (s['serviceId'] ?? s['_id'] ?? '').toString(),
            wasPaid: wasPaid,
          );
          row.syncStatus();
          return row;
        }(),
    ];
  }

  @override
  void dispose() {
    _addName.dispose();
    _addAmount.dispose();
    _listScroll.dispose();
    super.dispose();
  }

  void _jumpToAddedItem() {
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_listScroll.hasClients) return;
      _listScroll.animateTo(
        _listScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _addItem({
    String? fixedAmount,
    bool isHomeCollection = false,
  }) async {
    if (_isClinic) {
      await _addClinicItem();
      return;
    }
    final v = (fixedAmount ?? _addAmount.text).trim();
    if (v.isEmpty) return;
    final n = double.tryParse(v);
    if (n == null || n < 0) return;
    final fallbackName = switch (widget.kind) {
      OpAmountItemKind.lab =>
        isHomeCollection ? 'Home Collection' : 'Lab Test ${_items.length + 1}',
      OpAmountItemKind.pharmacy => 'Medicine ${_items.length + 1}',
      _ => 'Item ${_items.length + 1}',
    };
    setState(() {
      final row = _ItemRow(
        name: fallbackName,
        amount: v,
        payment: v,
        status: 'Due',
      );
      row.syncStatus();
      _items.add(row);
      if (fixedAmount == null) _addAmount.clear();
    });
    _jumpToAddedItem();
  }

  Future<void> _pickHomeCollectionAmount() async {
    final amount = await showDialog<String>(
      context: context,
      builder: (_) => const _HomeCollectionDialog(),
    );
    if (amount == null || !mounted) return;
    await _addItem(fixedAmount: amount, isHomeCollection: true);
  }

  Future<void> _addClinicItem() async {
    final name = _addName.text.trim();
    final priceText = _addAmount.text.trim();
    if (name.isEmpty) {
      _toast('Please enter a service name');
      return;
    }
    if (priceText.isEmpty) {
      _toast('Please enter service price');
      return;
    }
    final price = double.tryParse(priceText);
    if (price == null || price < 0) {
      _toast('Invalid price');
      return;
    }

    if (_pendingServiceId.isNotEmpty) {
      _commitClinicRow(
        name: name,
        amount: priceText,
        serviceId: _pendingServiceId,
      );
      return;
    }

    OpServiceUi? existing;
    for (final s in _catalog) {
      if (s.name.toLowerCase() == name.toLowerCase()) {
        existing = s;
        break;
      }
    }
    if (existing != null) {
      _commitClinicRow(
        name: existing.name,
        amount: priceText,
        serviceId: existing.id,
      );
      return;
    }

    setState(() => _adding = true);
    try {
      final created = await _servicesRemote.addService(
        name: name,
        price: price.round(),
      );
      final svc = OpServiceUi.fromJson(created);
      if (!mounted) return;
      setState(() {
        _catalog = [..._catalog, svc];
        _adding = false;
      });
      _commitClinicRow(name: svc.name, amount: priceText, serviceId: svc.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _adding = false);
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  double get _totalAmount => _items.fold(0, (s, e) => s + e.amountNum);
  double get _totalDiscount => _items.fold(0, (s, e) => s + e.discountAmt);
  double get _totalPaid => _items.fold(0, (s, e) => s + e.paymentNum);
  double get _totalNet => _items.fold(0, (s, e) => s + e.net);
  double get _totalDue =>
      (_totalNet - _totalPaid).clamp(0, double.infinity).toDouble();

  String _rupee(double v) =>
      '₹${v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2)}';

  Future<void> _clearDue() async {
    if (_totalDue <= 0.01 || _saving) return;
    final choice = await showDialog<_ClearDueChoice>(
      context: context,
      builder: (context) =>
          _ClearDueDialog(title: _title, dueAmount: _totalDue, accent: _accent),
    );
    if (choice == null || !mounted) return;

    setState(() {
      final cleared = <_ItemRow>[];
      for (final item in _items) {
        final due = item.dueNum;
        if (due <= 0.01) {
          cleared.add(item);
          continue;
        }

        // Keep the original receipt separate. This makes a partial ₹500 Lab
        // payment of ₹200 Cash + ₹300 Online display as two paid records.
        if (item.paymentNum > 0.01) {
          cleared.add(
            item.paymentPortion(
              amount: item.paymentNum,
              paymentMode: choice.paymentMode,
              transactionId: choice.transactionId,
              keepOriginalPaymentDetails: true,
            ),
          );
          cleared.add(
            item.paymentPortion(
              amount: due,
              paymentMode: choice.paymentMode,
              transactionId: choice.transactionId,
              keepOriginalPaymentDetails: false,
            ),
          );
        } else {
          item.payment = item._fmtAmt(item.net);
          item.payType = choice.paymentMode;
          item.txnId = choice.transactionId;
          item.syncStatus();
          cleared.add(item);
        }
      }
      _items
        ..clear()
        ..addAll(cleared);
    });
    _toast('Due cleared via ${choice.paymentMode}. Tap Save to update.');
  }

  Future<void> _save() async {
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      item.syncStatus();
      final paid = item.paymentNum;
      final mode = item.payType.trim();
      if (paid > 0 && mode.isEmpty) {
        _toast('Please select Payment Type for item ${i + 1}');
        return;
      }
      if (mode.isNotEmpty && paid <= 0) {
        _toast('Please enter Paid Amount for item ${i + 1}');
        return;
      }
    }

    final bookingId = widget.patient.bookingId.trim();
    if (bookingId.isEmpty) {
      _toast('Booking id missing');
      return;
    }

    setState(() => _saving = true);
    try {
      final booking = Map<String, dynamic>.from(widget.patient.bookingData);
      final itemPayload = _items.map((e) => e.toPayload(_category)).toList();
      final categoryPaid = _items.fold<double>(0, (s, e) => s + e.paymentNum);

      final existingServices = () {
        final s = booking['services'] ?? booking['serviceItems'];
        if (s is! List) return <Map<String, dynamic>>[];
        return s
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }();

      List<Map<String, dynamic>> services;
      List<Map<String, dynamic>> labItems;
      List<Map<String, dynamic>> medicineItems;
      double labTotal;
      double medicineTotal;

      final oldLab = booking['labItems'] is List
          ? (booking['labItems'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      final oldMed = booking['medicineItems'] is List
          ? (booking['medicineItems'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];

      if (widget.kind == OpAmountItemKind.clinic) {
        final nonClinic = existingServices.where((s) {
          final cat = (s['category'] ?? '').toString().toLowerCase();
          return cat == 'lab' || cat == 'pharmacy';
        }).toList();
        services = [...itemPayload, ...nonClinic];
        labItems = oldLab;
        medicineItems = oldMed;
        labTotal = double.tryParse('${booking['labTotal'] ?? 0}') ?? 0;
        medicineTotal =
            double.tryParse('${booking['medicineTotal'] ?? 0}') ?? 0;
      } else if (widget.kind == OpAmountItemKind.lab) {
        services = existingServices;
        labItems = itemPayload;
        medicineItems = oldMed;
        labTotal = _totalNet;
        medicineTotal =
            double.tryParse('${booking['medicineTotal'] ?? 0}') ?? 0;
      } else {
        services = existingServices;
        labItems = oldLab;
        medicineItems = itemPayload;
        labTotal = double.tryParse('${booking['labTotal'] ?? 0}') ?? 0;
        medicineTotal = _totalNet;
      }

      final oldCat = booking['categoryPayment'] is Map
          ? Map<String, dynamic>.from(booking['categoryPayment'] as Map)
          : <String, dynamic>{};
      final categoryPayment = {
        'clinic': {
          'paidAmount': widget.kind == OpAmountItemKind.clinic
              ? categoryPaid
              : (double.tryParse(
                      '${(oldCat['clinic'] is Map ? oldCat['clinic']['paidAmount'] : 0) ?? 0}',
                    ) ??
                    0),
        },
        'lab': {
          'paidAmount': widget.kind == OpAmountItemKind.lab
              ? categoryPaid
              : (double.tryParse(
                      '${(oldCat['lab'] is Map ? oldCat['lab']['paidAmount'] : 0) ?? 0}',
                    ) ??
                    0),
        },
        'pharmacy': {
          'paidAmount': widget.kind == OpAmountItemKind.pharmacy
              ? categoryPaid
              : (double.tryParse(
                      '${(oldCat['pharmacy'] is Map ? oldCat['pharmacy']['paidAmount'] : 0) ?? 0}',
                    ) ??
                    0),
        },
      };

      final clinicPaid = (categoryPayment['clinic']!['paidAmount'] as num)
          .toDouble();
      final labPaid = (categoryPayment['lab']!['paidAmount'] as num).toDouble();
      final pharmPaid = (categoryPayment['pharmacy']!['paidAmount'] as num)
          .toDouble();
      final totalPaid = clinicPaid + labPaid + pharmPaid;

      double servicesSub = 0;
      for (final s in services) {
        final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
        final disc = double.tryParse('${s['discount'] ?? 0}') ?? 0;
        final dType = '${s['discountType'] ?? '₹'}';
        final da = dType.contains('%') ? price * disc / 100 : disc;
        servicesSub += (price - da).clamp(0, double.infinity);
      }
      final subtotal = servicesSub + labTotal + medicineTotal;
      final clinicHasItemDisc = services.any((s) {
        final cat = (s['category'] ?? '').toString().toLowerCase();
        if (cat == 'lab' || cat == 'pharmacy') return false;
        return (double.tryParse('${s['discount'] ?? 0}') ?? 0) > 0;
      });
      final bookDiscRaw = double.tryParse('${booking['discount'] ?? 0}') ?? 0;
      final bookDiscType = '${booking['discountType'] ?? '₹'}';
      final keepBookDisc = bookDiscRaw > 0 && !clinicHasItemDisc;
      final discAmt = !keepBookDisc
          ? 0.0
          : (bookDiscType.contains('%')
                ? subtotal * bookDiscRaw / 100
                : bookDiscRaw);
      final payable = (subtotal - discAmt).clamp(0, double.infinity).toDouble();
      // Due = sum of item dues (React getBookingPaidInfo), not payable - paid alone
      double itemDueSum = 0;
      for (final s in [...services, ...labItems, ...medicineItems]) {
        final price = double.tryParse('${s['price'] ?? 0}') ?? 0;
        final disc = double.tryParse('${s['discount'] ?? 0}') ?? 0;
        final dType = '${s['discountType'] ?? '₹'}';
        final da = dType.contains('%') ? price * disc / 100 : disc;
        final net = (price - da).clamp(0, double.infinity).toDouble();
        final paid = double.tryParse('${s['paidAmount'] ?? 0}') ?? 0;
        final due = s['dueAmount'] != null
            ? (double.tryParse('${s['dueAmount']}') ?? 0)
            : (net - paid).clamp(0, double.infinity).toDouble();
        itemDueSum += due.clamp(0, double.infinity);
      }
      final balance = itemDueSum > 0
          ? itemDueSum
          : (payable - totalPaid).clamp(0, double.infinity).toDouble();
      final payStatus = payable <= 0
          ? 'Due'
          : balance <= 0.01 && totalPaid > 0
          ? 'Paid'
          : totalPaid > 0
          ? 'Partial'
          : 'Due';

      final payload = <String, dynamic>{
        ...booking,
        'serviceItems': services,
        'services': services,
        'labItems': labItems,
        'labTotal': labTotal,
        'medicineItems': medicineItems,
        'medicineTotal': medicineTotal,
        'categoryPayment': categoryPayment,
        'partialAmount': totalPaid,
        'amountPaid': payStatus == 'Paid'
            ? payable
            : (payStatus == 'Partial' ? totalPaid : 0),
        'balanceAmount': balance,
        'subtotal': subtotal,
        'discount': keepBookDisc ? bookDiscRaw : 0,
        'discountType': keepBookDisc
            ? (bookDiscType.contains('%') ? '%' : '₹')
            : '₹',
        'finalPayable': payable,
        'finalPayableAmount': payable,
        'grandTotal': payable,
        'totalAmount': payable,
        'paymentStatus': payStatus,
        'isOP': true,
        'status': booking['status'] ?? 'confirmed',
      };
      payload.remove('_id');
      payload.remove('id');
      payload.remove('createdAt');
      payload.remove('updatedAt');
      payload.remove('__v');

      await _remote.updateOp(bookingId: bookingId, payload: payload);
      if (!mounted) return;

      final updatedData = Map<String, dynamic>.from(booking)
        ..addAll(payload)
        ..['_id'] = bookingId;
      final updated =
          OpWalkinPatientUi.fromJson(
            updatedData,
            index: widget.patient.index,
          ).copyWith(
            invoiceUrl: widget.patient.invoiceUrl,
            prescriptionUrl: widget.patient.prescriptionUrl,
          );

      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, updated);
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.primary,
          content: Text(
            '$_title updated (${_items.length})',
            style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: OpColors.red,
        content: Text(
          msg,
          style: portalText(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final maxH = (screenH * 0.90 - bottomInset).clamp(280.0, screenH * 0.90);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        decoration: const BoxDecoration(
          color: _sheetBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 8, 12, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF231D46), Color(0xFF2C2558)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(_icon, size: 15, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _title,
                          style: portalText(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _saving ? null : () => Navigator.pop(context),
                        child: Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: portalText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '${p.age} Yrs / ${p.gender}',
                        style: portalText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFFD0CCEA),
                        ),
                      ),
                      if (p.phone.isNotEmpty) ...[
                        Text(
                          '  •  ',
                          style: portalText(
                            fontSize: 11.5,
                            color: const Color(0xFFA7A1CC),
                          ),
                        ),
                        const Icon(
                          Icons.phone_in_talk_rounded,
                          size: 12,
                          color: Color(0xFFD0CCEA),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          p.phone,
                          style: portalText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFD0CCEA),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: _listScroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE7EAF2)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x070F172A),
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
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF1F6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 15,
                                color: Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _addSectionTitle,
                              style: portalText(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_isClinic) ...[
                          TextField(
                            controller: _addName,
                            onChanged: _onClinicSearchChanged,
                            style: portalText(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: OpColors.heading,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search or type service name...',
                              hintStyle: portalText(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 18,
                                color: Color(0xFF94A3B8),
                              ),
                              suffixIcon: _loadingServices
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : (_addName.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 18,
                                              color: Color(0xFF94A3B8),
                                            ),
                                            onPressed: () {
                                              _addName.clear();
                                              _addAmount.clear();
                                              _pendingServiceId = '';
                                              _onClinicSearchChanged('');
                                            },
                                          )
                                        : null),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFC),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: _accent,
                                  width: 1.3,
                                ),
                              ),
                            ),
                          ),
                          if (_showSuggestions && _suggestions.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FBFF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (
                                    var i = 0;
                                    i < _suggestions.length;
                                    i++
                                  ) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        color: Color(0xFFE8EEF8),
                                      ),
                                    Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () => _fillFromSuggestion(
                                          _suggestions[i],
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.medical_services_outlined,
                                                size: 16,
                                                color: OpColors.blue,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  _suggestions[i].name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: portalText(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: OpColors.heading,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '₹${_suggestions[i].price}',
                                                style: portalText(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: OpColors.green,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _addAmount,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[\d.]'),
                                    ),
                                  ],
                                  style: portalText(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: OpColors.heading,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Price (₹)',
                                    hintStyle: portalText(
                                      fontSize: 13,
                                      color: const Color(0xFF64748B),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF9FAFC),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: _accent,
                                        width: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Material(
                                color: OpColors.primary,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  onTap: (_saving || _adding)
                                      ? null
                                      : () => _addItem(),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: _adding
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Add',
                                                style: portalText(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _addAmount,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[\d.]'),
                                    ),
                                  ],
                                  style: portalText(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: OpColors.heading,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Enter amount (₹)',
                                    hintStyle: portalText(
                                      fontSize: 13,
                                      color: const Color(0xFF64748B),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF9FAFC),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: _accent,
                                        width: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Material(
                                color: OpColors.primary,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  onTap: _saving ? null : () => _addItem(),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Add',
                                          style: portalText(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.kind == OpAmountItemKind.lab) ...[
                                const SizedBox(width: 8),
                                Tooltip(
                                  message: 'Home Collection',
                                  child: Material(
                                    color: const Color(0xFFF5F3FF),
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      onTap: _saving
                                          ? null
                                          : _pickHomeCollectionAmount,
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        height: 44,
                                        width: 46,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFC4B5FD),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.home_work_outlined,
                                          color: OpColors.purple,
                                          size: 19,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  if (_items.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 30,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE7EAF2)),
                      ),
                      child: Text(
                        _isClinic
                            ? 'No clinic services yet. Search above and tap Add.'
                            : 'No items yet. Enter amount above and tap Add.',
                        textAlign: TextAlign.center,
                        style: portalText(
                          fontSize: 13,
                          color: OpColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < _items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _ItemCard(
                        key: ObjectKey(_items[i]),
                        index: i + 1,
                        item: _items[i],
                        locked: _items[i].wasPaid && !_isAdmin,
                        onChanged: () => setState(() {
                          _items[i].syncStatus();
                        }),
                        onRemove: () => setState(() => _items.removeAt(i)),
                      ),
                    ],
                ],
              ),
            ),

            Container(
              padding: EdgeInsets.fromLTRB(14, 10, 14, 12 + bottomSafe),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE7EAF2))),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0D0F172A),
                    blurRadius: 12,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F6FA),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryCell(
                            label: 'TOTAL',
                            value: _rupee(_totalAmount),
                            labelColor: const Color(0xFF64748B),
                            valueColor: _navy,
                          ),
                        ),
                        _SummaryDivider(),
                        Expanded(
                          child: _SummaryCell(
                            label: 'DISC',
                            value: _rupee(_totalDiscount),
                            labelColor: const Color(0xFF64748B),
                            valueColor: const Color(0xFFEF4444),
                          ),
                        ),
                        _SummaryDivider(),
                        Expanded(
                          child: _SummaryCell(
                            label: 'PAID',
                            value: _rupee(_totalPaid),
                            labelColor: const Color(0xFF64748B),
                            valueColor: const Color(0xFF059669),
                          ),
                        ),
                        _SummaryDivider(),
                        Expanded(
                          child: _SummaryCell(
                            label: 'DUE',
                            value: _rupee(_totalDue),
                            labelColor: const Color(0xFFEF4444),
                            valueColor: const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_totalDue > 0.01) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _saving ? null : _clearDue,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                            ),
                            label: Text(
                              'Clear Due',
                              style: portalText(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: _totalDue > 0.01 ? 2 : 1,
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _navy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: _saving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              _saving
                                  ? 'Saving...'
                                  : '$_saveLabel (${_items.length})',
                              style: portalText(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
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
    );
  }
}

class _HomeCollectionDialog extends StatelessWidget {
  const _HomeCollectionDialog();

  @override
  Widget build(BuildContext context) => Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.home_work_outlined,
                  color: OpColors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Home Collection',
                  style: portalText(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF312E81),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Select a collection charge. You can edit the amount in the Lab item afterwards.',
            style: portalText(
              fontSize: 12.5,
              height: 1.35,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
            children: [150, 200, 300, 400]
                .map(
                  (amount) => OutlinedButton(
                    onPressed: () => Navigator.pop(context, '$amount'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: OpColors.purple,
                      backgroundColor: const Color(0xFFFAF8FF),
                      side: const BorderSide(color: Color(0xFFC4B5FD)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      '₹$amount',
                      style: portalText(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    ),
  );
}

class _ClearDueDialog extends StatefulWidget {
  const _ClearDueDialog({
    required this.title,
    required this.dueAmount,
    required this.accent,
  });

  final String title;
  final double dueAmount;
  final Color accent;

  @override
  State<_ClearDueDialog> createState() => _ClearDueDialogState();
}

class _PaymentModeOption extends StatelessWidget {
  const _PaymentModeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? const Color(0xFF059669)
                  : const Color(0xFF64748B),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: portalText(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: selected
                    ? const Color(0xFF047857)
                    : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ClearDueDialogState extends State<_ClearDueDialog> {
  final _transactionId = TextEditingController();
  String _paymentMode = 'Cash';

  bool get _needsTransaction =>
      _paymentMode == 'Online' ||
      _paymentMode == 'Card' ||
      _paymentMode == 'UPI';

  String _money(double value) =>
      '₹${value == value.roundToDouble() ? value.toInt() : value.toStringAsFixed(2)}';

  @override
  void dispose() {
    _transactionId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, minHeight: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Clear Due Payment',
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.title,
                          style: portalText(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Due Amount',
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                    Text(
                      _money(widget.dueAmount),
                      style: portalText(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'SELECT PAYMENT TYPE',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF475569),
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 7),
              DropdownButtonFormField<String>(
                initialValue: _paymentMode,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: Color(0xFF059669),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF10B981),
                      width: 1.4,
                    ),
                  ),
                ),
                items: const ['Cash', 'Online', 'Card', 'UPI']
                    .map(
                      (mode) => DropdownMenuItem(
                        value: mode,
                        child: Text(
                          mode,
                          style: portalText(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _paymentMode = value ?? 'Cash'),
              ),
              if (_needsTransaction) ...[
                const SizedBox(height: 16),
                Text(
                  'TRANSACTION ID',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF475569),
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 7),
                TextField(
                  controller: _transactionId,
                  decoration: InputDecoration(
                    hintText: 'Enter transaction ID (optional)',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(
                    context,
                    _ClearDueChoice(
                      paymentMode: _paymentMode,
                      transactionId: _transactionId.text.trim(),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: const Text('Confirm & Clear'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: portalText(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: labelColor,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: portalText(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: const Color(0xFFE2E8F0));
  }
}

class _ItemCard extends StatefulWidget {
  const _ItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    required this.onRemove,
    this.locked = false,
  });

  final int index;
  final _ItemRow item;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final bool locked;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  static const _payModes = ['Cash', 'Online', 'Card', 'Wallet', 'Credit Card'];

  late final TextEditingController _amount;
  late final TextEditingController _discount;
  late final TextEditingController _payment;
  late final TextEditingController _txn;

  _ItemRow get item => widget.item;

  IconData _paymentIcon(String mode) => switch (mode) {
    'Cash' => Icons.payments_outlined,
    'Online' => Icons.language_rounded,
    'Card' || 'Credit Card' => Icons.credit_card_rounded,
    'Wallet' => Icons.account_balance_wallet_outlined,
    _ => Icons.payments_outlined,
  };

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: item.amount);
    _discount = TextEditingController(text: item.discount);
    _payment = TextEditingController(text: item.payment);
    _txn = TextEditingController(text: item.txnId);
  }

  @override
  void dispose() {
    _amount.dispose();
    _discount.dispose();
    _payment.dispose();
    _txn.dispose();
    super.dispose();
  }

  void _applyPaymentText() {
    final t = item.payment;
    if (_payment.text != t) _payment.text = t;
  }

  void _onFinancialChanged() {
    final prevNet = item.net;
    item.amount = _amount.text.trim().isEmpty ? '0' : _amount.text;
    item.discount = _discount.text.trim().isEmpty ? '0' : _discount.text;
    item.syncPaidOnFinancialChange(prevNet: prevNet);
    _applyPaymentText();
    setState(() {});
    widget.onChanged();
  }

  void _setDiscType(String type) {
    if (item.discType == type) return;
    final prevNet = item.net;
    item.discType = type;
    if (type == '%' && item.discountNum > 100) {
      item.discount = '100';
      _discount.text = '100';
    }
    item.syncPaidOnFinancialChange(prevNet: prevNet);
    _applyPaymentText();
    setState(() {});
    widget.onChanged();
  }

  void _clearPayType() {
    setState(() {
      item.payType = '';
      item.syncStatus();
    });
    widget.onChanged();
  }

  void _onPaymentChanged() {
    item.payment = _payment.text;
    item.syncStatus();
    setState(() {});
    widget.onChanged();
  }

  Future<void> _pickPayType() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            16 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Select payment type',
                style: portalText(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Choose how this item was paid',
                style: portalText(fontSize: 12, color: const Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in _payModes)
                    SizedBox(
                      width: (MediaQuery.sizeOf(ctx).width - 48) / 2,
                      child: _PaymentModeOption(
                        label: m,
                        icon: _paymentIcon(m),
                        selected: item.payType == m,
                        onTap: () => Navigator.pop(ctx, m),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (selected == null) return;
    setState(() {
      item.payType = selected;
      if (item.paymentNum <= 0 && item.net > 0) {
        item.payment = item._fmtAmt(item.net);
        _applyPaymentText();
      }
      item.syncStatus();
    });
    widget.onChanged();
  }

  Color get _statusColor {
    switch (item.status) {
      case 'Paid':
        return const Color(0xFF059669);
      case 'Partial':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFFEF4444);
    }
  }

  Color get _statusBg {
    switch (item.status) {
      case 'Paid':
        return const Color(0xFFECFDF5);
      case 'Partial':
        return const Color(0xFFFEF3C7);
      default:
        return const Color(0xFFFFF5F5);
    }
  }

  Color get _statusBorder {
    switch (item.status) {
      case 'Paid':
        return const Color(0xFF6EE7B7);
      case 'Partial':
        return const Color(0xFFFDE68A);
      default:
        return const Color(0xFFFECACA);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPay = item.payType.trim().isNotEmpty;
    final locked = widget.locked;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EAF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x070F172A),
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
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F0F8),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${widget.index}',
                  style: portalText(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  initialValue: item.name,
                  enabled: !locked,
                  onChanged: (v) {
                    item.name = v;
                    widget.onChanged();
                  },
                  style: portalText(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: locked
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF0F172A),
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (locked)
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: Color(0xFFCBD5E1),
                )
              else
                GestureDetector(
                  onTap: widget.onRemove,
                  child: const Icon(
                    Icons.remove_circle_rounded,
                    size: 20,
                    color: Color(0xFFEF4444),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'AMOUNT',
                  child: _CtrlField(
                    controller: _amount,
                    keyboard: TextInputType.number,
                    enabled: !locked,
                    onChanged: (_) => _onFinancialChanged(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LabeledField(
                  label: 'DISC.',
                  child: _CtrlField(
                    controller: _discount,
                    keyboard: TextInputType.number,
                    enabled: !locked,
                    onChanged: (_) => _onFinancialChanged(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LabeledField(
                  label: 'DISC TYPE',
                  child: Row(
                    children: [
                      Expanded(
                        child: _TypeChip(
                          label: '₹',
                          selected: item.discType != '%',
                          enabled: !locked,
                          onTap: () => _setDiscType('₹'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TypeChip(
                          label: '%',
                          selected: item.discType == '%',
                          enabled: !locked,
                          onTap: () => _setDiscType('%'),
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
                child: _LabeledField(
                  label: 'PAYMENT',
                  child: _CtrlField(
                    controller: _payment,
                    keyboard: TextInputType.number,
                    textColor: const Color(0xFF059669),
                    fontWeight: FontWeight.w700,
                    enabled: !locked,
                    onChanged: (_) => _onPaymentChanged(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LabeledField(
                  label: 'PAY TYPE',
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: locked ? null : _pickPayType,
                        child: Container(
                          height: 40,
                          width: double.infinity,
                          padding: EdgeInsets.only(
                            left: 10,
                            right: hasPay && !locked ? 28 : 10,
                          ),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: locked
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFF9FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: hasPay && !locked
                                  ? OpColors.primary.withValues(alpha: 0.35)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  hasPay ? item.payType : 'Choose...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: locked
                                        ? const Color(0xFF94A3B8)
                                        : hasPay
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                              if (!hasPay && !locked)
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: Color(0xFF94A3B8),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (hasPay && !locked)
                        Positioned(
                          top: -6,
                          right: -6,
                          child: GestureDetector(
                            onTap: _clearPayType,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LabeledField(
                  label: 'STATUS',
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _statusBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _statusBorder),
                    ),
                    child: Text(
                      item.status,
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: _statusColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _LabeledField(
                  label: 'TRANSACTION ID',
                  child: _CtrlField(
                    controller: _txn,
                    hint: 'Txn ID',
                    enabled: !locked,
                    onChanged: (v) {
                      item.txnId = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledField(
                  label: 'DUE',
                  labelColor: const Color(0xFFEF4444),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF5F5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '₹${item.dueNum.toStringAsFixed(0)}',
                        style: portalText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFEF4444),
                        ),
                      ),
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

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: !enabled
              ? const Color(0xFFF1F5F9)
              : selected
              ? OpColors.primary
              : const Color(0xFFF9FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: !enabled
                ? const Color(0xFFE2E8F0)
                : selected
                ? OpColors.primary
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: portalText(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: !enabled
                ? const Color(0xFF94A3B8)
                : selected
                ? Colors.white
                : const Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.labelColor = const Color(0xFF64748B),
  });

  final String label;
  final Widget child;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: portalText(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: labelColor,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

class _CtrlField extends StatelessWidget {
  const _CtrlField({
    required this.controller,
    required this.onChanged,
    this.hint,
    this.keyboard,
    this.textColor = const Color(0xFF0F172A),
    this.fontWeight = FontWeight.w600,
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? hint;
  final TextInputType? keyboard;
  final Color textColor;
  final FontWeight fontWeight;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        enabled: enabled,
        onChanged: onChanged,
        style: portalText(
          fontSize: 13,
          fontWeight: fontWeight,
          color: enabled ? textColor : const Color(0xFF94A3B8),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: portalText(fontSize: 12.5, color: const Color(0xFF64748B)),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          filled: true,
          fillColor: enabled
              ? const Color(0xFFF9FAFC)
              : const Color(0xFFF1F5F9),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF231D46), width: 1.2),
          ),
        ),
      ),
    );
  }
}
