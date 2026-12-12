import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/auth/data/auth_session.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_invoice_sheet.dart';
import 'package:timelay_health/core/widgets/portal_safe_area.dart';
import 'package:timelay_health/features/op/walkin/presentation/screens/op_register_screen.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_patient_view_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_prescription_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_prescription_upload_sheet.dart';
import 'package:timelay_health/features/op/walkin/presentation/widgets/op_vitals_sheet.dart';

const _rxTeal = Color(0xFF0F766E);

Future<OpWalkinPatientUi?> showOpPatientActionsSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => OpPatientActionsSheet(patient: patient),
  );
}

class OpPatientActionsSheet extends StatefulWidget {
  const OpPatientActionsSheet({super.key, required this.patient});

  final OpWalkinPatientUi patient;

  @override
  State<OpPatientActionsSheet> createState() => _OpPatientActionsSheetState();
}

class _OpPatientActionsSheetState extends State<OpPatientActionsSheet> {
  late OpWalkinPatientUi _patient;
  bool _toggling = false;
  final _dataSource = OpWalkinRemoteDataSource();

  bool get _isAdmin => AuthSession.currentEmployee?.isAdmin ?? false;

  bool get _isDoctorUser {
    final e = AuthSession.currentEmployee;
    if (e == null || e.isAdmin) return false;
    return e.role.toLowerCase().contains('doctor');
  }

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;
  }

  Future<void> _openView() async {
    await showOpPatientViewSheet(context: context, patient: _patient);
  }

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<OpWalkinPatientUi>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: const Color(0xFFF6F8FC),
          body: PortalSafeArea(
            bottom: false,
            statusBarColor: Colors.white,
            child: OpRegisterScreen(
              editPatient: _patient,
              onMenuTap: () => Navigator.of(ctx).pop(),
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (updated != null) Navigator.pop(context, updated);
  }

  Future<void> _generateBill() async {
    final updated = await showOpInvoiceSheet(
      context: context,
      patient: _patient,
    );
    if (!mounted) return;
    Navigator.pop(context, updated);
  }

  Future<void> _openPrescription() async {
    await showOpPrescriptionSheet(context: context, patient: _patient);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _uploadPrescription() async {
    final updated = await showOpPrescriptionUploadSheet(
      context: context,
      patient: _patient,
      dataSource: _dataSource,
    );
    if (!mounted) return;
    Navigator.pop(context, updated);
  }

  Future<void> _openVitals() async {
    final updated = await showOpVitalsSheet(
      context: context,
      patient: _patient,
      dataSource: _dataSource,
    );
    if (!mounted) return;
    Navigator.pop(context, updated);
  }

  Future<void> _markInactive() async {
    final bookingId = _patient.bookingId.trim();
    if (bookingId.isEmpty) {
      _toast('Booking id missing');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Mark Inactive',
          style: portalText(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: OpColors.heading,
          ),
        ),
        content: Text(
          'Hide ${_patient.name} from the active walk-in list?',
          style: portalText(fontSize: 13, color: OpColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: OpColors.muted,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: OpColors.green,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Confirm',
              style: portalText(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _toggling = true);
    try {
      await _dataSource.toggleActive(bookingId: bookingId, isActive: false);
      if (!mounted) return;
      final data = Map<String, dynamic>.from(_patient.bookingData)
        ..['isActive'] = false;
      final updated = _patient.copyWithBooking(bookingData: data);
      Navigator.pop(context, updated);
      _toast('Patient marked as Inactive');
    } catch (e) {
      if (!mounted) return;
      setState(() => _toggling = false);
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: portalText(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _patient;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: OpColors.primary.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0DEE8),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 0),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: OpColors.heroGradient,
                      ),
                    ),
                    child: Text(
                      p.initial,
                      style: portalText(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: OpColors.heading,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${p.age} yrs · ${p.gender}  ·  ${p.phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: portalText(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: OpColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: OpColors.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.visibility_rounded,
                      label: 'View',
                      color: OpColors.purple,
                      onTap: _openView,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.edit_rounded,
                      label: 'Edit',
                      color: OpColors.blue,
                      onTap: _openEdit,
                    ),
                  ),
                  if (!_patient.isLabBilling) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _RxQuickTile(onTap: _openPrescription),
                    ),
                  ],
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickTile(
                      icon: Icons.monitor_heart_rounded,
                      label: 'Vitals',
                      color: OpColors.pink,
                      onTap: _openVitals,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  if (!_isDoctorUser) ...[
                    _ActionRow(
                      icon: Icons.receipt_long_rounded,
                      label: _patient.hasInvoice
                          ? 'View Invoice'
                          : 'Generate Bill',
                      subtitle: _patient.hasInvoice
                          ? 'Open saved invoice PDF'
                          : 'Print or share invoice',
                      color: OpColors.green,
                      onTap: _generateBill,
                    ),
                    if (!_patient.isLabBilling) const SizedBox(height: 8),
                  ],
                  if (!_patient.isLabBilling)
                    _ActionRow(
                      icon: _patient.hasPrescription
                          ? Icons.check_circle_rounded
                          : Icons.upload_file_rounded,
                      label: _patient.hasPrescription
                          ? 'View Prescription'
                          : 'Upload Prescription',
                      subtitle: _patient.hasPrescription
                          ? 'Open or replace uploaded Rx'
                          : 'Camera or gallery upload',
                      color: _patient.hasPrescription
                          ? OpColors.green
                          : const Color(0xFFE11D48),
                      onTap: _uploadPrescription,
                    ),
                ],
              ),
            ),
            if (_isAdmin) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Material(
                  color: OpColors.greenTint,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: _toggling ? null : _markInactive,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: _toggling
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: OpColors.green,
                                    ),
                                  )
                                : const Icon(
                                    Icons.toggle_on_rounded,
                                    color: OpColors.green,
                                    size: 26,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mark Inactive',
                                  style: portalText(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: OpColors.green,
                                  ),
                                ),
                                Text(
                                  'Hide this patient from active list',
                                  style: portalText(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color:
                                        OpColors.green.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: OpColors.green.withValues(alpha: 0.7),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _RxQuickTile extends StatelessWidget {
  const _RxQuickTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _rxTeal.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF99F6E4)),
                  boxShadow: [
                    BoxShadow(
                      color: _rxTeal.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  'Rx',
                  style: portalText(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _rxTeal,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Rx',
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _rxTeal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: portalText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F6FC),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: OpColors.heading,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: portalText(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: OpColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: OpColors.muted.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
