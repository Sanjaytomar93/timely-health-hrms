class OpDashboardStatsData {
  const OpDashboardStatsData({
    this.totalPatients = 0,
    this.active = 0,
    this.inactive = 0,
    this.paid = 0,
    this.partial = 0,
    this.due = 0,
    this.pending = 0,
    this.totalRevenue = 0,
    this.totalCollected = 0,
    this.totalDue = 0,
    this.totalBilled = 0,
  });

  final int totalPatients;
  final int active;
  final int inactive;
  final int paid;
  final int partial;
  final int due;
  final int pending;
  final num totalRevenue;
  final num totalCollected;
  final num totalDue;
  final num totalBilled;

  factory OpDashboardStatsData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpDashboardStatsData();
    return OpDashboardStatsData(
      totalPatients: _asInt(json['totalPatients']),
      active: _asInt(json['active']),
      inactive: _asInt(json['inactive']),
      paid: _asInt(json['paid']),
      partial: _asInt(json['partial']),
      due: _asInt(json['due']),
      pending: _asInt(json['pending']),
      totalRevenue: _asNum(json['totalRevenue']),
      totalCollected: _asNum(json['totalCollected']),
      totalDue: _asNum(json['totalDue']),
      totalBilled: _asNum(json['totalBilled']),
    );
  }
}

class OpDashboardCategoryData {
  const OpDashboardCategoryData({
    this.total = 0,
    this.cash = 0,
    this.online = 0,
    this.card = 0,
    this.insurance = 0,
    this.due = 0,
    this.footFall = 0,
  });

  final num total;
  final num cash;
  final num online;
  final num card;
  final num insurance;
  final num due;
  final int footFall;

  factory OpDashboardCategoryData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpDashboardCategoryData();
    return OpDashboardCategoryData(
      total: _asNum(json['total']),
      cash: _asNum(json['cash']),
      online: _asNum(json['online']),
      card: _asNum(json['card']),
      insurance: _asNum(json['insurance']),
      due: _asNum(json['due']),
      footFall: _asInt(json['footFall']),
    );
  }
}

class OpDashboardCategoryBreakdown {
  const OpDashboardCategoryBreakdown({
    this.clinic = const OpDashboardCategoryData(),
    this.lab = const OpDashboardCategoryData(),
    this.pharmacy = const OpDashboardCategoryData(),
  });

  final OpDashboardCategoryData clinic;
  final OpDashboardCategoryData lab;
  final OpDashboardCategoryData pharmacy;

  factory OpDashboardCategoryBreakdown.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpDashboardCategoryBreakdown();
    return OpDashboardCategoryBreakdown(
      clinic: OpDashboardCategoryData.fromJson(
        json['clinic'] as Map<String, dynamic>?,
      ),
      lab: OpDashboardCategoryData.fromJson(
        json['lab'] as Map<String, dynamic>?,
      ),
      pharmacy: OpDashboardCategoryData.fromJson(
        json['pharmacy'] as Map<String, dynamic>?,
      ),
    );
  }
}

class OpDashboardChartSlice {
  const OpDashboardChartSlice({
    required this.name,
    required this.value,
    this.colorHex = '',
  });

  final String name;
  final int value;
  final String colorHex;

  factory OpDashboardChartSlice.fromJson(Map<String, dynamic> json) {
    return OpDashboardChartSlice(
      name: '${json['name'] ?? ''}',
      value: _asInt(json['value']),
      colorHex: '${json['color'] ?? ''}',
    );
  }
}

class OpDashboardTrendDay {
  const OpDashboardTrendDay({
    required this.month,
    this.clinicRevenue = 0,
    this.labRevenue = 0,
    this.pharmacyRevenue = 0,
    this.totalRevenue = 0,
  });

  final String month;
  final num clinicRevenue;
  final num labRevenue;
  final num pharmacyRevenue;
  final num totalRevenue;

  factory OpDashboardTrendDay.fromJson(Map<String, dynamic> json) {
    return OpDashboardTrendDay(
      month: '${json['month'] ?? ''}',
      clinicRevenue: _asNum(json['clinicRevenue']),
      labRevenue: _asNum(json['labRevenue']),
      pharmacyRevenue: _asNum(json['pharmacyRevenue']),
      totalRevenue: _asNum(json['totalRevenue']),
    );
  }
}

class OpDashboardTrendData {
  const OpDashboardTrendData({
    this.monthLabel = '',
    this.daysData = const [],
    this.totalMonthPatients = 0,
    this.totalMonthRevenue = 0,
    this.peakDay = '-',
  });

  final String monthLabel;
  final List<OpDashboardTrendDay> daysData;
  final int totalMonthPatients;
  final num totalMonthRevenue;
  final String peakDay;

  factory OpDashboardTrendData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpDashboardTrendData();
    final raw = json['daysData'];
    final days = raw is List
        ? raw
            .whereType<Map>()
            .map((e) => OpDashboardTrendDay.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <OpDashboardTrendDay>[];
    return OpDashboardTrendData(
      monthLabel: '${json['monthLabel'] ?? ''}',
      daysData: days,
      totalMonthPatients: _asInt(json['totalMonthPatients']),
      totalMonthRevenue: _asNum(json['totalMonthRevenue']),
      peakDay: '${json['peakDay'] ?? '-'}',
    );
  }
}

class OpDashboardExtras {
  const OpDashboardExtras({
    this.reviewedCount = 0,
    this.totalReviewServices = 0,
    this.offersCount = 0,
    this.totalOfferDeduction = 0,
  });

  final int reviewedCount;
  final int totalReviewServices;
  final int offersCount;
  final num totalOfferDeduction;

  factory OpDashboardExtras.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpDashboardExtras();
    return OpDashboardExtras(
      reviewedCount: _asInt(json['reviewedCount']),
      totalReviewServices: _asInt(json['totalReviewServices']),
      offersCount: _asInt(json['offersCount']),
      totalOfferDeduction: _asNum(json['totalOfferDeduction']),
    );
  }
}

class OpDashboardApiResponse {
  const OpDashboardApiResponse({
    required this.success,
    this.stats = const OpDashboardStatsData(),
    this.categoryBreakdown = const OpDashboardCategoryBreakdown(),
    this.genderData = const [],
    this.paymentStatusData = const [],
    this.paymentMethodData = const [],
    this.trend = const OpDashboardTrendData(),
    this.extras = const OpDashboardExtras(),
    this.count = 0,
  });

  final bool success;
  final OpDashboardStatsData stats;
  final OpDashboardCategoryBreakdown categoryBreakdown;
  final List<OpDashboardChartSlice> genderData;
  final List<OpDashboardChartSlice> paymentStatusData;
  final List<OpDashboardChartSlice> paymentMethodData;
  final OpDashboardTrendData trend;
  final OpDashboardExtras extras;
  final int count;

  factory OpDashboardApiResponse.fromJson(Map<String, dynamic> json) {
    List<OpDashboardChartSlice> parseSlices(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => OpDashboardChartSlice.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return OpDashboardApiResponse(
      success: json['success'] == true,
      stats: OpDashboardStatsData.fromJson(
        json['stats'] as Map<String, dynamic>?,
      ),
      categoryBreakdown: OpDashboardCategoryBreakdown.fromJson(
        json['categoryBreakdown'] as Map<String, dynamic>?,
      ),
      genderData: parseSlices(json['genderData']),
      paymentStatusData: parseSlices(json['paymentStatusData']),
      paymentMethodData: parseSlices(json['paymentMethodData']),
      trend: OpDashboardTrendData.fromJson(
        json['trend'] as Map<String, dynamic>?,
      ),
      extras: OpDashboardExtras.fromJson(
        json['extras'] as Map<String, dynamic>?,
      ),
      count: _asInt(json['count']),
    );
  }
}

int _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

num _asNum(dynamic v) {
  if (v is num) return v;
  return num.tryParse('$v') ?? 0;
}
