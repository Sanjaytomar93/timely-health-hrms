import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';

Future<void> showOpBookingSuccessDialog({
  required BuildContext context,
  required String patientName,
  String title = 'Appointment Booked!',
  String subtitle = 'Booking confirmed successfully',
  String? doctorName,
  String? slotLabel,
  String? appointmentDate,
  String? amountLabel,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Booking Success',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, _, _) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
      );
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
          child: _OpBookingSuccessDialog(
            patientName: patientName,
            title: title,
            subtitle: subtitle,
            doctorName: doctorName,
            slotLabel: slotLabel,
            appointmentDate: appointmentDate,
            amountLabel: amountLabel,
          ),
        ),
      );
    },
  );
}

class _OpBookingSuccessDialog extends StatefulWidget {
  const _OpBookingSuccessDialog({
    required this.patientName,
    required this.title,
    required this.subtitle,
    this.doctorName,
    this.slotLabel,
    this.appointmentDate,
    this.amountLabel,
  });

  final String patientName;
  final String title;
  final String subtitle;
  final String? doctorName;
  final String? slotLabel;
  final String? appointmentDate;
  final String? amountLabel;

  @override
  State<_OpBookingSuccessDialog> createState() =>
      _OpBookingSuccessDialogState();
}

class _OpBookingSuccessDialogState extends State<_OpBookingSuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doctor = (widget.doctorName ?? '').trim();
    final slot = (widget.slotLabel ?? '').trim();
    final date = (widget.appointmentDate ?? '').trim();
    final amount = (widget.amountLabel ?? '').trim();

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.sizeOf(context).width * 0.86,
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: OpColors.primary.withValues(alpha: 0.22),
                blurRadius: 32,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: OpColors.heroGradient,
                  ),
                ),
                child: Column(
                  children: [
                    ScaleTransition(
                      scale: CurvedAnimation(
                        parent: _pulse,
                        curve: Curves.elasticOut,
                      ),
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 42,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: portalText(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F8FC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE7EAF2)),
                      ),
                      child: Column(
                        children: [
                          _row(
                            Icons.person_rounded,
                            'Patient',
                            widget.patientName.isEmpty
                                ? 'Patient'
                                : widget.patientName,
                          ),
                          if (date.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _row(Icons.event_rounded, 'Date', date),
                          ],
                          if (doctor.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _row(
                              Icons.medical_services_rounded,
                              'Doctor',
                              doctor,
                            ),
                          ],
                          if (slot.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _row(Icons.schedule_rounded, 'Slot', slot),
                          ],
                          if (amount.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _row(
                              Icons.currency_rupee_rounded,
                              'Amount',
                              amount,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: OpColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Done',
                          style: portalText(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: OpColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 15, color: OpColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: portalText(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: OpColors.muted,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: portalText(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: OpColors.heading,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
