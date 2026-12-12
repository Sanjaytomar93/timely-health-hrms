import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

Future<void> showOpPatientViewSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  OpWalkinRemoteDataSource? dataSource,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OpPatientViewSheet(
      patient: patient,
      dataSource: dataSource ?? OpWalkinRemoteDataSource(),
    ),
  );
}

class _OpPatientViewSheet extends StatefulWidget {
  const _OpPatientViewSheet({
    required this.patient,
    required this.dataSource,
  });

  final OpWalkinPatientUi patient;
  final OpWalkinRemoteDataSource dataSource;

  @override
  State<_OpPatientViewSheet> createState() => _OpPatientViewSheetState();
}

class _OpPatientViewSheetState extends State<_OpPatientViewSheet> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _bookings = const [];

  Map<String, dynamic> get _b => widget.patient.bookingData;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final phone = widget.patient.phone.trim();
    final current = Map<String, dynamic>.from(_b);
    try {
      final list = <Map<String, dynamic>>[];
      final seen = <String>{};
      if (current.isNotEmpty) {
        final id = (current['_id'] ?? current['id'] ?? widget.patient.bookingId)
            .toString();
        if (id.isNotEmpty) seen.add(id);
        list.add(current);
      }
      if (phone.isNotEmpty) {
        final remote = await widget.dataSource.getBookingsByPhone(phone);
        for (final b in remote) {
          final id = (b['_id'] ?? b['id'] ?? '').toString();
          if (id.isEmpty || seen.contains(id)) continue;
          seen.add(id);
          list.add(b);
        }
      }
      list.sort((a, b) {
        final da = _parseDate(
              a['createdAt'] ?? a['appointmentDate'] ?? a['date'],
            ) ??
            DateTime(1970);
        final db = _parseDate(
              b['createdAt'] ?? b['appointmentDate'] ?? b['date'],
            ) ??
            DateTime(1970);
        return db.compareTo(da);
      });
      if (!mounted) return;
      setState(() {
        _bookings = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
        if (current.isNotEmpty) _bookings = [current];
      });
    }
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  String _fmtDate(dynamic raw) {
    final d = _parseDate(raw);
    if (d == null) {
      final s = (raw ?? '').toString().trim();
      return s.isEmpty ? 'N/A' : s;
    }
    final local = d.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  String _field(String key, [String fallback = 'N/A']) {
    final v = (_b[key] ?? '').toString().trim();
    return v.isEmpty ? fallback : v;
  }

  String _bookingField(Map<String, dynamic> b, String key,
      [String fallback = 'N/A']) {
    final v = (b[key] ?? '').toString().trim();
    return v.isEmpty ? fallback : v;
  }

  String _doctor(Map<String, dynamic> b) {
    final direct = _bookingField(b, 'doctorName', '');
    if (direct.isNotEmpty && direct != 'N/A') return direct;
    final slot = b['slotDetails'];
    if (slot is Map) {
      final n = (slot['doctorName'] ?? '').toString().trim();
      if (n.isNotEmpty) return n;
    }
    return 'N/A';
  }

  String _money(dynamic v) {
    final n = double.tryParse('$v') ?? 0;
    return '₹${n.round()}';
  }

  (Color, Color, Color) _statusColors(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return (OpColors.greenTint, OpColors.green, const Color(0xFFBBF7D0));
      case 'completed':
        return (OpColors.blueTint, OpColors.blue, const Color(0xFFBFDBFE));
      case 'cancelled':
        return (OpColors.redTint, OpColors.red, const Color(0xFFFECACA));
      case 'pending':
        return (OpColors.orangeTint, OpColors.orange, const Color(0xFFFED7AA));
      default:
        return (
          OpColors.primaryTint,
          OpColors.primary,
          const Color(0xFFE8E5F5),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final title = _field('patientTitle', '');
    final displayName = [
      title,
      _field('patientName', p.name),
    ].where((e) => e.isNotEmpty).join(' ');
    final h = MediaQuery.sizeOf(context).height * 0.9;

    return Container(
      height: h,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: OpColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Patient Profile & Appointments',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: OpColors.heading,
                        ),
                      ),
                      Text(
                        '$displayName • ${p.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 12,
                          color: OpColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const OpDetailSheetShimmer()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    children: [
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: portalText(
                            fontSize: 12,
                            color: OpColors.orange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: OpColors.primaryTint,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: OpColors.primary.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    gradient: const LinearGradient(
                                      colors: OpColors.heroGradient,
                                    ),
                                  ),
                                  child: Text(
                                    p.initial,
                                    style: portalText(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayName,
                                        style: portalText(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: OpColors.heading,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.phone_rounded,
                                            size: 12,
                                            color: OpColors.muted,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            p.phone.isEmpty ? 'N/A' : p.phone,
                                            style: portalText(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: OpColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(height: 1),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: _meta(
                                    'Age',
                                    '${p.age > 0 ? p.age : _field('patientAge')} Yrs',
                                  ),
                                ),
                                Expanded(
                                  child: _meta('Gender', p.gender),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _meta(
                                    'City',
                                    _field('patientCity'),
                                  ),
                                ),
                                Expanded(
                                  child: _meta(
                                    'Pincode',
                                    _field('patientPincode'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _meta(
                              'Address',
                              _field('patientAddress'),
                              full: true,
                            ),
                            const SizedBox(height: 12),
                            _meta(
                              'Landmark',
                              _field('patientLandmark'),
                              full: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: OpColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Appointment Records (${_bookings.length})',
                            style: portalText(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: OpColors.heading,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_bookings.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: OpColors.border),
                          ),
                          child: Text(
                            'No appointments booked yet.',
                            style: portalText(
                              fontSize: 12,
                              color: OpColors.muted,
                            ),
                          ),
                        )
                      else
                        ...List.generate(_bookings.length, (i) {
                          final row = _bookings[i];
                          final status =
                              _bookingField(row, 'status').toUpperCase();
                          final colors = _statusColors(status);
                          final total = row['finalPayable'] ??
                              row['totalAmount'] ??
                              row['totalFee'] ??
                              0;
                          final paid = row['amountPaid'] ?? 0;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.$3),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.$1,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(13),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        '#${i + 1}',
                                        style: portalText(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: OpColors.muted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(color: colors.$3),
                                        ),
                                        child: Text(
                                          status,
                                          style: portalText(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: colors.$2,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        _fmtDate(
                                          row['appointmentDate'] ?? row['date'],
                                        ),
                                        style: portalText(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: OpColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _meta(
                                              'Doctor',
                                              _doctor(row),
                                            ),
                                          ),
                                          Expanded(
                                            child: _meta(
                                              'Purpose',
                                              _bookingField(row, 'purpose'),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _meta(
                                              'Total Fee',
                                              _money(total),
                                            ),
                                          ),
                                          Expanded(
                                            child: _meta(
                                              'Paid',
                                              _money(paid),
                                              valueColor: OpColors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Close',
                  style: portalText(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: OpColors.heading,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(
    String label,
    String value, {
    bool full = false,
    Color? valueColor,
  }) {
    return SizedBox(
      width: full ? double.infinity : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: portalText(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: OpColors.muted,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: portalText(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? OpColors.heading,
            ),
          ),
        ],
      ),
    );
  }
}
