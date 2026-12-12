class OpRevenueDepartmentData {
  const OpRevenueDepartmentData({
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
  final num footFall;

  factory OpRevenueDepartmentData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpRevenueDepartmentData();
    return OpRevenueDepartmentData(
      total: OpRevenueAnalyticsRow.parseNum(json['total']) ?? 0,
      cash: OpRevenueAnalyticsRow.parseNum(json['cash']) ?? 0,
      online: OpRevenueAnalyticsRow.parseNum(json['online']) ?? 0,
      card: OpRevenueAnalyticsRow.parseNum(json['card']) ?? 0,
      insurance: OpRevenueAnalyticsRow.parseNum(json['insurance']) ?? 0,
      due: OpRevenueAnalyticsRow.parseNum(json['due']) ?? 0,
      footFall: OpRevenueAnalyticsRow.parseNum(json['footFall']) ?? 0,
    );
  }
}

class OpRevenueCategoryBreakdown {
  const OpRevenueCategoryBreakdown({
    this.clinic = const OpRevenueDepartmentData(),
    this.lab = const OpRevenueDepartmentData(),
    this.pharmacy = const OpRevenueDepartmentData(),
  });

  final OpRevenueDepartmentData clinic;
  final OpRevenueDepartmentData lab;
  final OpRevenueDepartmentData pharmacy;

  factory OpRevenueCategoryBreakdown.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OpRevenueCategoryBreakdown();
    return OpRevenueCategoryBreakdown(
      clinic: OpRevenueDepartmentData.fromJson(
        json['clinic'] as Map<String, dynamic>?,
      ),
      lab: OpRevenueDepartmentData.fromJson(
        json['lab'] as Map<String, dynamic>?,
      ),
      pharmacy: OpRevenueDepartmentData.fromJson(
        json['pharmacy'] as Map<String, dynamic>?,
      ),
    );
  }

  num get grandTotal => clinic.total + lab.total + pharmacy.total;
  num get grandCash => clinic.cash + lab.cash + pharmacy.cash;
  num get grandOnline =>
      clinic.online +
      clinic.card +
      lab.online +
      lab.card +
      pharmacy.online +
      pharmacy.card;
  num get grandDue => clinic.due + lab.due + pharmacy.due;
  num get grandFootfall => clinic.footFall + lab.footFall + pharmacy.footFall;
}

class OpRevenueAnalyticsRow {
  const OpRevenueAnalyticsRow({
    required this.date,
    required this.label,
    this.count = 0,
    this.year,
    this.month,
    this.categoryBreakdown = const OpRevenueCategoryBreakdown(),
    this.retailPharmacy = const OpRevenueDepartmentData(),
    this.bankCredit,
    this.cashReceived,
    this.creditedDiff,
    this.diffStatus,
    this.cashDiff,
    this.cashStatus,
    this.savedBy,
    this.reconciledBy,
    this.clinicCashReceived,
    this.labCashReceived,
    this.clinicCashDenominations = const {},
    this.labCashDenominations = const {},
    this.retailCashDenominations = const {},
  });

  final String date;
  final String label;
  final num count;
  final num? year;
  final num? month;
  final OpRevenueCategoryBreakdown categoryBreakdown;
  final OpRevenueDepartmentData retailPharmacy;
  final num? bankCredit;
  final num? cashReceived;
  final num? creditedDiff;
  final String? diffStatus;
  final num? cashDiff;
  final String? cashStatus;
  final String? savedBy;
  final String? reconciledBy;
  final num? clinicCashReceived;
  final num? labCashReceived;
  final Map<int, int> clinicCashDenominations;
  final Map<int, int> labCashDenominations;
  final Map<int, int> retailCashDenominations;

  String get rowKey {
    if (year != null && month != null) {
      return '${year!.toInt()}-${month!.toInt().toString().padLeft(2, '0')}';
    }
    return date.isNotEmpty ? date : label;
  }

  OpRevenueAnalyticsRow copyWith({
    OpRevenueDepartmentData? retailPharmacy,
    String? savedBy,
    String? reconciledBy,
  }) {
    return OpRevenueAnalyticsRow(
      date: date,
      label: label,
      count: count,
      year: year,
      month: month,
      categoryBreakdown: categoryBreakdown,
      retailPharmacy: retailPharmacy ?? this.retailPharmacy,
      bankCredit: bankCredit,
      cashReceived: cashReceived,
      creditedDiff: creditedDiff,
      diffStatus: diffStatus,
      cashDiff: cashDiff,
      cashStatus: cashStatus,
      savedBy: savedBy ?? this.savedBy,
      reconciledBy: reconciledBy ?? this.reconciledBy,
      clinicCashReceived: clinicCashReceived,
      labCashReceived: labCashReceived,
      clinicCashDenominations: clinicCashDenominations,
      labCashDenominations: labCashDenominations,
      retailCashDenominations: retailCashDenominations,
    );
  }

  static Map<int, int> parseDenominations(dynamic raw) {
    if (raw is! List) return const {};
    final out = <int, int>{};
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final denom = parseNum(item['denomination'])?.toInt();
      final qty = parseNum(item['qty'])?.toInt() ?? 0;
      if (denom != null && denom > 0 && qty > 0) {
        out[denom] = qty;
      }
    }
    return out;
  }

  String get formattedDateLabel {
    if (month != null && year != null) {
      const mNames = [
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
        'Dec'
      ];
      final mIdx = month!.toInt() - 1;
      if (mIdx >= 0 && mIdx < 12) {
        return '${mNames[mIdx]} ${year!.toInt()}';
      }
    }
    String dLabel = label.isNotEmpty ? label : date;
    final parts = dLabel.split('-');
    if (parts.length == 3) {
      final yy = parts[0].length >= 4 ? parts[0].substring(2) : parts[0];
      return '${parts[2]}/${parts[1]}/$yy';
    } else if (parts.length == 2) {
      final mInt = int.tryParse(parts[1]);
      if (mInt != null && mInt >= 1 && mInt <= 12) {
        const mNames = [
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
          'Dec'
        ];
        return '${mNames[mInt - 1]} ${parts[0]}';
      }
      final yy = parts[0].length >= 4 ? parts[0].substring(2) : parts[0];
      return '${parts[1]}/$yy';
    }
    return dLabel;
  }

  static num? parseNum(dynamic val) {
    if (val == null) return null;
    if (val is num) return val;
    if (val is String) return num.tryParse(val);
    return null;
  }

  factory OpRevenueAnalyticsRow.fromJson(Map<String, dynamic> json) {
    final rawBankCredit = json['bankCredit'];
    final rawCashReceived = json['cashReceived'];

    num? parsedBankCredit;
    num? parsedCashReceived;
    num? parsedCreditedDiff;
    String? parsedDiffStatus;
    num? parsedCashDiff;
    String? parsedCashStatus;
    String? parsedSavedBy;
    String? parsedReconciledBy;
    num? parsedClinicCashReceived;
    num? parsedLabCashReceived;
    Map<int, int> parsedClinicDenoms = const {};
    Map<int, int> parsedLabDenoms = const {};
    Map<int, int> parsedRetailDenoms = const {};
    OpRevenueDepartmentData parsedRetailPharmacy =
        const OpRevenueDepartmentData();

    if (rawBankCredit is Map<String, dynamic>) {
      parsedBankCredit = parseNum(rawBankCredit['bankCredit']);
      parsedCashReceived =
          parseNum(rawBankCredit['cashReceived']) ?? parseNum(rawCashReceived);
      parsedCreditedDiff = parseNum(rawBankCredit['creditedDiff']);
      parsedDiffStatus = rawBankCredit['diffStatus']?.toString();
      parsedCashDiff = parseNum(rawBankCredit['cashDiff']);
      parsedCashStatus = rawBankCredit['cashStatus']?.toString();
      parsedSavedBy = (rawBankCredit['employeeSubmittedBy'] ??
              rawBankCredit['submittedBy'] ??
              rawBankCredit['savedBy'])
          ?.toString();
      parsedReconciledBy = (rawBankCredit['reconciledBy'] ??
              rawBankCredit['reconciledByName'] ??
              rawBankCredit['reconciled_by'])
          ?.toString();
      parsedClinicCashReceived = parseNum(rawBankCredit['clinicCashReceived']) ??
          parseNum(rawBankCredit['clinicRcvdCashReceived']);
      parsedLabCashReceived = parseNum(rawBankCredit['labCashReceived']) ??
          parseNum(rawBankCredit['labRcvdCashReceived']);
      parsedClinicDenoms = parseDenominations(
        rawBankCredit['clinicCashDenominations'] ??
            rawBankCredit['clinicRcvdCashDenominations'],
      );
      parsedLabDenoms = parseDenominations(
        rawBankCredit['labCashDenominations'] ??
            rawBankCredit['labRcvdCashDenominations'],
      );
      parsedRetailDenoms = parseDenominations(
        rawBankCredit['cashDenominations'] ??
            rawBankCredit['rcvdCashDenominations'],
      );
      if (rawBankCredit['retailPharmacy'] is Map<String, dynamic>) {
        parsedRetailPharmacy = OpRevenueDepartmentData.fromJson(
          rawBankCredit['retailPharmacy'] as Map<String, dynamic>,
        );
      }
    } else {
      parsedBankCredit = parseNum(rawBankCredit);
      parsedCashReceived = parseNum(rawCashReceived);
    }

    parsedSavedBy ??= (json['employeeSubmittedBy'] ??
            json['submittedBy'] ??
            json['savedBy'])
        ?.toString();
    parsedReconciledBy ??= (json['reconciledBy'] ??
            json['reconciledByName'] ??
            json['reconciled_by'])
        ?.toString();

    return OpRevenueAnalyticsRow(
      date: json['date'] as String? ?? '',
      label: json['label'] as String? ?? (json['date'] as String? ?? ''),
      count: parseNum(json['count']) ?? 0,
      year: parseNum(json['year']),
      month: parseNum(json['month']),
      categoryBreakdown: OpRevenueCategoryBreakdown.fromJson(
        json['categoryBreakdown'] as Map<String, dynamic>?,
      ),
      retailPharmacy: parsedRetailPharmacy,
      bankCredit: parsedBankCredit,
      cashReceived: parsedCashReceived,
      creditedDiff: parsedCreditedDiff,
      diffStatus: parsedDiffStatus,
      cashDiff: parsedCashDiff,
      cashStatus: parsedCashStatus,
      savedBy: parsedSavedBy,
      reconciledBy: parsedReconciledBy,
      clinicCashReceived: parsedClinicCashReceived,
      labCashReceived: parsedLabCashReceived,
      clinicCashDenominations: parsedClinicDenoms,
      labCashDenominations: parsedLabDenoms,
      retailCashDenominations: parsedRetailDenoms,
    );
  }
}

class OpRevenueAnalyticsApiResponse {
  const OpRevenueAnalyticsApiResponse({
    this.success = false,
    this.message = '',
    this.count = 0,
    this.categoryBreakdown = const OpRevenueCategoryBreakdown(),
    this.rows = const [],
    this.bankCredit,
    this.cashReceived,
    this.topRetailPharmacy,
    this.from = '',
    this.to = '',
  });

  final bool success;
  final String message;
  final num count;
  final OpRevenueCategoryBreakdown categoryBreakdown;
  final List<OpRevenueAnalyticsRow> rows;
  final num? bankCredit;
  final num? cashReceived;
  final OpRevenueDepartmentData? topRetailPharmacy;
  final String from;
  final String to;

  OpRevenueAnalyticsApiResponse copyWith({
    List<OpRevenueAnalyticsRow>? rows,
    OpRevenueDepartmentData? topRetailPharmacy,
    bool clearTopRetailPharmacy = false,
  }) {
    return OpRevenueAnalyticsApiResponse(
      success: success,
      message: message,
      count: count,
      categoryBreakdown: categoryBreakdown,
      rows: rows ?? this.rows,
      bankCredit: bankCredit,
      cashReceived: cashReceived,
      topRetailPharmacy: clearTopRetailPharmacy
          ? null
          : (topRetailPharmacy ?? this.topRetailPharmacy),
      from: from,
      to: to,
    );
  }

  OpRevenueDepartmentData get totalPharmacy {
    if (topRetailPharmacy != null &&
        (topRetailPharmacy!.total > 0 ||
            topRetailPharmacy!.cash > 0 ||
            topRetailPharmacy!.online > 0 ||
            topRetailPharmacy!.footFall > 0)) {
      return topRetailPharmacy!;
    }
    num tot = 0, c = 0, o = 0, crd = 0, ins = 0, d = 0, ff = 0;
    bool hasRetail = false;
    for (final r in rows) {
      if (r.retailPharmacy.total > 0 ||
          r.retailPharmacy.footFall > 0 ||
          r.retailPharmacy.cash > 0 ||
          r.retailPharmacy.online > 0) {
        hasRetail = true;
        tot += r.retailPharmacy.total;
        c += r.retailPharmacy.cash;
        o += r.retailPharmacy.online;
        crd += r.retailPharmacy.card;
        ins += r.retailPharmacy.insurance;
        d += r.retailPharmacy.due;
        ff += r.retailPharmacy.footFall;
      }
    }
    if (hasRetail) {
      return OpRevenueDepartmentData(
        total: tot,
        cash: c,
        online: o,
        card: crd,
        insurance: ins,
        due: d,
        footFall: ff,
      );
    }
    return const OpRevenueDepartmentData();
  }

  bool get isRetailZero {
    final tp = totalPharmacy;
    return tp.cash == 0 && tp.online == 0 && tp.total == 0 && tp.footFall == 0;
  }

  OpRevenueDepartmentData get wPharmacy {
    if (isRetailZero) {
      return const OpRevenueDepartmentData();
    }
    final tp = totalPharmacy;
    final cp = categoryBreakdown.pharmacy;
    final wCash = tp.cash - cp.cash;
    final wOnline = (tp.online + tp.card) - (cp.online + cp.card);
    final wTotal = tp.total - (cp.cash + cp.online + cp.card);
    final wFf = tp.footFall - cp.footFall;
    return OpRevenueDepartmentData(
      cash: wCash,
      online: wOnline,
      total: wTotal,
      footFall: wFf,
      due: 0,
    );
  }

  num get grandTotal {
    final c = categoryBreakdown.clinic;
    final l = categoryBreakdown.lab;
    final cp = categoryBreakdown.pharmacy;
    if (isRetailZero) {
      return c.total + l.total + cp.total;
    }
    return c.total + l.total + cp.total + wPharmacy.total;
  }

  num get grandCash {
    final c = categoryBreakdown.clinic;
    final l = categoryBreakdown.lab;
    final cp = categoryBreakdown.pharmacy;
    if (isRetailZero) {
      return c.cash + l.cash + cp.cash;
    }
    return c.cash + l.cash + cp.cash + wPharmacy.cash;
  }

  num get grandOnline {
    final c = categoryBreakdown.clinic;
    final l = categoryBreakdown.lab;
    final cp = categoryBreakdown.pharmacy;
    final cOnline = c.online + c.card;
    final lOnline = l.online + l.card;
    final pOnline = cp.online + cp.card;
    if (isRetailZero) {
      return cOnline + lOnline + pOnline;
    }
    return cOnline + lOnline + pOnline + wPharmacy.online;
  }

  num get grandDue {
    return categoryBreakdown.clinic.due +
        categoryBreakdown.lab.due +
        categoryBreakdown.pharmacy.due;
  }

  num get grandFootfall {
    final c = categoryBreakdown.clinic;
    final l = categoryBreakdown.lab;
    final cp = categoryBreakdown.pharmacy;
    if (isRetailZero) {
      return c.footFall + l.footFall + cp.footFall;
    }
    return c.footFall + l.footFall + cp.footFall + wPharmacy.footFall;
  }

  factory OpRevenueAnalyticsApiResponse.fromJson(Map<String, dynamic> json) {
    final range = json['dateRange'] as Map<String, dynamic>?;
    final rowList = json['rows'] as List<dynamic>? ?? const [];

    final rawBankCredit = json['bankCredit'];
    final rawCashReceived = json['cashReceived'];

    num? parsedBankCredit;
    num? parsedCashReceived;
    OpRevenueDepartmentData? parsedTopRetail;

    if (rawBankCredit is Map<String, dynamic>) {
      parsedBankCredit =
          OpRevenueAnalyticsRow.parseNum(rawBankCredit['bankCredit']);
      parsedCashReceived =
          OpRevenueAnalyticsRow.parseNum(rawBankCredit['cashReceived']) ??
              OpRevenueAnalyticsRow.parseNum(rawCashReceived);
      if (rawBankCredit['retailPharmacy'] is Map<String, dynamic>) {
        parsedTopRetail = OpRevenueDepartmentData.fromJson(
          rawBankCredit['retailPharmacy'] as Map<String, dynamic>,
        );
      }
    } else {
      parsedBankCredit = OpRevenueAnalyticsRow.parseNum(rawBankCredit);
      parsedCashReceived = OpRevenueAnalyticsRow.parseNum(rawCashReceived);
    }

    final cbJson = json['categoryBreakdown'] as Map<String, dynamic>?;
    if (parsedTopRetail == null &&
        cbJson != null &&
        cbJson['retailPharmacy'] is Map<String, dynamic>) {
      parsedTopRetail = OpRevenueDepartmentData.fromJson(
        cbJson['retailPharmacy'] as Map<String, dynamic>,
      );
    }

    return OpRevenueAnalyticsApiResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      count: OpRevenueAnalyticsRow.parseNum(json['count']) ?? 0,
      categoryBreakdown: OpRevenueCategoryBreakdown.fromJson(cbJson),
      rows: rowList
          .whereType<Map<String, dynamic>>()
          .map(OpRevenueAnalyticsRow.fromJson)
          .toList(),
      bankCredit: parsedBankCredit,
      cashReceived: parsedCashReceived,
      topRetailPharmacy: parsedTopRetail,
      from: range?['from'] as String? ?? '',
      to: range?['to'] as String? ?? '',
    );
  }
}
