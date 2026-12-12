import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/camp/dashboard/presentation/utils/camp_pdf_delivery.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
import 'package:timelay_health/features/op/walkin/presentation/utils/op_prescription_pdf.dart';
import 'package:timelay_health/features/op/shared/widgets/op_shimmer.dart';

const _rxTeal = Color(0xFF0F766E);

Future<void> showOpPrescriptionSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OpPrescriptionSheet(patient: patient),
  );
}

class _OpPrescriptionSheet extends StatefulWidget {
  const _OpPrescriptionSheet({required this.patient});

  final OpWalkinPatientUi patient;

  @override
  State<_OpPrescriptionSheet> createState() => _OpPrescriptionSheetState();
}

class _OpPrescriptionSheetState extends State<_OpPrescriptionSheet> {
  Uint8List? _pdfBytes;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    final booking = Map<String, dynamic>.from(widget.patient.bookingData);
    if (booking.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Booking data missing. Refresh and try again.';
      });
      return;
    }
    try {
      final bytes = await OpPrescriptionPdf.build(booking);
      if (!mounted) return;
      setState(() {
        _pdfBytes = bytes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to build prescription: $e';
      });
    }
  }

  Future<void> _export(CampPdfAction action) async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      final name = widget.patient.name.replaceAll(RegExp(r'[^\w\-]+'), '_');
      await CampPdfDelivery.deliver(
        bytes: bytes,
        fileName: 'Prescription_$name.pdf',
        action: action,
        subject: 'Prescription - ${widget.patient.name}',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    final bytes = _pdfBytes;
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      await Printing.layoutPdf(
        name: 'Prescription_${widget.patient.name}',
        onLayout: (_) async => bytes,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height * 0.88;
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
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _rxTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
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
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Prescription',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: OpColors.heading,
                        ),
                      ),
                      Text(
                        '${widget.patient.name} • ${widget.patient.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: portalText(
                          fontSize: 11,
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
          Expanded(child: _body()),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (_loading || _pdfBytes == null || _busy)
                        ? null
                        : () => _export(CampPdfAction.download),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: Text(
                      'Download',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (_loading || _pdfBytes == null || _busy)
                        ? null
                        : () => _export(CampPdfAction.share),
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: Text(
                      'Share',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_loading || _pdfBytes == null || _busy)
                        ? null
                        : _print,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _rxTeal,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.print_rounded, size: 16),
                    label: Text(
                      'Print',
                      style: portalText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
    );
  }

  Widget _body() {
    if (_loading) {
      return const OpDetailSheetShimmer();
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: portalText(
              fontSize: 13,
              color: OpColors.red,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    final bytes = _pdfBytes;
    if (bytes == null) return const SizedBox.shrink();
    return PdfViewer.data(
      bytes,
      sourceName: 'prescription_${widget.patient.bookingId}',
    );
  }
}
