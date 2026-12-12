class OpDenominationEntry {
  const OpDenominationEntry({
    required this.denomination,
    required this.qty,
    required this.amount,
  });

  final int denomination;
  final int qty;
  final num amount;

  Map<String, num> toJson() => {
        'denomination': denomination,
        'qty': qty,
        'amount': amount,
      };

  factory OpDenominationEntry.fromJson(Map<String, dynamic> json) {
    final d = OpCashReconciliationApiRow.parseNum(json['denomination'])?.toInt() ?? 0;
    final q = OpCashReconciliationApiRow.parseNum(json['qty'])?.toInt() ?? 0;
    final a = OpCashReconciliationApiRow.parseNum(json['amount']) ?? (d * q);
    return OpDenominationEntry(denomination: d, qty: q, amount: a);
  }

  static List<OpDenominationEntry> parseList(dynamic raw) {
    if (raw is! List) return const [];
    final items = <OpDenominationEntry>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final entry = OpDenominationEntry.fromJson(item);
        if (entry.denomination > 0 && entry.qty > 0) {
          items.add(entry);
        }
      }
    }
    return items;
  }

  static num sumAmount(List<OpDenominationEntry> entries) {
    num sum = 0;
    for (final entry in entries) {
      sum += entry.amount;
    }
    return sum;
  }
}

class OpCashReconciliationApiRow {
  const OpCashReconciliationApiRow({
    required this.date,
    required this.label,
    this.year,
    this.month,
    this.clinicSystemCash = 0,
    this.labSystemCash = 0,
    this.clinicCash = 0,
    this.labCash = 0,
    this.retailCash = 0,
    this.retailOnline = 0,
    this.retailFootFall = 0,
    this.retailTotal = 0,
    this.bankCredit,
    this.cashReceived,
    this.cashDiff,
    this.cashStatus = '',
    this.savedBy = '',
    this.savedAt,
    this.reconciledBy = '',
    this.reconciledAt,
    this.cashDenominations = const [],
    this.rcvdCashDenominations = const [],
    this.clinicCashDenominations = const [],
    this.labCashDenominations = const [],
    this.clinicRcvdCashDenominations = const [],
    this.labRcvdCashDenominations = const [],
  });

  final String date;
  final String label;
  final int? year;
  final int? month;
  final num clinicSystemCash;
  final num labSystemCash;
  final num clinicCash;
  final num labCash;
  final num retailCash;
  final num retailOnline;
  final int retailFootFall;
  final num retailTotal;
  final num? bankCredit;
  final num? cashReceived;
  final num? cashDiff;
  final String cashStatus;
  final String savedBy;
  final String? savedAt;
  final String reconciledBy;
  final String? reconciledAt;
  final List<OpDenominationEntry> cashDenominations;
  final List<OpDenominationEntry> rcvdCashDenominations;
  final List<OpDenominationEntry> clinicCashDenominations;
  final List<OpDenominationEntry> labCashDenominations;
  final List<OpDenominationEntry> clinicRcvdCashDenominations;
  final List<OpDenominationEntry> labRcvdCashDenominations;

  static num? parseNum(dynamic val) {
    if (val == null) return null;
    if (val is num) return val;
    if (val is String) return num.tryParse(val.trim());
    return null;
  }

  static String _normalizeIsoDate(String raw) {
    final clean = raw.split('T').first.trim();
    if (clean.isEmpty) return '';
    final dashParts = clean.split('-');
    if (dashParts.length == 3 && dashParts[0].length == 4) {
      return '${dashParts[0]}-${dashParts[1].padLeft(2, '0')}-${dashParts[2].padLeft(2, '0')}';
    }
    final slashParts = clean.split('/');
    if (slashParts.length == 3 && slashParts[2].length == 4) {
      return '${slashParts[2]}-${slashParts[1].padLeft(2, '0')}-${slashParts[0].padLeft(2, '0')}';
    }
    return clean;
  }

  factory OpCashReconciliationApiRow.fromJson(Map<String, dynamic> json) {
    final cb = json['categoryBreakdown'] as Map<String, dynamic>?;
    final clinicCb = cb?['clinic'] as Map<String, dynamic>?;
    final labCb = cb?['lab'] as Map<String, dynamic>?;

    final rawBank = json['bankCredit'];
    final bank = rawBank is Map<String, dynamic> ? rawBank : null;
    final rp = bank?['retailPharmacy'] as Map<String, dynamic>?;

    final clinicDenoms =
        OpDenominationEntry.parseList(bank?['clinicCashDenominations']);
    final labDenoms =
        OpDenominationEntry.parseList(bank?['labCashDenominations']);
    final cashDenoms =
        OpDenominationEntry.parseList(bank?['cashDenominations']);
    final rcvdDenoms =
        OpDenominationEntry.parseList(bank?['rcvdCashDenominations']);
    final clinicRcvdDenoms =
        OpDenominationEntry.parseList(bank?['clinicRcvdCashDenominations']);
    final labRcvdDenoms =
        OpDenominationEntry.parseList(bank?['labRcvdCashDenominations']);

    final clinicSys = parseNum(clinicCb?['cash']) ?? 0;
    final labSys = parseNum(labCb?['cash']) ?? 0;

    final clinicDenomSum = OpDenominationEntry.sumAmount(clinicDenoms);
    final labDenomSum = OpDenominationEntry.sumAmount(labDenoms);

    final parsedClinicCash = clinicDenomSum > 0
        ? clinicDenomSum
        : ((parseNum(bank?['clinicCashReceived']) ?? 0) > 0
            ? parseNum(bank?['clinicCashReceived'])!
            : clinicSys);

    final parsedLabCash = labDenomSum > 0
        ? labDenomSum
        : ((parseNum(bank?['labCashReceived']) ?? 0) > 0
            ? parseNum(bank?['labCashReceived'])!
            : labSys);

    final rCash = parseNum(rp?['cash']) ?? 0;
    final rOnline = parseNum(rp?['online']) ?? 0;
    final rFootfall = (parseNum(rp?['footFall']) ?? 0).toInt();

    final rawDate = _normalizeIsoDate(json['date']?.toString() ?? '');
    final rawLabel = (json['label']?.toString() ?? '').trim();

    return OpCashReconciliationApiRow(
      date: rawDate,
      label: rawLabel.isNotEmpty ? rawLabel : rawDate,
      year: parseNum(json['year'])?.toInt(),
      month: parseNum(json['month'])?.toInt(),
      clinicSystemCash: clinicSys,
      labSystemCash: labSys,
      clinicCash: parsedClinicCash,
      labCash: parsedLabCash,
      retailCash: rCash,
      retailOnline: rOnline,
      retailFootFall: rFootfall,
      retailTotal: rCash + rOnline,
      bankCredit: bank != null ? parseNum(bank['bankCredit']) : parseNum(rawBank),
      cashReceived:
          parseNum(bank?['cashReceived']) ?? parseNum(json['cashReceived']),
      cashDiff: parseNum(bank?['cashDiff']) ?? parseNum(json['cashDiff']),
      cashStatus:
          (bank?['cashStatus'] ?? json['cashStatus'])?.toString() ?? '',
      savedBy: (bank?['savedBy'] ??
                  bank?['employeeSubmittedBy'] ??
                  bank?['submittedBy'] ??
                  json['savedBy'])
              ?.toString() ??
          '',
      savedAt: (bank?['savedAt'] ?? json['savedAt'])?.toString(),
      reconciledBy: (bank?['reconciledBy'] ??
                  bank?['reconciledByName'] ??
                  json['reconciledBy'])
              ?.toString() ??
          '',
      reconciledAt: (bank?['reconciledAt'] ?? json['reconciledAt'])?.toString(),
      cashDenominations: cashDenoms,
      rcvdCashDenominations: rcvdDenoms,
      clinicCashDenominations: clinicDenoms,
      labCashDenominations: labDenoms,
      clinicRcvdCashDenominations: clinicRcvdDenoms,
      labRcvdCashDenominations: labRcvdDenoms,
    );
  }
}

class OpCashReconciliationApiResponse {
  const OpCashReconciliationApiResponse({
    this.success = false,
    this.message = '',
    this.rows = const [],
  });

  final bool success;
  final String message;
  final List<OpCashReconciliationApiRow> rows;

  factory OpCashReconciliationApiResponse.fromJson(Map<String, dynamic> json) {
    final rawRows = json['rows'] as List<dynamic>? ?? const [];
    return OpCashReconciliationApiResponse(
      success: json['success'] as bool? ?? false,
      message: json['message']?.toString() ?? '',
      rows: rawRows
          .whereType<Map<String, dynamic>>()
          .map(OpCashReconciliationApiRow.fromJson)
          .toList(),
    );
  }
}
