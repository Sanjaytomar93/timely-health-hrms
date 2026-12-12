import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/cash_reconciliation/data/models/op_cash_reconciliation_api_response.dart';

enum OpCashStatusType {
  none,
  matched,
  rcvdLess,
  rcvdMore,
}

class OpCashReconciliationRowUi {
  const OpCashReconciliationRowUi({
    required this.rawDate,
    required this.dateLabel,
    this.isActive = false,
    this.clinicSystemCash = 0,
    this.labSystemCash = 0,
    required this.clinicCash,
    required this.labCash,
    required this.pharmCash,
    required this.pharmOnline,
    required this.footfall,
    this.bankCredit,
    this.cashRcvd,
    this.savedCashDiff,
    this.savedCashStatus = '',
    this.isSaved = false,
    this.isSaving = false,
    this.reconciledByName,
    this.reconciledByTime,
    this.submittedByName,
    this.submittedByTime,
    this.cashDenominations = const [],
    this.rcvdCashDenominations = const [],
    this.clinicCashDenominations = const [],
    this.labCashDenominations = const [],
    this.clinicRcvdCashDenominations = const [],
    this.labRcvdCashDenominations = const [],
  });

  final String rawDate;
  final String dateLabel;
  final bool isActive;
  final int clinicSystemCash;
  final int labSystemCash;
  final int clinicCash;
  final int labCash;
  final int pharmCash;
  final int pharmOnline;
  final int footfall;
  final num? bankCredit;
  final int? cashRcvd;
  final int? savedCashDiff;
  final String savedCashStatus;
  final bool isSaved;
  final bool isSaving;
  final String? reconciledByName;
  final String? reconciledByTime;
  final String? submittedByName;
  final String? submittedByTime;
  final List<OpDenominationEntry> cashDenominations;
  final List<OpDenominationEntry> rcvdCashDenominations;
  final List<OpDenominationEntry> clinicCashDenominations;
  final List<OpDenominationEntry> labCashDenominations;
  final List<OpDenominationEntry> clinicRcvdCashDenominations;
  final List<OpDenominationEntry> labRcvdCashDenominations;

  int get pharmTotal => pharmCash + pharmOnline;
  int get totalCash => clinicCash + labCash + pharmCash;
  bool get isReconciled => (cashRcvd ?? 0) > 0;

  int get cashDw {
    final rcvd = cashRcvd ?? 0;
    if (rcvd > 0) return rcvd - totalCash;
    return savedCashDiff ?? 0;
  }

  OpCashStatusType get statusType {
    final rcvd = cashRcvd ?? 0;
    if (rcvd > 0 || totalCash > 0) {
      return OpCashReconciliationUi.statusOf(rcvd, totalCash);
    }
    return OpCashReconciliationUi.statusFromString(savedCashStatus);
  }

  factory OpCashReconciliationRowUi.fromApiRow(
    OpCashReconciliationApiRow row, {
    required String todayIso,
  }) {
    final hasExistingData = row.retailTotal > 0 || row.retailFootFall > 0;
    final formattedTimeRec =
        OpCashReconciliationUi.formatSavedAt(row.reconciledAt);
    final formattedTimeSub = OpCashReconciliationUi.formatSavedAt(row.savedAt);

    return OpCashReconciliationRowUi(
      rawDate: row.date,
      dateLabel: OpCashReconciliationUi.formatDateToDdMmYyyy(row.date),
      isActive: row.date == todayIso,
      clinicSystemCash: row.clinicSystemCash.round(),
      labSystemCash: row.labSystemCash.round(),
      clinicCash: row.clinicCash.round(),
      labCash: row.labCash.round(),
      pharmCash: row.retailCash.round(),
      pharmOnline: row.retailOnline.round(),
      footfall: row.retailFootFall,
      bankCredit: row.bankCredit,
      cashRcvd: row.cashReceived?.round(),
      savedCashDiff: row.cashDiff?.round(),
      savedCashStatus: row.cashStatus,
      isSaved: hasExistingData,
      reconciledByName:
          row.reconciledBy.trim().isEmpty ? null : row.reconciledBy.trim(),
      reconciledByTime: formattedTimeRec.isEmpty ? null : formattedTimeRec,
      submittedByName: row.savedBy.trim().isEmpty ? null : row.savedBy.trim(),
      submittedByTime: formattedTimeSub.isEmpty ? null : formattedTimeSub,
      cashDenominations: row.cashDenominations,
      rcvdCashDenominations: row.rcvdCashDenominations,
      clinicCashDenominations: row.clinicCashDenominations,
      labCashDenominations: row.labCashDenominations,
      clinicRcvdCashDenominations: row.clinicRcvdCashDenominations,
      labRcvdCashDenominations: row.labRcvdCashDenominations,
    );
  }

  factory OpCashReconciliationRowUi.empty(
    String rawDate, {
    required String todayIso,
  }) {
    return OpCashReconciliationRowUi(
      rawDate: rawDate,
      dateLabel: OpCashReconciliationUi.formatDateToDdMmYyyy(rawDate),
      isActive: rawDate == todayIso,
      clinicCash: 0,
      labCash: 0,
      pharmCash: 0,
      pharmOnline: 0,
      footfall: 0,
      isSaved: false,
    );
  }

  OpCashReconciliationRowUi copyWith({
    int? clinicCash,
    int? labCash,
    int? pharmCash,
    int? pharmOnline,
    int? footfall,
    int? cashRcvd,
    int? savedCashDiff,
    String? savedCashStatus,
    bool? isSaved,
    bool? isSaving,
    String? reconciledByName,
    String? reconciledByTime,
    String? submittedByName,
    String? submittedByTime,
    List<OpDenominationEntry>? cashDenominations,
    List<OpDenominationEntry>? rcvdCashDenominations,
    List<OpDenominationEntry>? clinicCashDenominations,
    List<OpDenominationEntry>? labCashDenominations,
    List<OpDenominationEntry>? clinicRcvdCashDenominations,
    List<OpDenominationEntry>? labRcvdCashDenominations,
  }) {
    return OpCashReconciliationRowUi(
      rawDate: rawDate,
      dateLabel: dateLabel,
      isActive: isActive,
      clinicSystemCash: clinicSystemCash,
      labSystemCash: labSystemCash,
      clinicCash: clinicCash ?? this.clinicCash,
      labCash: labCash ?? this.labCash,
      pharmCash: pharmCash ?? this.pharmCash,
      pharmOnline: pharmOnline ?? this.pharmOnline,
      footfall: footfall ?? this.footfall,
      bankCredit: bankCredit,
      cashRcvd: cashRcvd ?? this.cashRcvd,
      savedCashDiff: savedCashDiff ?? this.savedCashDiff,
      savedCashStatus: savedCashStatus ?? this.savedCashStatus,
      isSaved: isSaved ?? this.isSaved,
      isSaving: isSaving ?? this.isSaving,
      reconciledByName: reconciledByName ?? this.reconciledByName,
      reconciledByTime: reconciledByTime ?? this.reconciledByTime,
      submittedByName: submittedByName ?? this.submittedByName,
      submittedByTime: submittedByTime ?? this.submittedByTime,
      cashDenominations: cashDenominations ?? this.cashDenominations,
      rcvdCashDenominations:
          rcvdCashDenominations ?? this.rcvdCashDenominations,
      clinicCashDenominations:
          clinicCashDenominations ?? this.clinicCashDenominations,
      labCashDenominations: labCashDenominations ?? this.labCashDenominations,
      clinicRcvdCashDenominations:
          clinicRcvdCashDenominations ?? this.clinicRcvdCashDenominations,
      labRcvdCashDenominations:
          labRcvdCashDenominations ?? this.labRcvdCashDenominations,
    );
  }
}

class OpCashReconciliationTotalsUi {
  const OpCashReconciliationTotalsUi({
    required this.clinicCash,
    required this.labCash,
    required this.pharmCash,
    required this.pharmOnline,
    required this.pharmTotal,
    required this.footfall,
    required this.totalCash,
    required this.cashRcvd,
    required this.cashDw,
    required this.statusType,
  });

  final int clinicCash;
  final int labCash;
  final int pharmCash;
  final int pharmOnline;
  final int pharmTotal;
  final int footfall;
  final int totalCash;
  final int cashRcvd;
  final int cashDw;
  final OpCashStatusType statusType;

  factory OpCashReconciliationTotalsUi.fromRows(
    List<OpCashReconciliationRowUi> rows,
  ) {
    var clinic = 0;
    var lab = 0;
    var pCash = 0;
    var pOnline = 0;
    var pTotal = 0;
    var ff = 0;
    var rcvd = 0;

    for (final row in rows) {
      clinic += row.clinicCash;
      lab += row.labCash;
      pCash += row.pharmCash;
      pOnline += row.pharmOnline;
      pTotal += row.pharmTotal;
      ff += row.footfall;
      final rowRcvd = row.cashRcvd ?? 0;
      if (rowRcvd > 0) {
        rcvd += rowRcvd;
      }
    }

    final totCash = clinic + lab + pCash;
    final dw = rcvd - totCash;
    final status = OpCashReconciliationUi.statusOf(rcvd, totCash);

    return OpCashReconciliationTotalsUi(
      clinicCash: clinic,
      labCash: lab,
      pharmCash: pCash,
      pharmOnline: pOnline,
      pharmTotal: pTotal,
      footfall: ff,
      totalCash: totCash,
      cashRcvd: rcvd,
      cashDw: dw,
      statusType: status,
    );
  }
}

class OpCashReconciliationUi {
  const OpCashReconciliationUi._();

  static const List<int> denominations = [500, 200, 100, 50, 20, 10, 5, 2, 1];

  static const List<String> periods = [
    'Today',
    'Yesterday',
    'Last 7 Days',
    'This Month',
    'Last Month',
  ];

  static String formatIsoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String formatDateToDdMmYyyy(String dateStr) {
    if (dateStr.isEmpty) return '';
    final parts = dateStr.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    }
    return dateStr;
  }

  static String formatSavedAt(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.trim())?.toLocal();
    if (dt == null) return '';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yy = (dt.year % 100).toString().padLeft(2, '0');
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hh = hour12.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'pm' : 'am';
    return '$dd/$mm/$yy, $hh:$min $ampm';
  }

  static OpCashStatusType statusOf(num rcvd, num system) {
    if (!(rcvd > 0 || system > 0)) return OpCashStatusType.none;
    final diff = rcvd - system;
    if (diff.abs() < 0.5) return OpCashStatusType.matched;
    return diff > 0 ? OpCashStatusType.rcvdMore : OpCashStatusType.rcvdLess;
  }

  static OpCashStatusType statusFromString(String raw) {
    final clean = raw.trim().toUpperCase();
    if (clean == 'MATCHED') return OpCashStatusType.matched;
    if (clean == 'RCVD MORE') return OpCashStatusType.rcvdMore;
    if (clean == 'RCVD LESS') return OpCashStatusType.rcvdLess;
    return OpCashStatusType.none;
  }

  static String statusLabel(OpCashStatusType type) {
    switch (type) {
      case OpCashStatusType.matched:
        return 'MATCHED';
      case OpCashStatusType.rcvdMore:
        return 'RCVD MORE';
      case OpCashStatusType.rcvdLess:
        return 'RCVD LESS';
      case OpCashStatusType.none:
        return '—';
    }
  }

  static String formatIndianCurrency(num value, {bool includeSymbol = true}) {
    final isNeg = value < 0;
    final absVal = value.abs().round();
    final str = absVal.toString();
    final String formatted;
    if (str.length <= 3) {
      formatted = str;
    } else {
      final lastThree = str.substring(str.length - 3);
      final rest = str.substring(0, str.length - 3);
      final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
      formatted = '${rest.replaceAll(reg, ',')},$lastThree';
    }
    final sign = isNeg ? '-' : '';
    return includeSymbol ? '₹$sign$formatted' : '$sign$formatted';
  }

  static ({
    String label,
    Color darkBg,
    Color darkBorder,
    Color darkText,
    Color solidBg,
    IconData? icon,
  }) statusStyle(OpCashStatusType type) {
    switch (type) {
      case OpCashStatusType.matched:
        return (
          label: 'MATCHED',
          darkBg: const Color(0x3310B981),
          darkBorder: const Color(0x6634D399),
          darkText: const Color(0xFF6EE7B7),
          solidBg: const Color(0xFF059669),
          icon: Icons.drag_handle_rounded,
        );
      case OpCashStatusType.rcvdMore:
        return (
          label: 'RCVD MORE',
          darkBg: const Color(0x333B82F6),
          darkBorder: const Color(0x6660A5FA),
          darkText: const Color(0xFF93C5FD),
          solidBg: const Color(0xFF2563EB),
          icon: Icons.arrow_upward_rounded,
        );
      case OpCashStatusType.rcvdLess:
        return (
          label: 'RCVD LESS',
          darkBg: const Color(0x4DE11D48),
          darkBorder: const Color(0x66FB7185),
          darkText: const Color(0xFFFDA4AF),
          solidBg: const Color(0xFFE11D48),
          icon: Icons.arrow_downward_rounded,
        );
      case OpCashStatusType.none:
        return (
          label: '—',
          darkBg: const Color(0x2294A3B8),
          darkBorder: const Color(0x44CBD5E1),
          darkText: const Color(0xFFCBD5E1),
          solidBg: const Color(0xFF94A3B8),
          icon: null,
        );
    }
  }
}
