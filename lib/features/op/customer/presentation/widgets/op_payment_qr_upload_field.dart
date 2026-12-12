import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:timelay_health/core/theme/portal_text.dart';

class OpPaymentQrUploadField extends StatelessWidget {
  const OpPaymentQrUploadField({
    super.key,
    required this.imageBytes,
    required this.onChanged,
    this.isCustomer = true,
    this.existingImageUrl,
  });

  final Uint8List? imageBytes;
  final ValueChanged<Uint8List?> onChanged;
  final bool isCustomer;
  final String? existingImageUrl;

  static const int maxBytes = 8 * 1024 * 1024;

  Future<void> _pickAndCrop(BuildContext context) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (picked == null || !context.mounted) return;

    final raw = await picked.readAsBytes();
    if (raw.length > maxBytes) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image must be 8 MB or smaller'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    if (!context.mounted) return;

    final cropped = await showOpPaymentQrCropDialog(context, raw);
    if (cropped != null) onChanged(cropped);
  }

  @override
  Widget build(BuildContext context) {
    final subject = isCustomer ? "customer's" : "doctor's";
    final hasImage =
        imageBytes != null ||
        (existingImageUrl != null && existingImageUrl!.trim().isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PAYMENT QR / CARD IMAGE',
          style: portalText(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF94A3B8),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomPaint(
              foregroundPainter: !hasImage
                  ? const OpDashedRRectPainter(
                      color: Color(0xFFCBD5E1),
                      radius: 12,
                    )
                  : null,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: !hasImage
                      ? null
                      : Border.all(color: const Color(0xFFCBD5E1)),
                ),
                clipBehavior: Clip.antiAlias,
                child: !hasImage
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 22,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'No image',
                            style: portalText(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imageBytes != null)
                            Image.memory(imageBytes!, fit: BoxFit.cover)
                          else
                            Image.network(
                              existingImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 20,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          if (imageBytes != null)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: InkWell(
                                onTap: () => onChanged(null),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Color(0xCC0F172A),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text:
                              'Upload the $subject payment QR code or card image (JPG, PNG or WEBP, up to 8 MB). ',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF64748B),
                            height: 1.35,
                          ),
                        ),
                        TextSpan(
                          text:
                              'A crop popup will open so you can adjust the image.',
                          style: portalText(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2563EB),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: const Color(0xFF5B21B6),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => _pickAndCrop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.upload_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Upload & Crop',
                              style: portalText(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<Uint8List?> showOpPaymentQrCropDialog(
  BuildContext context,
  Uint8List sourceBytes,
) async {
  final codec = await ui.instantiateImageCodec(sourceBytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  if (!context.mounted) {
    image.dispose();
    return null;
  }

  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _PaymentQrCropDialog(image: image),
  );
}

class _PaymentQrCropDialog extends StatefulWidget {
  const _PaymentQrCropDialog({required this.image});

  final ui.Image image;

  @override
  State<_PaymentQrCropDialog> createState() => _PaymentQrCropDialogState();
}

class _PaymentQrCropDialogState extends State<_PaymentQrCropDialog> {
  double _scale = 1;
  Offset _offset = Offset.zero;
  bool _busy = false;

  @override
  void dispose() {
    widget.image.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      const outSize = 720.0;
      final imgW = widget.image.width.toDouble();
      final imgH = widget.image.height.toDouble();
      final base = outSize / (imgW < imgH ? imgW : imgH);
      final scale = base * _scale;
      final drawW = imgW * scale;
      final drawH = imgH * scale;
      final left = (outSize - drawW) / 2 + _offset.dx;
      final top = (outSize - drawH) / 2 + _offset.dy;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      canvas.drawImageRect(
        widget.image,
        Rect.fromLTWH(0, 0, imgW, imgH),
        Rect.fromLTWH(left, top, drawW, drawH),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final out = await picture.toImage(outSize.toInt(), outSize.toInt());
      final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
      out.dispose();
      picture.dispose();
      if (!mounted) return;
      Navigator.pop(context, bytes?.buffer.asUint8List());
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to crop image'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  'Crop Payment QR',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: const Color(0xFF94A3B8),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  color: const Color(0xFF0F172A),
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      setState(() => _offset += d.delta);
                    },
                    child: CustomPaint(
                      painter: _CropPainter(
                        image: widget.image,
                        scale: _scale,
                        offset: _offset,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Zoom',
                  style: portalText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF64748B),
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: _scale,
                    min: 1,
                    max: 3,
                    activeColor: const Color(0xFF5B21B6),
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _scale = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: portalText(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _busy ? null : _apply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B21B6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    child: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Use Image',
                            style: portalText(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OpDashedRRectPainter extends CustomPainter {
  const OpDashedRRectPainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1.4,
    this.dash = 4.0,
    this.gap = 3.0,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        (size.width - strokeWidth).clamp(0, double.infinity).toDouble(),
        (size.height - strokeWidth).clamp(0, double.infinity).toDouble(),
      ),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant OpDashedRRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dash != dash ||
        oldDelegate.gap != gap;
  }
}

class _CropPainter extends CustomPainter {
  _CropPainter({
    required this.image,
    required this.scale,
    required this.offset,
  });

  final ui.Image image;
  final double scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final base = size.shortestSide / (imgW < imgH ? imgW : imgH);
    final s = base * scale;
    final drawW = imgW * s;
    final drawH = imgH * s;
    final left = (size.width - drawW) / 2 + offset.dx;
    final top = (size.height - drawH) / 2 + offset.dy;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, imgW, imgH),
      Rect.fromLTWH(left, top, drawW, drawH),
      Paint()..filterQuality = FilterQuality.high,
    );
    final border = Paint()
      ..color = const Color(0xFFA78BFA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
        const Radius.circular(10),
      ),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) {
    return oldDelegate.scale != scale ||
        oldDelegate.offset != offset ||
        oldDelegate.image != image;
  }
}
