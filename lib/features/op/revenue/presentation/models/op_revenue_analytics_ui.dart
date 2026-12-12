import 'package:flutter/material.dart';

class OpRevenueGrandTotalUi {
  const OpRevenueGrandTotalUi({
    required this.totalRevenue,
    required this.revenueTarget,
    required this.shortfallText,
    required this.footfallTotal,
    required this.footfallTarget,
    required this.conversionRate,
    required this.targetProgressPercent,
    required this.shortfallPercent,
    required this.cash,
    required this.online,
    required this.due,
    this.clinicRevenue = '₹0',
    this.clinicTarget = '₹0',
    this.clinicFootfall = '0',
    this.clinicFootfallTarget = '0',
    this.clinicShortfall = 'No target set',
    this.clinicIsSurplus = false,
    this.labRevenue = '₹0',
    this.labTarget = '₹0',
    this.labFootfall = '0',
    this.labFootfallTarget = '0',
    this.labShortfall = 'No target set',
    this.labIsSurplus = false,
    this.clinicPharmRevenue = '₹0',
    this.clinicPharmTarget = '₹0',
    this.clinicPharmFootfall = '0',
    this.clinicPharmFootfallTarget = '0',
    this.clinicPharmShortfall = 'No target set',
    this.clinicPharmIsSurplus = false,
    this.totalPharmRevenue = '₹0',
    this.totalPharmTarget = '₹0',
    this.totalPharmFootfall = '0',
    this.totalPharmFootfallTarget = '0',
    this.totalPharmShortfall = 'No target set',
    this.totalPharmIsSurplus = false,
    this.targetDaysHeader = "Today's Target Progress",
    this.isSurplus = false,
  });

  final String totalRevenue;
  final String revenueTarget;
  final String shortfallText;
  final String footfallTotal;
  final String footfallTarget;
  final String conversionRate;
  final int targetProgressPercent;
  final String shortfallPercent;
  final String cash;
  final String online;
  final String due;
  final String clinicRevenue;
  final String clinicTarget;
  final String clinicFootfall;
  final String clinicFootfallTarget;
  final String clinicShortfall;
  final bool clinicIsSurplus;
  final String labRevenue;
  final String labTarget;
  final String labFootfall;
  final String labFootfallTarget;
  final String labShortfall;
  final bool labIsSurplus;
  final String clinicPharmRevenue;
  final String clinicPharmTarget;
  final String clinicPharmFootfall;
  final String clinicPharmFootfallTarget;
  final String clinicPharmShortfall;
  final bool clinicPharmIsSurplus;
  final String totalPharmRevenue;
  final String totalPharmTarget;
  final String totalPharmFootfall;
  final String totalPharmFootfallTarget;
  final String totalPharmShortfall;
  final bool totalPharmIsSurplus;
  final String targetDaysHeader;
  final bool isSurplus;
}

class OpDepartmentPerformanceItemUi {
  const OpDepartmentPerformanceItemUi({
    required this.name,
    required this.accentColor,
    required this.icon,
    required this.shortfallBadge,
    required this.totalRevenue,
    required this.revenueTarget,
    required this.footfall,
    required this.footfallTarget,
    required this.cash,
    required this.online,
    this.onlineColor,
    required this.due,
    this.dueColor,
    required this.targetText,
    required this.shortfallText,
    this.targetProgress = 0.0,
    this.targetDaysHeader,
    this.isSurplus = false,
    this.isAmountShort = true,
    this.isFootfallShort = true,
  });

  final String name;
  final Color accentColor;
  final IconData icon;
  final String shortfallBadge;
  final String totalRevenue;
  final String revenueTarget;
  final String footfall;
  final String footfallTarget;
  final String cash;
  final String online;
  final Color? onlineColor;
  final String due;
  final Color? dueColor;
  final String targetText;
  final String shortfallText;
  final double targetProgress;
  final String? targetDaysHeader;
  final bool isSurplus;
  final bool isAmountShort;
  final bool isFootfallShort;
}

class OpAuditTableRowUi {
  const OpAuditTableRowUi({
    this.rowKey = '',
    required this.dateLabel,
    // Clinic
    required this.clinicCash,
    required this.clinicOnline,
    required this.clinicDue,
    required this.clinicTotal,
    required this.clinicFootfall,
    // Lab
    required this.labCash,
    required this.labOnline,
    required this.labDue,
    required this.labTotal,
    required this.labFootfall,
    // Clinic Pharmacy
    required this.clinicPharmCash,
    required this.clinicPharmOnline,
    required this.clinicPharmDue,
    required this.clinicPharmTotal,
    required this.clinicPharmFootfall,
    // IV Pharmacy
    required this.ivPharmCash,
    required this.ivPharmOnline,
    required this.ivPharmDue,
    required this.ivPharmTotal,
    required this.ivPharmFootfall,
    // Total Pharmacy
    required this.totalPharmCash,
    required this.totalPharmOnline,
    required this.totalPharmTotal,
    required this.totalPharmFootfall,
    this.rawTotalPharmCash = 0,
    this.rawTotalPharmOnline = 0,
    this.rawTotalPharmFootfall = 0,
    this.isRetailEditable = false,
    this.hasUnsavedRetailChange = false,
    this.isSavingRetail = false,
    // Grand Total
    required this.grandCash,
    required this.grandOnline,
    required this.grandDue,
    required this.grandTotal,
    required this.grandFootfall,
    // Cash Audit
    required this.cashRcvd,
    required this.cashDw,
    required this.cashStatus,
    // Bank Audit
    required this.bankCredit,
    required this.creditedDw,
    required this.bankStatus,
    // Employee Submitted By
    this.employeeSubmittedBy = '—',
    this.reconciledBy = '—',
    this.isSummaryRow = false,
  });

  final String rowKey;
  final String dateLabel;
  final String clinicCash;
  final String clinicOnline;
  final String clinicDue;
  final String clinicTotal;
  final String clinicFootfall;

  final String labCash;
  final String labOnline;
  final String labDue;
  final String labTotal;
  final String labFootfall;

  final String clinicPharmCash;
  final String clinicPharmOnline;
  final String clinicPharmDue;
  final String clinicPharmTotal;
  final String clinicPharmFootfall;

  final String ivPharmCash;
  final String ivPharmOnline;
  final String ivPharmDue;
  final String ivPharmTotal;
  final String ivPharmFootfall;

  final String totalPharmCash;
  final String totalPharmOnline;
  final String totalPharmTotal;
  final String totalPharmFootfall;
  final num rawTotalPharmCash;
  final num rawTotalPharmOnline;
  final num rawTotalPharmFootfall;
  final bool isRetailEditable;
  final bool hasUnsavedRetailChange;
  final bool isSavingRetail;

  final String grandCash;
  final String grandOnline;
  final String grandDue;
  final String grandTotal;
  final String grandFootfall;

  final String cashRcvd;
  final String cashDw;
  final String cashStatus;

  final String bankCredit;
  final String creditedDw;
  final String bankStatus;

  final String employeeSubmittedBy;
  final String reconciledBy;

  final bool isSummaryRow;
}
