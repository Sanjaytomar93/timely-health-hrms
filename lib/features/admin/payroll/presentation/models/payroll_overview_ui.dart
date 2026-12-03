class PayrollStatCardData {
  const PayrollStatCardData({
    required this.totalPayroll,
    required this.totalPayrollSubtitle,
    required this.pendingAmount,
    required this.pendingSubtitle,
    required this.paidAmount,
    required this.paidSubtitle,
    required this.totalEmployees,
    required this.employeesSubtitle,
  });

  final String totalPayroll;
  final String totalPayrollSubtitle;
  final String pendingAmount;
  final String pendingSubtitle;
  final String paidAmount;
  final String paidSubtitle;
  final int totalEmployees;
  final String employeesSubtitle;
}

class PayrollTrendBar {
  const PayrollTrendBar({
    required this.month,
    required this.grossMillion,
    required this.netMillion,
    this.isHighlighted = false,
  });

  final String month;
  final double grossMillion;
  final double netMillion;
  final bool isHighlighted;
}

class PayrollLineItem {
  const PayrollLineItem({
    required this.title,
    required this.amount,
    this.isHighlight = false,
    this.isDeduction = false,
  });

  final String title;
  final String amount;
  final bool isHighlight;
  final bool isDeduction;
}

class AttendanceImpactSummary {
  const AttendanceImpactSummary({
    required this.presentDays,
    required this.halfDays,
    required this.weekoffs,
    required this.compOffs,
    required this.overtimeHours,
    required this.activeStaff,
  });

  final String presentDays;
  final String halfDays;
  final String weekoffs;
  final String compOffs;
  final String overtimeHours;
  final String activeStaff;
}

class EmployeePayrollRecord {
  const EmployeePayrollRecord({
    required this.id,
    required this.name,
    required this.code,
    required this.role,
    required this.department,
    required this.initials,
    required this.status, // PENDING, NA, PAID
    required this.presentDays,
    required this.halfDays,
    required this.otHours,
    required this.basicText,
    required this.lopDedText,
    required this.netSalary,
  });

  final String id;
  final String name;
  final String code;
  final String role;
  final String department;
  final String initials;
  final String status;
  final String presentDays;
  final String halfDays;
  final String otHours;
  final String basicText;
  final String lopDedText;
  final String netSalary;
}

class DepartmentPayrollBarData {
  const DepartmentPayrollBarData({
    required this.name,
    required this.budget,
    required this.spent,
    required this.count,
    required this.paidCount,
  });

  final String name;
  final double budget;
  final double spent;
  final int count;
  final int paidCount;
}

class DepartmentProgressItem {
  const DepartmentProgressItem({
    required this.name,
    required this.progress,
  });

  final String name;
  final double progress;
}

class PayrollDashboardStats {
  const PayrollDashboardStats({
    required this.totalEmployees,
    required this.activeEmployees,
    required this.inactiveEmployees,
    required this.allEmployees,
    required this.processedCount,
    required this.pendingCount,
    required this.paidCount,
    required this.withDeductionsCount,
    required this.onHoldCount,
    required this.totalGrossPayroll,
    required this.totalNetPay,
    required this.totalPaidAmount,
    required this.totalPendingAmount,
    required this.totalDeductions,
    required this.totalAssignedSalary,
    required this.budgetUtilization,
    required this.completedPct,
    required this.inProgressPct,
    required this.delayedPct,
    required this.notStartedPct,
    required this.activeDepartmentsCount,
  });

  final int totalEmployees;
  final int activeEmployees;
  final int inactiveEmployees;
  final int allEmployees;
  final int processedCount;
  final int pendingCount;
  final int paidCount;
  final int withDeductionsCount;
  final int onHoldCount;
  final double totalGrossPayroll;
  final double totalNetPay;
  final double totalPaidAmount;
  final double totalPendingAmount;
  final double totalDeductions;
  final double totalAssignedSalary;
  final double budgetUtilization;
  final double completedPct;
  final double inProgressPct;
  final double delayedPct;
  final double notStartedPct;
  final int activeDepartmentsCount;

  static const empty = PayrollDashboardStats(
    totalEmployees: 0,
    activeEmployees: 0,
    inactiveEmployees: 0,
    allEmployees: 0,
    processedCount: 0,
    pendingCount: 0,
    paidCount: 0,
    withDeductionsCount: 0,
    onHoldCount: 0,
    totalGrossPayroll: 0,
    totalNetPay: 0,
    totalPaidAmount: 0,
    totalPendingAmount: 0,
    totalDeductions: 0,
    totalAssignedSalary: 0,
    budgetUtilization: 0,
    completedPct: 0,
    inProgressPct: 0,
    delayedPct: 0,
    notStartedPct: 0,
    activeDepartmentsCount: 0,
  );
}

class PayrollOverviewUi {
  const PayrollOverviewUi({
    required this.stats,
    required this.trendBars,
    required this.earnings,
    required this.grossSalaryTotal,
    required this.deductions,
    required this.totalDeductions,
    required this.impact,
    required this.records,
    required this.allStats,
    required this.activeStats,
    required this.inactiveStats,
    this.allDeptBars = const [],
    this.activeDeptBars = const [],
    this.inactiveDeptBars = const [],
    this.allProgressItems = const [],
    this.activeProgressItems = const [],
    this.inactiveProgressItems = const [],
    this.departments = const ['All Depts'],
    this.month = '',
  });

  final PayrollStatCardData stats;
  final List<PayrollTrendBar> trendBars;
  final List<PayrollLineItem> earnings;
  final String grossSalaryTotal;
  final List<PayrollLineItem> deductions;
  final String totalDeductions;
  final AttendanceImpactSummary impact;
  final List<EmployeePayrollRecord> records;

  final PayrollDashboardStats allStats;
  final PayrollDashboardStats activeStats;
  final PayrollDashboardStats inactiveStats;

  final List<DepartmentPayrollBarData> allDeptBars;
  final List<DepartmentPayrollBarData> activeDeptBars;
  final List<DepartmentPayrollBarData> inactiveDeptBars;

  final List<DepartmentProgressItem> allProgressItems;
  final List<DepartmentProgressItem> activeProgressItems;
  final List<DepartmentProgressItem> inactiveProgressItems;

  final List<String> departments;
  final String month;

  PayrollDashboardStats statsForTab(String tab) {
    switch (tab) {
      case 'ACTIVE':
        return activeStats;
      case 'INACTIVE':
        return inactiveStats;
      case 'ALL':
      default:
        return allStats;
    }
  }

  List<DepartmentPayrollBarData> deptBarsForTab(String tab) {
    switch (tab) {
      case 'ACTIVE':
        return activeDeptBars.isNotEmpty ? activeDeptBars : allDeptBars;
      case 'INACTIVE':
        return inactiveDeptBars.isNotEmpty ? inactiveDeptBars : allDeptBars;
      case 'ALL':
      default:
        return allDeptBars;
    }
  }

  List<DepartmentProgressItem> progressItemsForTab(String tab) {
    switch (tab) {
      case 'ACTIVE':
        return activeProgressItems.isNotEmpty
            ? activeProgressItems
            : allProgressItems;
      case 'INACTIVE':
        return inactiveProgressItems.isNotEmpty
            ? inactiveProgressItems
            : allProgressItems;
      case 'ALL':
      default:
        return allProgressItems;
    }
  }

  static String formatInr(double value) {
    final n = value.round();
    final s = _westernComma(n.abs());
    return n < 0 ? '-₹$s' : '₹$s';
  }

  static String formatShort(double value) {
    final absVal = value.abs();
    if (absVal >= 10000000) {
      final v = value / 10000000;
      return '${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(1)}Cr';
    } else if (absVal >= 1000000) {
      final v = value / 1000000;
      return '${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(1)}M';
    } else if (absVal >= 1000) {
      final k = (value / 1000).round();
      return '${k}k';
    }
    return value.round().toString();
  }

  static String _westernComma(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    final len = s.length;
    for (var i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(s[i]);
    }
    return buf.toString();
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

  static double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic v) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? 0;
    return 0;
  }

  static bool _resolveInactive(Map<String, dynamic> record) {
    if (record.containsKey('isInactive')) {
      final v = record['isInactive'];
      if (v is bool) return v;
      if (v is num) return v != 0;
      final s = v?.toString().trim().toLowerCase() ?? '';
      return s == 'true' || s == '1' || s == 'inactive';
    }
    final status = (record['status'] ?? '').toString().trim().toLowerCase();
    if (status == 'inactive') return true;
    if (status == 'active') return false;
    if (record['isActive'] is bool) return !(record['isActive'] as bool);
    return false;
  }

  static PayrollDashboardStats _parseCard(
    Map<String, dynamic> card, {
    required int fallbackTotal,
    required int fallbackActive,
    required int fallbackInactive,
  }) {
    final hasStatusAnalytics = card['statusAnalytics'] is Map;
    final statusAnalytics = hasStatusAnalytics
        ? Map<String, dynamic>.from(card['statusAnalytics'] as Map)
        : const <String, dynamic>{};

    final totalEmployees = _toInt(card['totalEmployees']) != 0
        ? _toInt(card['totalEmployees'])
        : _toInt(card['allEmployees']);
    final activeEmployees = _toInt(card['activeEmployees']);
    final inactiveEmployees = _toInt(card['inactiveEmployees']);
    final allEmployees = _toInt(card['allEmployees']) != 0
        ? _toInt(card['allEmployees'])
        : totalEmployees;

    final completed = _toInt(statusAnalytics['completed']);
    final inProgress = _toInt(statusAnalytics['inProgress']);
    final delayed = _toInt(statusAnalytics['delayed']);
    final notStarted = _toInt(statusAnalytics['notStarted']);

    final completedPct = _toDouble(statusAnalytics['completedPct']);
    final inProgressPct = _toDouble(statusAnalytics['inProgressPct']);
    final delayedPct = _toDouble(statusAnalytics['delayedPct']);
    final notStartedPct = _toDouble(statusAnalytics['notStartedPct']);

    final totalGross = _toDouble(card['totalGrossPayroll']);
    final totalNet = _toDouble(card['totalNetPay']);
    final totalPaid = _toDouble(card['totalPaidAmount']);
    final totalPending = _toDouble(card['totalPendingAmount']);
    final totalDed = _toDouble(card['totalDeductions']);
    final totalAssigned = _toDouble(card['totalAssignedSalary']);
    final budgetUtil = _toDouble(card['budgetUtilization']);

    final rawDeptBars = card['departmentBarData'] is List
        ? (card['departmentBarData'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return PayrollDashboardStats(
      totalEmployees: totalEmployees != 0 ? totalEmployees : fallbackTotal,
      activeEmployees: activeEmployees != 0 ? activeEmployees : fallbackActive,
      inactiveEmployees:
          inactiveEmployees != 0 ? inactiveEmployees : fallbackInactive,
      allEmployees: allEmployees != 0 ? allEmployees : fallbackTotal,
      processedCount:
          hasStatusAnalytics ? completed : _toInt(card['processedCount']),
      pendingCount:
          hasStatusAnalytics ? inProgress : _toInt(card['pendingCount']),
      paidCount:
          hasStatusAnalytics ? completed : _toInt(card['processedCount']),
      withDeductionsCount: delayed,
      onHoldCount: notStarted,
      totalGrossPayroll: totalGross,
      totalNetPay: totalNet,
      totalPaidAmount: totalPaid,
      totalPendingAmount: totalPending,
      totalDeductions: totalDed,
      totalAssignedSalary: totalAssigned,
      budgetUtilization: budgetUtil,
      completedPct: completedPct,
      inProgressPct: inProgressPct,
      delayedPct: delayedPct,
      notStartedPct: notStartedPct,
      activeDepartmentsCount: rawDeptBars.length,
    );
  }

  factory PayrollOverviewUi.fromBulkPayrollJson(Map<String, dynamic> json) {
    final cards = json['cards'] is Map
        ? Map<String, dynamic>.from(json['cards'] as Map)
        : const <String, dynamic>{};

    final allCard = cards['all'] is Map
        ? Map<String, dynamic>.from(cards['all'] as Map)
        : (cards['payrollPage'] is Map
            ? Map<String, dynamic>.from(cards['payrollPage'] as Map)
            : const <String, dynamic>{});

    final activeCard = cards['active'] is Map
        ? Map<String, dynamic>.from(cards['active'] as Map)
        : (cards['dashboard'] is Map
            ? Map<String, dynamic>.from(cards['dashboard'] as Map)
            : const <String, dynamic>{});

    final inactiveCard = cards['inactive'] is Map
        ? Map<String, dynamic>.from(cards['inactive'] as Map)
        : const <String, dynamic>{};

    final rawRecords = json['records'] is List
        ? (json['records'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    final records = <EmployeePayrollRecord>[];
    final deptSet = <String>{};

    for (var i = 0; i < rawRecords.length; i++) {
      final r = rawRecords[i];
      final empId = (r['employeeId'] ?? r['_id'] ?? 'emp_$i').toString().trim();
      final name = (r['name'] ?? '').toString().trim();
      final dept = (r['department'] ?? '').toString().trim();
      final role = (r['designation'] ?? r['role'] ?? '').toString().trim();

      if (dept.isNotEmpty && dept != '-') {
        deptSet.add(dept);
      }

      final isInactive = _resolveInactive(r);
      final paymentStatus =
          (r['paymentStatus'] ?? '').toString().trim().toLowerCase();
      final status =
          isInactive ? 'NA' : (paymentStatus == 'pending' ? 'PENDING' : 'PAID');

      final deductions = _toDouble(r['deductions'] ?? r['lopAmount']);
      final presentDays = _toInt(r['presentDays']);
      final halfDays = _toDouble(r['halfDayWorking']);
      final ot = _toDouble(r['overTimeHours'] ?? r['otHours']);

      final basic = _toDouble(r['basicPay'] ?? r['salaryPerMonth']);
      final net = _toDouble(r['finalPay'] ?? r['calculatedSalary']);

      records.add(
        EmployeePayrollRecord(
          id: empId.isNotEmpty ? empId : 'emp_$i',
          name: name.isNotEmpty ? name : 'Employee',
          code: empId,
          role: role.isNotEmpty ? role : 'Staff',
          department: dept.isNotEmpty ? dept : 'General',
          initials: _initials(name),
          status: status,
          presentDays: '$presentDays d',
          halfDays: halfDays == halfDays.roundToDouble()
              ? '${halfDays.toInt()}'
              : '$halfDays',
          otHours:
              '${ot == ot.roundToDouble() ? ot.toInt() : ot.toStringAsFixed(1)} hrs',
          basicText: basic <= 0 ? '-' : formatInr(basic),
          lopDedText: deductions <= 0
              ? '₹0'
              : '-₹${_westernComma(deductions.round())}',
          netSalary: formatInr(net),
        ),
      );
    }

    final computedActive = records.where((r) => r.status != 'NA').length;
    final computedInactive = records.where((r) => r.status == 'NA').length;

    final allStats = _parseCard(
      allCard.isNotEmpty ? allCard : activeCard,
      fallbackTotal: rawRecords.length,
      fallbackActive: computedActive,
      fallbackInactive: computedInactive,
    );
    final activeStats = _parseCard(
      activeCard,
      fallbackTotal: computedActive,
      fallbackActive: computedActive,
      fallbackInactive: computedInactive,
    );
    final inactiveStats = _parseCard(
      inactiveCard,
      fallbackTotal: computedInactive,
      fallbackActive: computedActive,
      fallbackInactive: computedInactive,
    );

    List<DepartmentPayrollBarData> parseDeptBars(Map<String, dynamic> card) {
      final list = card['departmentBarData'] is List
          ? (card['departmentBarData'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];
      return list.map((d) {
        return DepartmentPayrollBarData(
          name: (d['name'] ?? '').toString(),
          budget: _toDouble(d['budget']),
          spent: _toDouble(d['spent']),
          count: _toInt(d['count']),
          paidCount: _toInt(d['paidCount']),
        );
      }).toList();
    }

    final allDeptBars =
        parseDeptBars(allCard.isNotEmpty ? allCard : activeCard);
    final activeDeptBars = parseDeptBars(activeCard);
    final inactiveDeptBars = parseDeptBars(inactiveCard);

    for (final d in allDeptBars) {
      if (d.name.isNotEmpty && d.name != '-') {
        deptSet.add(d.name);
      }
    }

    final sortedDepts = deptSet.toList()..sort();

    List<DepartmentProgressItem> parseProgress(
      Map<String, dynamic> card,
      List<DepartmentPayrollBarData> bars,
    ) {
      if (card['progressItems'] is List &&
          (card['progressItems'] as List).isNotEmpty) {
        return (card['progressItems'] as List)
            .whereType<Map>()
            .map((p) => DepartmentProgressItem(
                  name: (p['name'] ?? '').toString(),
                  progress: _toDouble(p['progress']),
                ))
            .toList();
      }

      final items = <DepartmentProgressItem>[];
      for (final bar in bars) {
        final pct = bar.budget > 0 ? (bar.spent / bar.budget * 100) : 100.0;
        items.add(DepartmentProgressItem(
          name: bar.name,
          progress: pct.roundToDouble(),
        ));
      }
      for (final dept in sortedDepts) {
        if (!items.any((it) => it.name.toLowerCase() == dept.toLowerCase())) {
          items.add(DepartmentProgressItem(
            name: dept,
            progress: 100.0,
          ));
        }
      }
      return items.isNotEmpty ? items : sample().allProgressItems;
    }

    final allProgress = parseProgress(
      allCard.isNotEmpty ? allCard : activeCard,
      allDeptBars,
    );
    final activeProgress = parseProgress(activeCard, activeDeptBars);
    final inactiveProgress = parseProgress(inactiveCard, inactiveDeptBars);

    final totals = activeCard['totals'] is Map
        ? Map<String, dynamic>.from(activeCard['totals'] as Map)
        : const <String, dynamic>{};

    final earnings = [
      PayrollLineItem(
        title: 'Basic Salary',
        amount: formatInr(_toDouble(totals['totalBasic'])),
      ),
      PayrollLineItem(
        title: 'HRA',
        amount: formatInr(_toDouble(totals['totalHra'])),
      ),
      PayrollLineItem(
        title: 'Conveyance',
        amount: formatInr(_toDouble(totals['totalConveyance'])),
      ),
      PayrollLineItem(
        title: 'Medical',
        amount: formatInr(_toDouble(totals['totalMedical'])),
      ),
      PayrollLineItem(
        title: 'Performance',
        amount: formatInr(_toDouble(totals['totalPerformance'])),
      ),
      PayrollLineItem(
        title: 'Special Allowance',
        amount: formatInr(_toDouble(totals['totalSpecial'])),
      ),
      PayrollLineItem(
        title: 'Public Holiday',
        amount: formatInr(_toDouble(totals['totalHolidayAmount'])),
      ),
      PayrollLineItem(
        title: 'Comp-off (${_toInt(totals['totalCompOffDays'])} days)',
        amount: formatInr(_toDouble(totals['totalCompOffAmount'])),
        isHighlight: true,
      ),
      PayrollLineItem(
        title: 'Overtime',
        amount: formatInr(_toDouble(totals['totalOT'])),
      ),
    ];

    final deductionsList = [
      PayrollLineItem(
        title: 'LOP / Absent',
        amount: '-${formatInr(_toDouble(totals['totalLOP']))}',
        isDeduction: true,
      ),
      PayrollLineItem(
        title: 'Half Day Deduction',
        amount: '-${formatInr(_toDouble(totals['totalHalfDayDed']))}',
        isDeduction: true,
      ),
      PayrollLineItem(
        title: 'ESI / GMC',
        amount: '-${formatInr(_toDouble(totals['totalGMC']))}',
      ),
      PayrollLineItem(
        title: 'Professional Tax',
        amount: '-${formatInr(_toDouble(totals['totalProfTax']))}',
        isDeduction: true,
      ),
      PayrollLineItem(
        title: 'Other Deductions',
        amount: '-${formatInr(_toDouble(totals['totalOtherDed']))}',
      ),
      PayrollLineItem(
        title: 'Manual Deduction',
        amount: '-${formatInr(_toDouble(totals['totalManualDeduction']))}',
      ),
    ];

    final impact = AttendanceImpactSummary(
      presentDays: '${_toInt(totals['totalPresentDays'])} days',
      halfDays: '${_toDouble(totals['totalLeavesDays'])} days',
      weekoffs: '${_toInt(totals['totalWeekoffs'])} days',
      compOffs: '${_toInt(totals['totalCompOffDays'])} days',
      overtimeHours: '${_toDouble(totals['totalOTHours'])} hrs',
      activeStaff: '$computedActive Staff',
    );

    return PayrollOverviewUi(
      stats: PayrollStatCardData(
        totalPayroll: formatInr(allStats.totalNetPay),
        totalPayrollSubtitle: 'paid + pending net payroll',
        pendingAmount: formatInr(allStats.totalPendingAmount),
        pendingSubtitle: 'pending net payroll',
        paidAmount: formatInr(allStats.totalPaidAmount),
        paidSubtitle: 'paid net payroll',
        totalEmployees: allStats.allEmployees,
        employeesSubtitle:
            '${allStats.processedCount} Paid • ${allStats.pendingCount} Pending',
      ),
      trendBars: sample().trendBars,
      earnings: earnings,
      grossSalaryTotal: formatInr(allStats.totalGrossPayroll),
      deductions: deductionsList,
      totalDeductions: '-${formatInr(allStats.totalDeductions)}',
      impact: impact,
      records: records,
      allStats: allStats,
      activeStats: activeStats,
      inactiveStats: inactiveStats,
      allDeptBars: allDeptBars,
      activeDeptBars: activeDeptBars,
      inactiveDeptBars: inactiveDeptBars,
      allProgressItems: allProgress,
      activeProgressItems: activeProgress,
      inactiveProgressItems: inactiveProgress,
      departments: ['All Depts', ...sortedDepts],
      month: (json['month'] ?? '').toString(),
    );
  }

  static PayrollOverviewUi sample() {
    const statsAll = PayrollDashboardStats(
      totalEmployees: 64,
      activeEmployees: 25,
      inactiveEmployees: 39,
      allEmployees: 64,
      processedCount: 63,
      pendingCount: 0,
      paidCount: 63,
      withDeductionsCount: 1,
      onHoldCount: 0,
      totalGrossPayroll: 501043,
      totalNetPay: 501043,
      totalPaidAmount: 498140,
      totalPendingAmount: 2903,
      totalDeductions: 920141,
      totalAssignedSalary: 1420831,
      budgetUtilization: 99.4,
      completedPct: 98.4,
      inProgressPct: 0.0,
      delayedPct: 1.6,
      notStartedPct: 0.0,
      activeDepartmentsCount: 6,
    );

    const statsActive = PayrollDashboardStats(
      totalEmployees: 25,
      activeEmployees: 25,
      inactiveEmployees: 39,
      allEmployees: 64,
      processedCount: 24,
      pendingCount: 0,
      paidCount: 24,
      withDeductionsCount: 1,
      onHoldCount: 0,
      totalGrossPayroll: 418893,
      totalNetPay: 418893,
      totalPaidAmount: 415990,
      totalPendingAmount: 2903,
      totalDeductions: 205460,
      totalAssignedSalary: 624000,
      budgetUtilization: 99.3,
      completedPct: 96.0,
      inProgressPct: 0.0,
      delayedPct: 4.0,
      notStartedPct: 0.0,
      activeDepartmentsCount: 6,
    );

    const statsInactive = PayrollDashboardStats(
      totalEmployees: 39,
      activeEmployees: 25,
      inactiveEmployees: 39,
      allEmployees: 64,
      processedCount: 39,
      pendingCount: 0,
      paidCount: 39,
      withDeductionsCount: 0,
      onHoldCount: 0,
      totalGrossPayroll: 82150,
      totalNetPay: 82150,
      totalPaidAmount: 82150,
      totalPendingAmount: 0,
      totalDeductions: 714681,
      totalAssignedSalary: 796831,
      budgetUtilization: 100.0,
      completedPct: 100.0,
      inProgressPct: 0.0,
      delayedPct: 0.0,
      notStartedPct: 0.0,
      activeDepartmentsCount: 6,
    );

    final deptBars = [
      const DepartmentPayrollBarData(
        name: 'Developer',
        budget: 119991,
        spent: 117088,
        count: 11,
        paidCount: 10,
      ),
      const DepartmentPayrollBarData(
        name: 'Management',
        budget: 106000,
        spent: 106000,
        count: 3,
        paidCount: 3,
      ),
      const DepartmentPayrollBarData(
        name: 'Consultant',
        budget: 79097,
        spent: 79097,
        count: 7,
        paidCount: 7,
      ),
      const DepartmentPayrollBarData(
        name: 'Sales',
        budget: 55161,
        spent: 55161,
        count: 4,
        paidCount: 4,
      ),
      const DepartmentPayrollBarData(
        name: 'Laboratory Medicine',
        budget: 44128,
        spent: 44128,
        count: 12,
        paidCount: 12,
      ),
      const DepartmentPayrollBarData(
        name: 'Digital Marketing',
        budget: 41505,
        spent: 41505,
        count: 8,
        paidCount: 8,
      ),
    ];

    final progressItems = [
      const DepartmentProgressItem(name: 'Developer', progress: 98),
      const DepartmentProgressItem(name: 'Management', progress: 100),
      const DepartmentProgressItem(name: 'Consultant', progress: 100),
      const DepartmentProgressItem(name: 'Sales', progress: 100),
      const DepartmentProgressItem(name: 'Laboratory Medicine', progress: 100),
      const DepartmentProgressItem(name: 'Digital Marketing', progress: 100),
      const DepartmentProgressItem(name: 'Marketing', progress: 100),
      const DepartmentProgressItem(name: 'Medical', progress: 100),
    ];

    return PayrollOverviewUi(
      stats: const PayrollStatCardData(
        totalPayroll: '₹501,043',
        totalPayrollSubtitle: 'paid + pending net payroll',
        pendingAmount: '₹2,903',
        pendingSubtitle: 'pending net payroll',
        paidAmount: '₹498,140',
        paidSubtitle: 'paid net payroll',
        totalEmployees: 64,
        employeesSubtitle: '63 Paid • 1 Pending',
      ),
      trendBars: const [
        PayrollTrendBar(month: 'May', grossMillion: 12.0, netMillion: 10.6),
        PayrollTrendBar(month: 'Jun', grossMillion: 13.5, netMillion: 11.9),
        PayrollTrendBar(month: 'Jul', grossMillion: 14.1, netMillion: 12.3),
        PayrollTrendBar(month: 'Aug', grossMillion: 15.0, netMillion: 13.2),
        PayrollTrendBar(month: 'Sep', grossMillion: 16.5, netMillion: 14.8),
        PayrollTrendBar(
          month: 'Oct',
          grossMillion: 17.2,
          netMillion: 15.1,
          isHighlighted: true,
        ),
      ],
      earnings: const [
        PayrollLineItem(title: 'Basic Salary', amount: '₹7,19,072'),
        PayrollLineItem(title: 'HRA', amount: '₹55,597'),
        PayrollLineItem(title: 'Conveyance', amount: '₹29,532'),
      ],
      grossSalaryTotal: '₹5,01,043',
      deductions: const [
        PayrollLineItem(
          title: 'LOP / Absent',
          amount: '-₹9,19,788',
          isDeduction: true,
        ),
      ],
      totalDeductions: '-₹9,20,141',
      impact: const AttendanceImpactSummary(
        presentDays: '558 days',
        halfDays: '0.25 days',
        weekoffs: '74 days',
        compOffs: '2 days',
        overtimeHours: '354.9 hrs',
        activeStaff: '25 Staff',
      ),
      records: const [
        EmployeePayrollRecord(
          id: 'TH001',
          name: 'G NARESH KUMAR',
          code: 'TH001',
          role: 'Phlebotomist',
          department: 'Consultant',
          initials: 'NK',
          status: 'PAID',
          presentDays: '28 d',
          halfDays: '0',
          otHours: '3.1 hrs',
          basicText: '₹15,000',
          lopDedText: '-₹484',
          netSalary: '₹14,516',
        ),
      ],
      allStats: statsAll,
      activeStats: statsActive,
      inactiveStats: statsInactive,
      allDeptBars: deptBars,
      activeDeptBars: deptBars,
      inactiveDeptBars: const [],
      allProgressItems: progressItems,
      activeProgressItems: progressItems,
      inactiveProgressItems: const [],
      departments: const [
        'All Depts',
        'Consultant',
        'Developer',
        'Digital Marketing',
        'Laboratory Medicine',
        'Management',
        'Marketing',
        'Medical',
        'Nursing',
        'Sales',
      ],
      month: '2026-10',
    );
  }
}
