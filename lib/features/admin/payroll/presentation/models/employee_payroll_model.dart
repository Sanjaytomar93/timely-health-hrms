class EmployeePayrollStats {
  const EmployeePayrollStats({
    required this.totalEmployees,
    required this.activeEmployees,
    required this.inactiveEmployees,
    required this.totalAssignedSalary,
    required this.totalNetPay,
  });

  final int totalEmployees;
  final int activeEmployees;
  final int inactiveEmployees;
  final String totalAssignedSalary;
  final String totalNetPay;

  static const empty = EmployeePayrollStats(
    totalEmployees: 0,
    activeEmployees: 0,
    inactiveEmployees: 0,
    totalAssignedSalary: '₹0',
    totalNetPay: '₹0',
  );
}

class EmployeePayrollUi {
  const EmployeePayrollUi({
    required this.records,
    required this.stats,
    required this.activeStats,
    required this.inactiveStats,
    required this.departments,
    required this.designations,
    this.month = '',
  });

  final List<EmployeePayrollItem> records;
  final EmployeePayrollStats stats;
  final EmployeePayrollStats activeStats;
  final EmployeePayrollStats inactiveStats;
  final List<String> departments;
  final List<String> designations;
  final String month;

  static const empty = EmployeePayrollUi(
    records: [],
    stats: EmployeePayrollStats.empty,
    activeStats: EmployeePayrollStats.empty,
    inactiveStats: EmployeePayrollStats.empty,
    departments: ['All Departments'],
    designations: ['All Designations'],
  );

  EmployeePayrollStats statsForFilter(String filter) {
    switch (filter) {
      case 'ACTIVE':
        return activeStats;
      case 'INACTIVE':
        return inactiveStats;
      default:
        return stats;
    }
  }

  factory EmployeePayrollUi.fromBulkPayrollJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final employees = data['employees'] is List
        ? data['employees'] as List
        : const [];
    final summaryMap = data['summaryMap'] is Map
        ? Map<String, dynamic>.from(data['summaryMap'] as Map)
        : const <String, dynamic>{};
    final weekOffMap = data['weekOffDatesMap'] is Map
        ? Map<String, dynamic>.from(data['weekOffDatesMap'] as Map)
        : const <String, dynamic>{};
    final compOffsMap = data['compOffsByEmployee'] is Map
        ? Map<String, dynamic>.from(data['compOffsByEmployee'] as Map)
        : const <String, dynamic>{};

    final apiRecords = json['records'] is List
        ? (json['records'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final recordById = <String, Map<String, dynamic>>{
      for (final r in apiRecords)
        if ((r['employeeId'] ?? '').toString().trim().isNotEmpty)
          (r['employeeId'] ?? '').toString().trim(): r,
    };

    final empById = <String, Map<String, dynamic>>{};
    for (final raw in employees) {
      if (raw is! Map) continue;
      final emp = Map<String, dynamic>.from(raw);
      final code = (emp['employeeId'] ?? '').toString().trim();
      if (code.isEmpty) continue;
      empById[code] = emp;
    }

    final cards = json['cards'] is Map<String, dynamic>
        ? json['cards'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final payrollPage = cards['payrollPage'] is Map<String, dynamic>
        ? cards['payrollPage'] as Map<String, dynamic>
        : (cards['all'] is Map<String, dynamic>
            ? cards['all'] as Map<String, dynamic>
            : const <String, dynamic>{});
    final activeCard = cards['active'] is Map<String, dynamic>
        ? cards['active'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final inactiveCard = cards['inactive'] is Map<String, dynamic>
        ? cards['inactive'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final records = <EmployeePayrollItem>[];
    final deptSet = <String>{};
    final desigSet = <String>{};

    final ids = <String>{
      ...recordById.keys,
      ...empById.keys,
    }.toList()
      ..sort();

    for (final code in ids) {
      final record = recordById[code] ?? const <String, dynamic>{};
      final nestedEmp = record['employee'] is Map
          ? Map<String, dynamic>.from(record['employee'] as Map)
          : const <String, dynamic>{};
      final emp = <String, dynamic>{
        ...nestedEmp,
        ...?empById[code],
      };
      final summary = summaryMap[code] is Map
          ? Map<String, dynamic>.from(summaryMap[code] as Map)
          : const <String, dynamic>{};

      final weekOffs = weekOffMap[code] is List
          ? (weekOffMap[code] as List)
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList()
          : const <String>[];

      final compOffs = compOffsMap[code] is List
          ? (compOffsMap[code] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];

      final item = EmployeePayrollItem.fromApi(
        employee: emp,
        record: record,
        summary: summary,
        weekOffDates: weekOffs,
        compOffs: compOffs,
      );
      records.add(item);

      if (item.department.isNotEmpty && item.department != '-') {
        deptSet.add(item.department);
      }
      if (item.designation.isNotEmpty && item.designation != '-') {
        desigSet.add(item.designation);
      }
    }

    final depts = deptSet.toList()..sort();
    final desigs = desigSet.toList()..sort();

    final computedActive = records.where((e) => e.isActive).length;
    final computedInactive = records.where((e) => !e.isActive).length;

    EmployeePayrollStats buildStats(
      Map<String, dynamic> card, {
      required int fallbackTotal,
      required int fallbackActive,
      required int fallbackInactive,
      required double fallbackSalary,
      required double fallbackNet,
    }) {
      return EmployeePayrollStats(
        totalEmployees:
            (card['totalEmployees'] as num?)?.toInt() ?? fallbackTotal,
        activeEmployees:
            (card['activeEmployees'] as num?)?.toInt() ?? fallbackActive,
        inactiveEmployees:
            (card['inactiveEmployees'] as num?)?.toInt() ?? fallbackInactive,
        totalAssignedSalary: EmployeePayrollItem.formatInr(
          (card['totalAssignedSalary'] as num?)?.toDouble() ?? fallbackSalary,
        ),
        totalNetPay: EmployeePayrollItem.formatInr(
          (card['totalNetPay'] as num?)?.toDouble() ?? fallbackNet,
        ),
      );
    }

    return EmployeePayrollUi(
      records: records,
      stats: buildStats(
        payrollPage,
        fallbackTotal: records.length,
        fallbackActive: computedActive,
        fallbackInactive: computedInactive,
        fallbackSalary: 0,
        fallbackNet: 0,
      ),
      activeStats: buildStats(
        activeCard,
        fallbackTotal: computedActive,
        fallbackActive: computedActive,
        fallbackInactive: computedInactive,
        fallbackSalary: 0,
        fallbackNet: 0,
      ),
      inactiveStats: buildStats(
        inactiveCard,
        fallbackTotal: computedInactive,
        fallbackActive: computedActive,
        fallbackInactive: computedInactive,
        fallbackSalary: 0,
        fallbackNet: 0,
      ),
      departments: ['All Departments', ...depts],
      designations: ['All Designations', ...desigs],
      month: (json['month'] ?? '').toString(),
    );
  }
}

class EmployeePayrollItem {
  const EmployeePayrollItem({
    required this.id,
    required this.name,
    required this.code,
    required this.designation,
    required this.department,
    required this.initials,
    required this.status,
    required this.presentDays,
    required this.halfDays,
    required this.otHours,
    required this.otAmount,
    required this.paidDays,
    this.compOffs = '',
    this.compOffDays = 0,
    required this.woDates,
    required this.weekOffs,
    required this.workedOnWeekOff,
    required this.carryForwardWeekOffs,
    required this.earnedWeekOffs,
    required this.usedWeekOffs,
    required this.unearnedAbsentDays,
    required this.holidayCount,
    required this.holidayAmount,
    required this.lopDays,
    required this.lopAmount,
    required this.halfDayDeduction,
    required this.deductions,
    required this.manualDeduction,
    required this.actSal,
    required this.calcSal,
    required this.holdText,
    required this.netPay,
    this.invoiceUrl = '',
    this.paymentStatus = 'Pending',
    this.hasAmberAccent = false,
    this.dailyRate = 0,
    this.calendarDays = 30,
    this.payableDays = 0,
    this.month = '',
    this.weekOffDatesList = const [],
  });

  final String id;
  final String name;
  final String code;
  final String designation;
  final String department;
  final String initials;
  final String status;
  final double presentDays;
  final double halfDays;
  final String otHours;
  final String otAmount;
  final double paidDays;
  final String compOffs;
  final double compOffDays;
  final String woDates;
  final double weekOffs;
  final double workedOnWeekOff;
  final double carryForwardWeekOffs;
  final double earnedWeekOffs;
  final double usedWeekOffs;
  final double unearnedAbsentDays;
  final double holidayCount;
  final String holidayAmount;
  final double lopDays;
  final String lopAmount;
  final String halfDayDeduction;
  final String deductions;
  final String manualDeduction;
  final String actSal;
  final String calcSal;
  final String holdText;
  final String netPay;
  final String invoiceUrl;
  final String paymentStatus;
  final bool hasAmberAccent;
  final double dailyRate;
  final int calendarDays;
  final double payableDays;
  final String month;
  final List<String> weekOffDatesList;

  String get dailyRateStr => '₹${dailyRate.toStringAsFixed(2)}/day';

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  factory EmployeePayrollItem.fromApi({
    required Map<String, dynamic> employee,
    required Map<String, dynamic> record,
    required Map<String, dynamic> summary,
    required List<String> weekOffDates,
    required List<Map<String, dynamic>> compOffs,
  }) {
    num? n(Map<String, dynamic> a, Map<String, dynamic> b, String key) =>
        (a[key] as num?) ?? (b[key] as num?);

    String s(Map<String, dynamic> a, Map<String, dynamic> b, String key) =>
        (a[key] ?? b[key] ?? '').toString().trim();

    final code = s(record, employee, 'employeeId');
    final name = s(record, employee, 'name');
    final designation = s(record, employee, 'designation').isNotEmpty
        ? s(record, employee, 'designation')
        : s(record, employee, 'role');
    final department = s(record, employee, 'department');

    // Payroll active/inactive must follow record.isInactive (cards.active).
    // Do not OR with employee master status — that marks almost everyone inactive.
    final status = _resolveInactive(record, employee) ? 'INACTIVE' : 'ACTIVE';

    final presentDays =
        (n(record, summary, 'presentDays') ?? 0).toDouble();
    final halfDays =
        (n(record, summary, 'halfDayWorking') ?? 0).toDouble();
    final ot = (n(record, summary, 'overTimeHours') ??
            n(record, summary, 'otHours') ??
            0)
        .toDouble();
    final paidDays = (n(record, summary, 'totalWorkingDays') ??
            n(record, summary, 'workingDays') ??
            0)
        .toDouble();

    final salary = (n(record, summary, 'salaryPerMonth') ??
            n(record, summary, 'salaryPerMonthSnapshot') ??
            (employee['salaryPerMonth'] as num?) ??
            0)
        .toDouble();
    final calc = (n(record, summary, 'calculatedSalary') ??
            n(record, summary, 'baseCalculatedSalary') ??
            0)
        .toDouble();
    final finalPay = (n(record, summary, 'finalPay') ?? calc).toDouble();

    final paymentStatus = s(record, employee, 'paymentStatus').isNotEmpty
        ? s(record, employee, 'paymentStatus')
        : (summary['paymentStatus'] ?? 'Pending').toString().trim();
    final holdText = paymentStatus.toLowerCase() == 'pending'
        ? (finalPay > 0 ? '+Add' : '-')
        : paymentStatus;

    final compOffDays =
        (n(record, const {}, 'compOffDays') ?? compOffs.length).toDouble();
    final compLabel = compOffs
        .map((e) {
          final leaveDate = (e['leaveDate'] ?? '').toString();
          if (leaveDate.length >= 10) {
            return leaveDate.substring(8, 10).replaceFirst(RegExp(r'^0'), '');
          }
          return '';
        })
        .where((e) => e.isNotEmpty)
        .join(', ');
    final compDisplay = compLabel.isNotEmpty
        ? compLabel
        : (compOffDays > 0 ? _numLabel(compOffDays) : '');

    return EmployeePayrollItem(
      id: (employee['_id'] ?? code).toString(),
      name: name.isEmpty ? 'Unnamed' : name,
      code: code,
      designation: designation.isEmpty ? '-' : designation,
      department: department.isEmpty ? '-' : department,
      initials: _initials(name),
      status: status,
      presentDays: presentDays,
      halfDays: halfDays,
      otHours: _otLabel(ot),
      otAmount: formatInr(
        (n(record, summary, 'finalOTAmount') ??
                n(record, summary, 'otAmount') ??
                0)
            .toDouble(),
      ),
      paidDays: paidDays,
      compOffs: compDisplay,
      compOffDays: compOffDays,
      woDates: _weekOffLabel(weekOffDates),
      weekOffs: (n(record, summary, 'weekOffs') ?? 0).toDouble(),
      workedOnWeekOff: (n(record, const {}, 'workedOnWeekOff') ?? 0).toDouble(),
      carryForwardWeekOffs:
          (n(record, const {}, 'carryForwardWeekOffs') ?? 0).toDouble(),
      earnedWeekOffs: (n(record, const {}, 'earnedWeekOffs') ?? 0).toDouble(),
      usedWeekOffs: (n(record, const {}, 'usedWeekOffs') ?? 0).toDouble(),
      unearnedAbsentDays:
          (n(record, const {}, 'unearnedAbsentDays') ?? 0).toDouble(),
      holidayCount: (n(record, summary, 'holidayCount') ??
              n(record, summary, 'holidays') ??
              0)
          .toDouble(),
      holidayAmount: formatInr(
        (n(record, const {}, 'holidayAmount') ?? 0).toDouble(),
      ),
      lopDays: (n(record, const {}, 'lopDays') ?? 0).toDouble(),
      lopAmount: formatInr(
        (n(record, const {}, 'lopAmount') ?? 0).toDouble(),
      ),
      halfDayDeduction: formatInr(
        (n(record, const {}, 'halfDayDeduction') ?? 0).toDouble(),
      ),
      deductions: formatInr(
        (n(record, const {}, 'deductions') ?? 0).toDouble(),
      ),
      manualDeduction: formatInr(
        (n(record, const {}, 'manualDeduction') ?? 0).toDouble(),
      ),
      actSal: formatInr(salary),
      calcSal: formatInr(calc),
      holdText: holdText,
      netPay: formatInr(finalPay),
      invoiceUrl: s(record, employee, 'invoiceUrl'),
      paymentStatus: paymentStatus,
      hasAmberAccent: status == 'INACTIVE' || finalPay <= 0,
      dailyRate: (n(record, summary, 'salaryPerDay') ??
              (salary > 0 &&
                      (n(record, summary, 'daysInMonth') ??
                              n(record, summary, 'monthDays') ??
                              30) >
                          0
                  ? salary /
                      (n(record, summary, 'daysInMonth') ??
                              n(record, summary, 'monthDays') ??
                              30)
                          .toDouble()
                  : 0))
          .toDouble(),
      calendarDays: (n(record, summary, 'daysInMonth') ??
              n(record, summary, 'monthDays') ??
              30)
          .toInt(),
      payableDays: (n(record, summary, 'totalWorkingDays') ??
              n(record, summary, 'workingDays') ??
              paidDays)
          .toDouble(),
      month: s(record, const {}, 'month').isNotEmpty
          ? s(record, const {}, 'month')
          : (summary['month'] ?? '').toString(),
      weekOffDatesList: weekOffDates,
    );
  }

  static String _numLabel(double v) {
    if (v == v.roundToDouble()) return '${v.toInt()}';
    return v.toString();
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      final s = parts.first;
      return (s.length >= 2 ? s.substring(0, 2) : s).toUpperCase();
    }
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  static String _otLabel(double hours) {
    if (hours <= 0) return '-';
    final whole = hours.truncate();
    final mins = ((hours - whole) * 60).round();
    if (mins == 0) return '+$whole h';
    return '+$whole h ${mins}m';
  }

  static String _weekOffLabel(List<String> dates) {
    if (dates.isEmpty) return '-';
    final days = dates.map((d) {
      if (d.length >= 10) {
        return d.substring(8, 10).replaceFirst(RegExp(r'^0'), '');
      }
      return d;
    }).where((e) => e.isNotEmpty);
    final joined = days.join(', ');
    return joined.isEmpty ? '-' : joined;
  }

  static String formatInr(double value) {
    final n = value.round();
    final western = _westernComma(n.abs());
    return n < 0 ? '-₹$western' : '₹$western';
  }

  static bool _resolveInactive(
    Map<String, dynamic> record,
    Map<String, dynamic> employee,
  ) {
    if (record.containsKey('isInactive')) {
      final v = record['isInactive'];
      if (v is bool) return v;
      if (v is num) return v != 0;
      final s = v?.toString().trim().toLowerCase() ?? '';
      return s == 'true' || s == '1' || s == 'inactive';
    }
    final empStatus = (employee['status'] ?? '').toString().trim().toLowerCase();
    if (empStatus == 'inactive') return true;
    if (empStatus == 'active') return false;
    if (employee['isActive'] is bool) return !(employee['isActive'] as bool);
    return false;
  }

  static String _westernComma(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
