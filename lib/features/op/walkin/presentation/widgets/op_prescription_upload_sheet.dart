import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/walkin/data/datasources/op_walkin_remote_datasource.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';
import 'package:timelay_health/features/op/walkin/presentation/models/op_walkin_ui.dart';

Future<OpWalkinPatientUi?> showOpPrescriptionUploadSheet({
  required BuildContext context,
  required OpWalkinPatientUi patient,
  OpWalkinRemoteDataSource? dataSource,
}) {
  return showModalBottomSheet<OpWalkinPatientUi>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OpPrescriptionUploadSheet(
      patient: patient,
      dataSource: dataSource ?? OpWalkinRemoteDataSource(),
    ),
  );
}

class _OpPrescriptionUploadSheet extends StatefulWidget {
  const _OpPrescriptionUploadSheet({
    required this.patient,
    required this.dataSource,
  });

  final OpWalkinPatientUi patient;
  final OpWalkinRemoteDataSource dataSource;

  @override
  State<_OpPrescriptionUploadSheet> createState() =>
      _OpPrescriptionUploadSheetState();
}

class _OpPrescriptionUploadSheetState
    extends State<_OpPrescriptionUploadSheet> {
  late OpWalkinPatientUi _patient;
  late String _previewUrl;
  late bool _viewMode;
  final _remarks = TextEditingController();
  Uint8List? _pickedBytes;
  String? _pickedName;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;
    _previewUrl = _patient.prescriptionUrl;
    _viewMode = _previewUrl.isNotEmpty;
    _remarks.text = (_patient.bookingData['prescriptionRemarks']?.toString() ??
            '')
        .trim();
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      setState(() => _error = 'File must be under 10MB');
      return;
    }
    setState(() {
      _pickedBytes = bytes;
      _pickedName = file.name;
      _error = null;
      _viewMode = false;
    });
  }

  Future<void> _upload() async {
    final bookingId = _patient.bookingId.trim();
    final bytes = _pickedBytes;
    if (bookingId.isEmpty) {
      setState(() => _error = 'Booking id missing');
      return;
    }
    if (bytes == null) {
      setState(() => _error = 'Please select a prescription image');
      return;
    }

    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final result = await widget.dataSource.uploadPrescription(
        bookingId: bookingId,
        fileBytes: bytes,
        filename: _pickedName ?? 'prescription_$bookingId.jpg',
        remarks: _remarks.text.trim(),
      );
      if (!mounted) return;
      final updatedData = Map<String, dynamic>.from(_patient.bookingData)
        ..['prescriptionUrl'] = result.url
        ..['prescriptionUploadedAt'] = result.uploadedAt
        ..['prescriptionRemarks'] = _remarks.text.trim();
      final updated = _patient.copyWithBooking(
        bookingData: updatedData,
        prescriptionUrl: result.url,
      );
      setState(() {
        _patient = updated;
        _previewUrl = result.url;
        _viewMode = true;
        _pickedBytes = null;
        _pickedName = null;
        _uploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openPreview() async {
    final url = OpWalkinEndpoints.resolveFileUrl(_previewUrl);
    if (url.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(text: url, subject: 'Prescription - ${_patient.name}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: OpColors.purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: OpColors.purple,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _viewMode
                                ? 'Prescription'
                                : 'Upload Prescription',
                            style: portalText(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: OpColors.heading,
                            ),
                          ),
                          Text(
                            '${_patient.name} • PID: ${_patient.pid}',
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
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_viewMode && _previewUrl.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: OpColors.greenTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: OpColors.green.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: OpColors.green,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Prescription already uploaded',
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: OpColors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _openPreview,
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(
                            'Open prescription',
                            style: portalText(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () => setState(() {
                            _viewMode = false;
                            _pickedBytes = null;
                          }),
                          child: Text(
                            'Replace prescription',
                            style: portalText(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: OpColors.purple,
                            ),
                          ),
                        ),
                      ] else ...[
                        if (_pickedBytes != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              _pickedBytes!,
                              height: 220,
                              fit: BoxFit.contain,
                            ),
                          )
                        else
                          Container(
                            height: 140,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F6FC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: OpColors.purple.withValues(alpha: 0.3),
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Text(
                              'Select an image to upload',
                              style: portalText(
                                fontSize: 12,
                                color: OpColors.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _uploading
                                    ? null
                                    : () => _pick(ImageSource.gallery),
                                icon: const Icon(
                                  Icons.photo_library_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Gallery',
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _uploading
                                    ? null
                                    : () => _pick(ImageSource.camera),
                                icon: const Icon(
                                  Icons.photo_camera_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Camera',
                                  style: portalText(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _remarks,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Remarks (optional)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: portalText(
                            fontSize: 12,
                            color: OpColors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (!_viewMode)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _uploading ? null : _upload,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OpColors.purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Upload',
                              style: portalText(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
