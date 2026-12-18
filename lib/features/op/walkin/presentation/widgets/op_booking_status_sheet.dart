import 'package:flutter/material.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';

typedef BookingStatusUpdater =
    Future<void> Function({required String bookingId, required String status});

Future<OpWalkinPatientUi?> showOpBookingStatusSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  OpWalkinRemoteDataSource? dataSource,
  bool useOnlineBookingStatuses = false,
  BookingStatusUpdater? statusUpdater,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => _OpBookingStatusSheet(
      patient: patient,
      dataSource: dataSource ?? OpWalkinRemoteDataSource(),
      useOnlineBookingStatuses: useOnlineBookingStatuses,
      statusUpdater: statusUpdater,
    ),
  );
}

class _BookingStatusOption {
  const _BookingStatusOption({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;
}

class _OpBookingStatusSheet extends StatefulWidget {
  const _OpBookingStatusSheet({
    required this.patient,
    required this.dataSource,
    required this.useOnlineBookingStatuses,
    this.statusUpdater,
  });

  final OpWalkinPatientUi patient;
  final OpWalkinRemoteDataSource dataSource;
  final bool useOnlineBookingStatuses;
  final BookingStatusUpdater? statusUpdater;

  @override
  State<_OpBookingStatusSheet> createState() => _OpBookingStatusSheetState();
}

class _OpBookingStatusSheetState extends State<_OpBookingStatusSheet> {
  static const List<_BookingStatusOption> _walkinOptions = [
    _BookingStatusOption(
      value: 'pending',
      label: 'Pending',
      color: Color(0xFFD97706),
    ),
    _BookingStatusOption(
      value: 'confirmed',
      label: 'Confirmed',
      color: Color(0xFF2563EB),
    ),
    _BookingStatusOption(
      value: 'consulting',
      label: 'Consulting',
      color: Color(0xFF7C3AED),
    ),
    _BookingStatusOption(
      value: 'completed',
      label: 'Completed',
      color: Color(0xFF059669),
    ),
    _BookingStatusOption(
      value: 'cancelled',
      label: 'Cancelled',
      color: Color(0xFFDC2626),
    ),
  ];

  static const List<_BookingStatusOption> _onlineBookingOptions = [
    _BookingStatusOption(
      value: 'walkin',
      label: 'Walkin',
      color: Color(0xFFD97706),
    ),
    _BookingStatusOption(
      value: 'waiting',
      label: 'Waiting',
      color: Color(0xFFEAB308),
    ),
    _BookingStatusOption(
      value: 'show',
      label: 'Show',
      color: Color(0xFF10B981),
    ),
    _BookingStatusOption(
      value: 'no show',
      label: 'No Show',
      color: Color(0xFFEF4444),
    ),
    _BookingStatusOption(
      value: 'postpone',
      label: 'Postpone',
      color: Color(0xFFF59E0B),
    ),
    _BookingStatusOption(
      value: 'reschedule',
      label: 'Reschedule',
      color: Color(0xFF2563EB),
    ),
    _BookingStatusOption(
      value: 'cancelled',
      label: 'Cancelled',
      color: Color(0xFFDC2626),
    ),
  ];

  String? _savingValue;

  List<_BookingStatusOption> get _options =>
      widget.useOnlineBookingStatuses ? _onlineBookingOptions : _walkinOptions;

  String get _currentLower => widget.patient.status.trim().toLowerCase();

  Future<void> _select(_BookingStatusOption option) async {
    if (_savingValue != null) return;
    if (option.value == _currentLower) {
      Navigator.pop(context);
      return;
    }

    final p = widget.patient;
    final bookingId = p.bookingId.trim();
    if (bookingId.isEmpty) {
      final data = Map<String, dynamic>.from(p.bookingData)
        ..['status'] = option.value;
      Navigator.pop(
        context,
        p.copyWithBooking(
          bookingData: data,
          status: option.value.toUpperCase(),
        ),
      );
      return;
    }

    setState(() => _savingValue = option.value);
    try {
      final updateStatus =
          widget.statusUpdater ?? widget.dataSource.updateBookingStatus;
      await updateStatus(bookingId: bookingId, status: option.value);
      if (!mounted) return;

      final updatedBooking = Map<String, dynamic>.from(p.bookingData)
        ..['status'] = option.value;
      final updatedPatient = p.copyWithBooking(
        bookingData: updatedBooking,
        status: option.value.toUpperCase(),
      );
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, updatedPatient);
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.primary,
          content: Text(
            'Status updated to ${option.label}',
            style: portalText(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingValue = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: OpColors.red,
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: portalText(
              fontSize: 13,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 16),
            decoration: const BoxDecoration(
              color: Color(0xFFF3F6FF),
              border: Border(bottom: BorderSide(color: Color(0xFFE5ECF9))),
            ),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DCE8),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 21,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update Booking Status',
                            style: portalText(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: OpColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.patient.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: portalText(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _savingValue != null
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 14 + bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SELECT NEW STATUS',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _options.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  _StatusOptionTile(
                    option: _options[i],
                    isSelected: _options[i].value == _currentLower,
                    isSaving: _savingValue == _options[i].value,
                    disabled: _savingValue != null,
                    onTap: () => _select(_options[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusOptionTile extends StatelessWidget {
  const _StatusOptionTile({
    required this.option,
    required this.isSelected,
    required this.isSaving,
    required this.disabled,
    required this.onTap,
  });

  final _BookingStatusOption option;
  final bool isSelected;
  final bool isSaving;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected || isSaving
        ? option.color.withValues(alpha: 0.45)
        : const Color(0xFFE2E8F0);
    final bgColor = isSelected || isSaving
        ? option.color.withValues(alpha: 0.06)
        : Colors.white;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isSelected || isSaving ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: option.color.withValues(
                    alpha: isSelected ? 0.22 : 0.12,
                  ),
                  border: Border.all(
                    color: option.color.withValues(
                      alpha: isSelected ? 0.85 : 0.35,
                    ),
                    width: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.label,
                  style: portalText(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? option.color : const Color(0xFF334155),
                  ),
                ),
              ),
              if (isSaving)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: option.color,
                  ),
                )
              else if (isSelected)
                const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: Color(0xFF10B981),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
