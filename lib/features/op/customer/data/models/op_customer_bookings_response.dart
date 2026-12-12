class OpCustomerCategoryStat {
  const OpCustomerCategoryStat({
    this.total = 0,
    this.cash = 0,
    this.online = 0,
    this.wallet = 0,
    this.pending = 0,
    this.footFall = 0,
    this.referralPayable = 0,
  });

  final num total;
  final num cash;
  final num online;
  final num wallet;
  final num pending;
  final num footFall;
  final num referralPayable;

  factory OpCustomerCategoryStat.fromJson(Map<String, dynamic>? json) {
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    return OpCustomerCategoryStat(
      total: n(json?['total']),
      cash: n(json?['cash']),
      online: n(json?['online']),
      wallet: n(json?['wallet']),
      pending: n(json?['pending']),
      footFall: n(json?['footFall']),
      referralPayable: n(json?['referralPayable']),
    );
  }
}

class OpCustomerBookingStats {
  const OpCustomerBookingStats({
    this.totalPatients = 0,
    this.paid = 0,
    this.partial = 0,
    this.pending = 0,
    this.totalRevenue = 0,
    this.totalReferralPayable = 0,
    this.referralPayoutPct = 0,
  });

  final int totalPatients;
  final int paid;
  final int partial;
  final int pending;
  final num totalRevenue;
  final num totalReferralPayable;
  final num referralPayoutPct;

  factory OpCustomerBookingStats.fromJson(Map<String, dynamic>? json) {
    int i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    return OpCustomerBookingStats(
      totalPatients: i(json?['totalPatients']),
      paid: i(json?['paid']),
      partial: i(json?['partial']),
      pending: i(json?['pending']),
      totalRevenue: n(json?['totalRevenue']),
      totalReferralPayable: n(json?['totalReferralPayable']),
      referralPayoutPct: n(json?['referralPayoutPct']),
    );
  }
}

class OpCustomerBookingsResponse {
  const OpCustomerBookingsResponse({
    required this.bookings,
    required this.stats,
    required this.service,
    required this.lab,
    required this.pharmacy,
    required this.fees,
    required this.count,
  });

  final List<Map<String, dynamic>> bookings;
  final OpCustomerBookingStats stats;
  final OpCustomerCategoryStat service;
  final OpCustomerCategoryStat lab;
  final OpCustomerCategoryStat pharmacy;
  final OpCustomerCategoryStat fees;
  final int count;

  factory OpCustomerBookingsResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['bookings'];
    final bookings = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final cats = json['categoryBreakdown'];
    final catMap = cats is Map<String, dynamic> ? cats : null;
    final count = json['count'];
    return OpCustomerBookingsResponse(
      bookings: bookings,
      stats: OpCustomerBookingStats.fromJson(
        json['stats'] is Map<String, dynamic>
            ? json['stats'] as Map<String, dynamic>
            : null,
      ),
      service: OpCustomerCategoryStat.fromJson(
        catMap?['service'] is Map<String, dynamic>
            ? catMap!['service'] as Map<String, dynamic>
            : null,
      ),
      lab: OpCustomerCategoryStat.fromJson(
        catMap?['lab'] is Map<String, dynamic>
            ? catMap!['lab'] as Map<String, dynamic>
            : null,
      ),
      pharmacy: OpCustomerCategoryStat.fromJson(
        catMap?['pharmacy'] is Map<String, dynamic>
            ? catMap!['pharmacy'] as Map<String, dynamic>
            : null,
      ),
      fees: OpCustomerCategoryStat.fromJson(
        catMap?['fees'] is Map<String, dynamic>
            ? catMap!['fees'] as Map<String, dynamic>
            : null,
      ),
      count: count is num ? count.toInt() : bookings.length,
    );
  }

  /// Aggregate category/stats from a booking subset (e.g. customer vs doctor tab).
  static ({
    OpCustomerBookingStats stats,
    OpCustomerCategoryStat service,
    OpCustomerCategoryStat lab,
    OpCustomerCategoryStat pharmacy,
    OpCustomerCategoryStat fees,
  }) aggregate(List<Map<String, dynamic>> bookings) {
    final service = _CatAgg();
    final lab = _CatAgg();
    final pharmacy = _CatAgg();
    final fees = _CatAgg();
    var paid = 0;
    var partial = 0;
    var pending = 0;
    num totalRevenue = 0;
    num totalPayable = 0;

    for (final json in bookings) {
      final payRaw = '${json['paymentStatus'] ?? ''}'.toUpperCase();
      if (payRaw.contains('PARTIAL')) {
        partial++;
      } else if (payRaw.contains('UNPAID') ||
          payRaw.contains('PENDING') ||
          payRaw == 'DUE' ||
          payRaw.isEmpty) {
        pending++;
      } else if (payRaw.contains('PAID')) {
        paid++;
      } else {
        pending++;
      }

      final revenue = _n(json['finalPayable'] ?? json['totalAmount']);
      final payable = _n(json['partnerPayable']);
      totalRevenue += revenue;
      totalPayable += payable;

      final payType = '${json['paymentType'] ?? 'cash'}'.toLowerCase();
      final balance = _n(json['balanceAmount']);
      _addCat(
        service,
        amount: _n(json['serviceAmount']),
        payable: _n(json['servicePayable']),
        payType: payType,
        balance: balance,
        revenue: revenue,
      );
      _addCat(
        lab,
        amount: _n(json['labAmount'] ?? json['labTotal']),
        payable: _n(json['labPayable']),
        payType: payType,
        balance: balance,
        revenue: revenue,
      );
      _addCat(
        pharmacy,
        amount: _n(json['pharmacyAmount'] ?? json['medicineTotal']),
        payable: _n(json['pharmacyPayable']),
        payType: payType,
        balance: balance,
        revenue: revenue,
      );
      _addCat(
        fees,
        amount: _n(json['feesAmount']),
        payable: _n(json['feesPayable']),
        payType: payType,
        balance: balance,
        revenue: revenue,
      );
    }

    final payoutPct =
        totalRevenue <= 0 ? 0 : (totalPayable / totalRevenue) * 100;

    return (
      stats: OpCustomerBookingStats(
        totalPatients: bookings.length,
        paid: paid,
        partial: partial,
        pending: pending,
        totalRevenue: totalRevenue,
        totalReferralPayable: totalPayable,
        referralPayoutPct: payoutPct,
      ),
      service: service.toStat(),
      lab: lab.toStat(),
      pharmacy: pharmacy.toStat(),
      fees: fees.toStat(),
    );
  }

  static num _n(dynamic value) {
    if (value is num) return value;
    return num.tryParse('$value') ?? 0;
  }

  static void _addCat(
    _CatAgg agg, {
    required num amount,
    required num payable,
    required String payType,
    required num balance,
    required num revenue,
  }) {
    if (amount <= 0 && payable <= 0) return;
    final value = amount > 0 ? amount : 0;
    agg.total += value;
    agg.referralPayable += payable;
    if (value > 0) agg.footFall += 1;

    final pendingShare = revenue > 0 && balance > 0
        ? value * (balance / revenue)
        : 0;
    final collected = value - pendingShare;
    agg.pending += pendingShare;

    if (payType.contains('online') ||
        payType.contains('upi') ||
        payType.contains('card')) {
      agg.online += collected;
    } else if (payType.contains('wallet')) {
      agg.wallet += collected;
    } else {
      agg.cash += collected;
    }
  }
}

class _CatAgg {
  num total = 0;
  num cash = 0;
  num online = 0;
  num wallet = 0;
  num pending = 0;
  num footFall = 0;
  num referralPayable = 0;

  OpCustomerCategoryStat toStat() => OpCustomerCategoryStat(
        total: total,
        cash: cash,
        online: online,
        wallet: wallet,
        pending: pending,
        footFall: footFall,
        referralPayable: referralPayable,
      );
}
