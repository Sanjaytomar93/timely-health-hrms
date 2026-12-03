import 'package:timelay_health/features/op/revenue/data/models/op_revenue_targets_api_response.dart';
import 'package:timelay_health/features/op/revenue/presentation/models/op_target_matrix_ui.dart';

class OpRevenueTargets {
  final double clinicTarget;
  final int clinicFootfall;
  final double labTarget;
  final int labFootfall;
  final double cpTarget;
  final int cpFootfall;
  final double tpTarget;
  final int tpFootfall;
  final double grandTarget;
  final int grandFootfall;

  const OpRevenueTargets({
    required this.clinicTarget,
    required this.clinicFootfall,
    required this.labTarget,
    required this.labFootfall,
    required this.cpTarget,
    required this.cpFootfall,
    required this.tpTarget,
    required this.tpFootfall,
    required this.grandTarget,
    required this.grandFootfall,
  });
}

class OpRevenueTargetsRepository {
  static final OpRevenueTargetsRepository instance =
      OpRevenueTargetsRepository._();
  OpRevenueTargetsRepository._();

  List<OpRevenueTargetItem> rawTargets = [];
  List<OpTargetMatrixRowUi> rows = _defaultRows;

  void updateFromApi(List<OpRevenueTargetItem> apiTargets) {
    rawTargets = apiTargets;
    if (apiTargets.isEmpty) return;

    int fyStartYear = 2026;
    for (final t in apiTargets) {
      if (t.year > 0) {
        fyStartYear = t.month >= 4 ? t.year : t.year - 1;
        break;
      }
    }

    final newRows = <OpTargetMatrixRowUi>[];
    final fyMonths = [
      (4, fyStartYear),
      (5, fyStartYear),
      (6, fyStartYear),
      (7, fyStartYear),
      (8, fyStartYear),
      (9, fyStartYear),
      (10, fyStartYear),
      (11, fyStartYear),
      (12, fyStartYear),
      (1, fyStartYear + 1),
      (2, fyStartYear + 1),
      (3, fyStartYear + 1),
    ];

    final now = DateTime.now();

    for (final (m, y) in fyMonths) {
      final monthName = '${_monthAbbr[m - 1]} $y';
      final isCurrent = now.month == m && now.year == y;

      double clinicAmt = 0;
      int clinicFf = 0;
      double labAmt = 0;
      int labFf = 0;
      double cpAmt = 0;
      int cpFf = 0;
      double wpAmt = 0;
      int wpFf = 0;

      final monthMatches =
          apiTargets.where((t) => t.month == m && t.year == y);
      for (final t in monthMatches) {
        switch (t.category) {
          case 'clinic':
            clinicAmt = t.amount / 100000.0;
            clinicFf = t.footFall;
            break;
          case 'lab':
            labAmt = t.amount / 100000.0;
            labFf = t.footFall;
            break;
          case 'clinicPharmacy':
            cpAmt = t.amount / 100000.0;
            cpFf = t.footFall;
            break;
          case 'wPharmacy':
            wpAmt = t.amount / 100000.0;
            wpFf = t.footFall;
            break;
          case 'retailPharmacy':
            if (wpAmt == 0 && t.amount / 100000.0 > cpAmt) {
              wpAmt = (t.amount / 100000.0) - cpAmt;
              wpFf = (t.footFall - cpFf).clamp(0, 999999);
            }
            break;
        }
      }

      newRows.add(
        OpTargetMatrixRowUi(
          month: monthName,
          clinicAmountLakhs: clinicAmt,
          clinicFootfall: clinicFf,
          labAmountLakhs: labAmt,
          labFootfall: labFf,
          clinicPharmAmountLakhs: cpAmt,
          clinicPharmFootfall: cpFf,
          ivPharmAmountLakhs: wpAmt,
          ivPharmFootfall: wpFf,
          isHighlighted:
              isCurrent || (clinicAmt > 0 || labAmt > 0 || cpAmt > 0),
        ),
      );
    }

    rows = newRows;
  }

  static final List<OpTargetMatrixRowUi> _defaultRows = [
    const OpTargetMatrixRowUi(
      month: 'Apr 2026',
      clinicAmountLakhs: 0,
      clinicFootfall: 20,
      labAmountLakhs: 0,
      labFootfall: 15,
      clinicPharmAmountLakhs: 0,
      clinicPharmFootfall: 20,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
    ),
    const OpTargetMatrixRowUi(
      month: 'May 2026',
      clinicAmountLakhs: 2,
      clinicFootfall: 3,
      labAmountLakhs: 0,
      labFootfall: 0,
      clinicPharmAmountLakhs: 0,
      clinicPharmFootfall: 0,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
    ),
    const OpTargetMatrixRowUi(month: 'Jun 2026'),
    const OpTargetMatrixRowUi(month: 'Jul 2026'),
    const OpTargetMatrixRowUi(month: 'Aug 2026'),
    const OpTargetMatrixRowUi(month: 'Sep 2026'),
    const OpTargetMatrixRowUi(
      month: 'Oct 2026',
      clinicAmountLakhs: 1,
      clinicFootfall: 200,
      labAmountLakhs: 3,
      labFootfall: 200,
      clinicPharmAmountLakhs: 1,
      clinicPharmFootfall: 200,
      ivPharmAmountLakhs: 0,
      ivPharmFootfall: 0,
      isHighlighted: true,
    ),
    const OpTargetMatrixRowUi(
      month: 'Nov 2026',
      clinicAmountLakhs: 2,
      clinicFootfall: 700,
      labAmountLakhs: 4,
      labFootfall: 1000,
      clinicPharmAmountLakhs: 1,
      clinicPharmFootfall: 200,
      ivPharmAmountLakhs: 1,
      ivPharmFootfall: 100,
      isHighlighted: true,
    ),
    const OpTargetMatrixRowUi(month: 'Dec 2026'),
    const OpTargetMatrixRowUi(month: 'Jan 2027'),
    const OpTargetMatrixRowUi(month: 'Feb 2027'),
    const OpTargetMatrixRowUi(month: 'Mar 2027'),
  ];

  static const _monthAbbr = [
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

  OpRevenueTargets getTargetsForRange(DateTime from, DateTime to) {
    if (rawTargets.isNotEmpty) {
      double totalClinic = 0;
      double totalClinicFf = 0;
      double totalLab = 0;
      double totalLabFf = 0;
      double totalCp = 0;
      double totalCpFf = 0;
      double totalWp = 0;
      double totalWpFf = 0;
      double totalTp = 0;
      double totalTpFf = 0;

      var cur = DateTime(from.year, from.month, from.day);
      final end = DateTime(to.year, to.month, to.day);

      while (!cur.isAfter(end)) {
        final y = cur.year;
        final m = cur.month;
        final dim = DateTime(y, m + 1, 0).day;

        final monthTargets =
            rawTargets.where((t) => t.year == y && t.month == m);
        for (final t in monthTargets) {
          final perDay = t.amount / dim;
          final perDayFf = t.footFall / dim;

          switch (t.category) {
            case 'clinic':
              totalClinic += perDay;
              totalClinicFf += perDayFf;
              break;
            case 'lab':
              totalLab += perDay;
              totalLabFf += perDayFf;
              break;
            case 'clinicPharmacy':
              totalCp += perDay;
              totalCpFf += perDayFf;
              break;
            case 'wPharmacy':
              totalWp += perDay;
              totalWpFf += perDayFf;
              break;
            case 'retailPharmacy':
              totalTp += perDay;
              totalTpFf += perDayFf;
              break;
          }
        }
        cur = cur.add(const Duration(days: 1));
      }

      final effectiveTp = totalTp > 0 ? totalTp : (totalCp + totalWp);
      final effectiveTpFf =
          totalTpFf > 0 ? totalTpFf : (totalCpFf + totalWpFf);

      final totalGrand = totalClinic + totalLab + effectiveTp;
      final totalGrandFf = totalClinicFf + totalLabFf + effectiveTpFf;

      if (totalGrand > 0) {
        return OpRevenueTargets(
          clinicTarget: totalClinic,
          clinicFootfall: totalClinicFf.round(),
          labTarget: totalLab,
          labFootfall: totalLabFf.round(),
          cpTarget: totalCp,
          cpFootfall: totalCpFf.round(),
          tpTarget: effectiveTp,
          tpFootfall: effectiveTpFf.round(),
          grandTarget: totalGrand,
          grandFootfall: totalGrandFf.round(),
        );
      }
    }

    return _calculateFromRows(from, to);
  }

  OpRevenueTargets _calculateFromRows(DateTime from, DateTime to) {
    double totalClinic = 0;
    int totalClinicFf = 0;
    double totalLab = 0;
    int totalLabFf = 0;
    double totalCp = 0;
    int totalCpFf = 0;
    double totalTp = 0;
    int totalTpFf = 0;
    double totalGrand = 0;
    int totalGrandFf = 0;

    var curr = DateTime(from.year, from.month, 1);
    final endMonth = DateTime(to.year, to.month, 1);

    while (!curr.isAfter(endMonth)) {
      final monthName = '${_monthAbbr[curr.month - 1]} ${curr.year}';
      final row = rows.firstWhere(
        (r) => r.month == monthName,
        orElse: () => OpTargetMatrixRowUi(month: monthName),
      );

      final totalDaysInMonth = DateTime(curr.year, curr.month + 1, 0).day;

      final monthStart = curr.isBefore(from) ? from : curr;
      final nextMonthFirst = DateTime(curr.year, curr.month + 1, 1);
      final monthEnd = to.isBefore(nextMonthFirst)
          ? to
          : DateTime(curr.year, curr.month + 1, 0);

      final daysInRange = monthEnd.difference(monthStart).inDays + 1;
      final ratio = (daysInRange / totalDaysInMonth).clamp(0.0, 1.0);

      final cAmt = row.clinicAmountLakhs * 100000.0 * ratio;
      final cFf = (row.clinicFootfall * ratio).round();

      final lAmt = row.labAmountLakhs * 100000.0 * ratio;
      final lFf = (row.labFootfall * ratio).round();

      final cpAmt = row.clinicPharmAmountLakhs * 100000.0 * ratio;
      final cpFf = (row.clinicPharmFootfall * ratio).round();

      final tpLakhs = (row.clinicPharmAmountLakhs + row.ivPharmAmountLakhs);
      final tpAmt = (tpLakhs > 0 ? tpLakhs : row.clinicPharmAmountLakhs) *
          100000.0 *
          ratio;
      final tpFfVal = (row.clinicPharmFootfall + row.ivPharmFootfall);
      final tpFf =
          ((tpFfVal > 0 ? tpFfVal : row.clinicPharmFootfall) * ratio).round();

      final gAmt = (row.clinicAmountLakhs + row.labAmountLakhs + tpLakhs) *
          100000.0 *
          ratio;
      final gFf = ((row.clinicFootfall +
                  row.labFootfall +
                  (tpFfVal > 0 ? tpFfVal : row.clinicPharmFootfall)) *
              ratio)
          .round();

      totalClinic += cAmt;
      totalClinicFf += cFf;
      totalLab += lAmt;
      totalLabFf += lFf;
      totalCp += cpAmt;
      totalCpFf += cpFf;
      totalTp += tpAmt;
      totalTpFf += tpFf;
      totalGrand += gAmt;
      totalGrandFf += gFf;

      curr = DateTime(curr.year, curr.month + 1, 1);
    }

    return OpRevenueTargets(
      clinicTarget: totalClinic,
      clinicFootfall: totalClinicFf,
      labTarget: totalLab,
      labFootfall: totalLabFf,
      cpTarget: totalCp,
      cpFootfall: totalCpFf,
      tpTarget: totalTp,
      tpFootfall: totalTpFf,
      grandTarget: totalGrand,
      grandFootfall: totalGrandFf,
    );
  }
}
