import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdfrx/pdfrx.dart';
import 'package:printing/printing.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/camp/dashboard/presentation/utils/camp_pdf_delivery.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';
import 'package:timelay_health/features/op/walkin/presentation/utils/op_invoice_html.dart';

/// React-style Generate Bill / View Invoice flow for Walk-in.
Future<OpWalkinPatientUi?> showOpInvoiceSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  OpWalkinRemoteDataSource? dataSource,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OpInvoiceSheet(
      patient: patient,
      dataSource: dataSource ?? OpWalkinRemoteDataSource(),
    ),
  );
}

class _OpInvoiceSheet extends StatefulWidget {
  const _OpInvoiceSheet({
    required this.patient,
    required this.dataSource,
  });

  final OpWalkinPatientUi patient;
  final OpWalkinRemoteDataSource dataSource;

  @override
  State<_OpInvoiceSheet> createState() => _OpInvoiceSheetState();
}

class _OpInvoiceSheetState extends State<_OpInvoiceSheet> {
  late OpWalkinPatientUi _patient;
  String? _invoiceUrl;
  bool _loading = true;
  bool _sending = false;
  bool _downloading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final existing = OpWalkinEndpoints.resolveInvoiceUrl(_patient.invoiceUrl);
    if (existing.isNotEmpty) {
      setState(() {
        _invoiceUrl = existing;
        _loading = false;
      });
      return;
    }
    await _generate();
  }

  Future<void> _generate() async {
    final bookingId = _patient.bookingId.trim();
    if (bookingId.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Booking id missing. Cannot generate invoice.';
      });
      return;
    }
    final booking = Map<String, dynamic>.from(_patient.bookingData);
    if (booking.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Booking data missing. Refresh and try again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final html = await OpInvoiceHtml.build(booking);
      final url = await widget.dataSource.saveInvoice(
        bookingId: bookingId,
        html: html,
      );
      if (!mounted) return;
      setState(() {
        _invoiceUrl = url;
        _patient = _patient.copyWith(invoiceUrl: url);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _sendWhatsApp() async {
    final bookingId = _patient.bookingId.trim();
    final url = _invoiceUrl;
    if (bookingId.isEmpty || url == null || url.isEmpty) {
      _toast('Invoice not generated yet. Please generate invoice first.');
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.dataSource.sendInvoice(bookingId: bookingId);
      if (!mounted) return;
      _toast('Invoice sent to ${_patient.name} on WhatsApp!');
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _download() async {
    final url = _invoiceUrl;
    if (url == null || url.isEmpty) return;
    final action = await showCampPdfActionSheet(context);
    if (action == null || !mounted) return;

    setState(() => _downloading = true);
    try {
      final bytes = await _fetchInvoiceBytes(url);
      final safeName = _patient.name.replaceAll(RegExp(r'\s+'), '_');
      final fileName =
          'Invoice_${safeName}_${_patient.pid.isNotEmpty ? _patient.pid : _patient.bookingId}.pdf';
      final saved = await CampPdfDelivery.deliver(
        bytes: bytes,
        fileName: fileName,
        action: action,
        subject: 'Invoice ${_patient.name}',
      );
      if (!mounted) return;
      if (action == CampPdfAction.download) {
        _toast(
          saved == null
              ? 'Could not save the invoice.'
              : 'Downloaded: ${saved.split('/').last}',
        );
      }
    } catch (_) {
      if (!mounted) return;
      _toast('Could not download invoice. Try again.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _print() async {
    final url = _invoiceUrl;
    if (url == null || url.isEmpty) return;
    setState(() => _downloading = true);
    try {
      final bytes = await _fetchInvoiceBytes(url);
      await Printing.layoutPdf(
        name: 'Invoice_${_patient.name}',
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      if (!mounted) return;
      _toast('Could not print invoice. Try again.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<Uint8List> _fetchInvoiceBytes(String url) async {
    final response =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        response.bodyBytes.isEmpty) {
      throw Exception('Could not download invoice');
    }
    return response.bodyBytes;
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
    final h = MediaQuery.sizeOf(context).height * 0.92;
    return Container(
      height: h,
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
                  decoration: BoxDecoration(
                    color: OpColors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: OpColors.green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _patient.hasInvoice || (_invoiceUrl?.isNotEmpty ?? false)
                            ? 'Invoice Preview'
                            : 'Generate Bill',
                        style: portalText(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: OpColors.heading,
                        ),
                      ),
                      Text(
                        '${_patient.name} • ${_patient.phone}',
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
                  onPressed: () => Navigator.pop(context, _patient),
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
                    onPressed: (_loading || _invoiceUrl == null || _downloading)
                        ? null
                        : _download,
                    icon: _downloading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded, size: 16),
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
                    onPressed: (_loading ||
                            _invoiceUrl == null ||
                            _downloading ||
                            _sending)
                        ? null
                        : _print,
                    icon: const Icon(Icons.print_rounded, size: 16),
                    label: Text(
                      'Print',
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
                    onPressed: (_loading || _invoiceUrl == null || _sending)
                        ? null
                        : _sendWhatsApp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                    ),
                    icon: _sending
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.chat_rounded, size: 16),
                    label: Text(
                      _sending ? 'Sending...' : 'Send',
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
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: OpColors.green),
            SizedBox(height: 12),
            Text('Generating invoice...'),
          ],
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: portalText(
                  fontSize: 13,
                  color: OpColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _generate,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    final url = _invoiceUrl;
    if (url == null || url.isEmpty) {
      return Center(
        child: Text(
          'Invoice URL missing',
          style: portalText(fontSize: 13, color: OpColors.muted),
        ),
      );
    }
    return PdfViewer.uri(
      Uri.parse(url),
      params: PdfViewerParams(
        backgroundColor: const Color(0xFFF8FAFC),
        loadingBannerBuilder: (context, downloaded, total) => Center(
          child: CircularProgressIndicator(
            color: OpColors.green,
            value: total == null || total == 0 ? null : downloaded / total,
          ),
        ),
        errorBannerBuilder: (context, error, stackTrace, ref) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not open invoice PDF.',
                  textAlign: TextAlign.center,
                  style: portalText(fontSize: 12, color: OpColors.muted),
                ),
                const SizedBox(height: 8),
                TextButton(onPressed: _download, child: const Text('Download instead')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
