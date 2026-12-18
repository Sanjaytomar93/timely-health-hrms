import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/dashboard/data/models/op_dashboard_api_response.dart';
import 'package:timelay_health/features/op/dashboard/presentation/models/op_dashboard_ui.dart';

class OpDashboardMapper {
  const OpDashboardMapper._();

  static const periodFilters = [
    'All',
    'Today',
    'Yesterday',
    'This Week',
    'This Month',
    'Last Month',
    'This Year',
  ];

  static String? timeFilterParam(String period) {
    switch (period) {
      case 'Today':
        return 'today';
      case 'Yesterday':
        return 'yesterday';
      case 'This Week':
        return 'thisWeek';
      case 'This Month':
        return 'thisMonth';
      case 'Last Month':
        return 'lastMonth';
      case 'This Year':
        return 'thisYear';
      case 'All':
      default:
        return null;
    }
  }

  static const quickActions = [
    OpQuickActionUi(
      label: 'Doctors',
      subtitle: 'Quick Action',
      icon: Icons.medical_services_outlined,
      accent: Color(0xFF2563EB),
      tint: Color(0xFFEFF6FF),
      tabIndex: 2,
    ),
    OpQuickActionUi(
      label: 'Slots',
      subtitle: 'Quick Action',
      icon: Icons.calendar_month_outlined,
      accent: Color(0xFF7C3AED),
      tint: Color(0xFFF5F3FF),
    ),
    OpQuickActionUi(
      label: 'OP',
      subtitle: 'Quick Action',
      icon: Icons.person_add_alt_1_rounded,
      accent: Color(0xFF26204A),
      tint: Color(0xFFEEEDF0),
      tabIndex: 1,
    ),
    OpQuickActionUi(
      label: 'Bookings',
      subtitle: 'Quick Action',
      icon: Icons.menu_book_outlined,
      accent: Color(0xFFB45309),
      tint: Color(0xFFFFFBEB),
      tabIndex: 4,
    ),
    OpQuickActionUi(
      label: 'Customer Management',
      subtitle: 'Quick Action',
      icon: Icons.group_add_outlined,
      accent: Color(0xFF0D9488),
      tint: Color(0xFFF0FDFA),
    ),
    OpQuickActionUi(
      label: 'Customer Booking',
      subtitle: 'Quick Action',
      icon: Icons.how_to_reg_outlined,
      accent: Color(0xFFEA580C),
      tint: Color(0xFFFFF7ED),
    ),
    OpQuickActionUi(
      label: 'Revenue Analytics',
      subtitle: 'Quick Action',
      icon: Icons.insights_rounded,
      accent: Color(0xFF059669),
      tint: Color(0xFFECFDF5),
    ),
  ];

  static String formatInr(num value) {
    final n = value.round();
    if (n == 0) return '₹0';
    final neg = n < 0;
    final s = n.abs().toString();
    final len = s.length;
    if (len <= 3) return '${neg ? '-' : ''}₹$s';
    final last3 = s.substring(len - 3);
    var rest = s.substring(0, len - 3);
    final buffer = StringBuffer();
    while (rest.length > 2) {
      buffer.write(',${rest.substring(rest.length - 2)}');
      rest = rest.substring(0, rest.length - 2);
    }
    return '${neg ? '-' : ''}₹$rest$buffer,$last3';
  }

  static int currentTrendYear([DateTime? now]) =>
      (now ?? DateTime.now()).year;

  static String fyLabelForYear(int trendYear) {
    final start = trendYear - 1;
    final endShort = (trendYear % 100).toString().padLeft(2, '0');
    return 'FY $start-$endShort';
  }

  static Color parseColor(String hex, {Color fallback = const Color(0xFF64748B)}) {
    var h = hex.trim();
    if (h.isEmpty) return fallback;
    if (h.startsWith('#')) h = h.substring(1);
    if (h.length == 6) h = 'FF$h';
    final v = int.tryParse(h, radix: 16);
    if (v == null) return fallback;
    return Color(v);
  }

  static String paymentModeLabel(String name) {
    switch (name.toLowerCase()) {
      case 'cash':
        return 'Cash Counter';
      case 'online':
        return 'Online UPI / Netbanking';
      case 'insurance':
        return 'Insurance TPA';
      case 'card':
        return 'Credit / Debit Card';
      default:
        return name;
    }
  }

  static OpDashboardUi fromApi(
    OpDashboardApiResponse api, {
    required String selectedPeriod,
    required int trendYear,
  }) {
    final hour = DateTime.now().hour;
    final greet = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    final s = api.stats;
    final cb = api.categoryBreakdown;
    final clinic = cb.clinic;
    final lab = cb.lab;
    final pharmacy = cb.pharmacy;
    final collected = clinic.total + lab.total + pharmacy.total;
    final fyLabel = api.trend.monthLabel.trim().isNotEmpty
        ? api.trend.monthLabel.trim()
        : fyLabelForYear(trendYear);

    List<OpSliceUi> toSlices(
      List<OpDashboardChartSlice> raw, {
      String Function(String)? labelOf,
      Color Function(String)? fallbackColor,
    }) {
      final total = raw.fold<int>(0, (a, e) => a + e.value);
      return [
        for (final item in raw)
          OpSliceUi(
            label: labelOf?.call(item.name) ?? item.name,
            count: item.value,
            percent: total <= 0 ? 0 : (item.value * 1000 / total).round() / 10,
            color: parseColor(
              item.colorHex,
              fallback: fallbackColor?.call(item.name) ?? const Color(0xFF64748B),
            ),
          ),
      ];
    }

    final trendMonths = [
      for (final d in api.trend.daysData)
        OpMonthRevenueUi(
          label: d.month,
          opd: d.clinicRevenue.toDouble(),
          lab: d.labRevenue.toDouble(),
          pharmacy: d.pharmacyRevenue.toDouble(),
        ),
    ];

    String peakMonth = api.trend.peakDay;
    if (peakMonth.isEmpty || peakMonth == '-') {
      OpDashboardTrendDay? peak;
      for (final d in api.trend.daysData) {
        if (peak == null || d.totalRevenue > peak.totalRevenue) peak = d;
      }
      if (peak != null && peak.totalRevenue > 0) {
        peakMonth = peak.month;
      } else {
        peakMonth = '-';
      }
    }

    final genderSlices = toSlices(
      api.genderData,
      fallbackColor: (n) {
        switch (n.toLowerCase()) {
          case 'male':
            return const Color(0xFF26204A);
          case 'female':
            return const Color(0xFFEC4899);
          default:
            return const Color(0xFFCBD5E1);
        }
      },
    );
    final genderTotal = genderSlices.fold<int>(0, (a, e) => a + e.count);

    return OpDashboardUi(
      greeting: '$greet 👋',
      fyLabel: fyLabel,
      periodFilters: periodFilters,
      selectedPeriod: selectedPeriod,
      quickActions: quickActions,
      collected: OpCollectedUi(
        amount: formatInr(collected),
        breakdown: [
          (
            label: 'Clinic',
            value: formatInr(clinic.total),
            color: const Color(0xFF93C5FD),
          ),
          (
            label: 'Lab',
            value: formatInr(lab.total),
            color: const Color(0xFFC4B5FD),
          ),
          (
            label: 'Pharmacy',
            value: formatInr(pharmacy.total),
            color: const Color(0xFF6EE7B7),
          ),
        ],
      ),
      metrics: [
        OpMetricUi(
          title: 'Customers',
          value: '${s.totalPatients}',
          accent: const Color(0xFF2563EB),
          icon: Icons.groups_rounded,
          tint: const Color(0xFFDBEAFE),
        ),
        OpMetricUi(
          title: 'Paid',
          value: '${s.paid}',
          accent: const Color(0xFF059669),
          icon: Icons.check_circle_rounded,
          tint: const Color(0xFFD1FAE5),
        ),
        OpMetricUi(
          title: 'Partial',
          value: '${s.partial}',
          accent: const Color(0xFFD97706),
          icon: Icons.access_time_filled_rounded,
          tint: const Color(0xFFFEF3C7),
        ),
        OpMetricUi(
          title: 'Pending',
          value: '${s.pending}',
          accent: const Color(0xFF475569),
          icon: Icons.schedule_rounded,
          tint: const Color(0xFFE2E8F0),
        ),
        OpMetricUi(
          title: 'Due',
          value: '${s.due}',
          accent: const Color(0xFFE11D48),
          icon: Icons.error_rounded,
          tint: const Color(0xFFFFE4E6),
        ),
      ],
      dueInvoices: OpDueInvoiceUi(
        count: s.due,
        amount: formatInr(s.totalDue),
      ),
      trend: trendMonths,
      summaryRows: [
        OpSummaryRowUi(
          label: 'Total Patients',
          value: '${s.totalPatients}',
          color: const Color(0xFF26204A),
        ),
        OpSummaryRowUi(
          label: 'Total Collected',
          value: formatInr(collected),
          color: const Color(0xFF059669),
        ),
        OpSummaryRowUi(
          label: 'Total Due',
          value: formatInr(s.totalDue),
          color: const Color(0xFFE11D48),
        ),
        OpSummaryRowUi(
          label: 'Reviews',
          value: '${api.extras.reviewedCount}',
          color: const Color(0xFF7C3AED),
        ),
        OpSummaryRowUi(
          label: 'Offers Applied',
          value: '${api.extras.offersCount}',
          color: const Color(0xFFD97706),
        ),
      ],
      paymentStatus: toSlices(
        api.paymentStatusData,
        fallbackColor: (n) {
          switch (n.toLowerCase()) {
            case 'paid':
              return const Color(0xFF10B981);
            case 'partial':
              return const Color(0xFFF59E0B);
            default:
              return const Color(0xFFF43F5E);
          }
        },
      ),
      paymentModes: toSlices(
        api.paymentMethodData,
        labelOf: paymentModeLabel,
        fallbackColor: (n) {
          switch (n.toLowerCase()) {
            case 'cash':
              return const Color(0xFF10B981);
            case 'online':
              return const Color(0xFF26204A);
            case 'insurance':
              return const Color(0xFF8B5CF6);
            case 'card':
              return const Color(0xFF0EA5E9);
            default:
              return const Color(0xFF64748B);
          }
        },
      ),
      gender: genderSlices,
      genderTotal: genderTotal,
      fyTrend: trendMonths,
      fyFooter: [
        OpSummaryRowUi(
          label: 'Year',
          value: fyLabel,
          color: const Color(0xFF334155),
        ),
        OpSummaryRowUi(
          label: 'Total Revenue',
          value: formatInr(api.trend.totalMonthRevenue > 0
              ? api.trend.totalMonthRevenue
              : collected),
          color: const Color(0xFF2563EB),
        ),
        OpSummaryRowUi(
          label: 'Peak Month',
          value: peakMonth,
          color: const Color(0xFF059669),
        ),
        OpSummaryRowUi(
          label: 'Categories',
          value: 'Clinic · Lab · Pharmacy',
          color: const Color(0xFF7C3AED),
        ),
      ],
      patients: const [],
      bookings: const [],
      revenueChannels: [
        OpRevenueChannelUi(
          title: 'CLINIC REVENUE',
          icon: Icons.favorite_rounded,
          footfall: clinic.footFall,
          amount: formatInr(clinic.total),
          bg: const Color(0xFFEFF6FF),
          accent: const Color(0xFF1D4ED8),
          lines: [
            (
              label: 'Cash',
              value: formatInr(clinic.cash),
              color: const Color(0xFF047857),
            ),
            (
              label: 'Online',
              value: formatInr(clinic.online),
              color: const Color(0xFF4338CA),
            ),
            (
              label: 'Due',
              value: formatInr(clinic.due),
              color: const Color(0xFFE11D48),
            ),
          ],
        ),
        OpRevenueChannelUi(
          title: 'LAB REVENUE',
          icon: Icons.science_outlined,
          footfall: lab.footFall,
          amount: formatInr(lab.total),
          bg: const Color(0xFFF5F3FF),
          accent: const Color(0xFF6D28D9),
          lines: [
            (
              label: 'Cash',
              value: formatInr(lab.cash),
              color: const Color(0xFF047857),
            ),
            (
              label: 'Online',
              value: formatInr(lab.online),
              color: const Color(0xFF4338CA),
            ),
            (
              label: 'Due',
              value: formatInr(lab.due),
              color: const Color(0xFFE11D48),
            ),
          ],
        ),
        OpRevenueChannelUi(
          title: 'PHARMACY REVENUE',
          icon: Icons.local_pharmacy_outlined,
          footfall: pharmacy.footFall,
          amount: formatInr(pharmacy.total),
          bg: const Color(0xFFECFDF5),
          accent: const Color(0xFF047857),
          lines: [
            (
              label: 'Cash',
              value: formatInr(pharmacy.cash),
              color: const Color(0xFF047857),
            ),
            (
              label: 'Online',
              value: formatInr(pharmacy.online),
              color: const Color(0xFF4338CA),
            ),
            (
              label: 'Due',
              value: formatInr(pharmacy.due),
              color: clinic.due > 0 || lab.due > 0 || pharmacy.due > 0
                  ? const Color(0xFFE11D48)
                  : const Color(0xFF64748B),
            ),
          ],
        ),
        OpRevenueChannelUi(
          title: 'TOTAL COLLECTED',
          icon: Icons.currency_rupee_rounded,
          footfall: clinic.footFall + lab.footFall + pharmacy.footFall,
          amount: formatInr(collected),
          bg: const Color(0xFFF8FAFC),
          accent: const Color(0xFF1E293B),
          isTotal: true,
          lines: [
            (
              label: 'Clinic',
              value: formatInr(clinic.total),
              color: const Color(0xFF1D4ED8),
            ),
            (
              label: 'Lab',
              value: formatInr(lab.total),
              color: const Color(0xFF6D28D9),
            ),
            (
              label: 'Pharmacy',
              value: formatInr(pharmacy.total),
              color: const Color(0xFF047857),
            ),
          ],
        ),
      ],
    );
  }
}
