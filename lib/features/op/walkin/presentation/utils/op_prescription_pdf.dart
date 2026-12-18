import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a printable Rx PDF — same template + field layout as React
/// `handlePrintPrescription`, using Flutter `pdf` (not a JS port).
class OpPrescriptionPdf {
  const OpPrescriptionPdf._();

  static const _asset = 'assets/images/op/prescription.jpg';

  /// React CSS page ≈ 210mm × 293mm @ 96dpi.
  static const _designW = 794.0;
  static const _designH = 1108.0;

  static Future<Uint8List> build(Map<String, dynamic> booking) async {
    final bytes = (await rootBundle.load(_asset)).buffer.asUint8List();
    final image = pw.MemoryImage(bytes);

    final title = (booking['patientTitle']?.toString() ?? '').trim();
    final name = (booking['patientName']?.toString() ?? 'N/A').trim();
    final fullName = '$title $name'.trim();
    final age = booking['patientAge']?.toString() ?? 'N/A';
    final gender = booking['patientGender']?.toString() ?? 'N/A';
    final phone = booking['patientPhone']?.toString() ?? 'N/A';
    final purpose = (booking['purpose']?.toString() ?? 'N/A').trim();
    final date = _formatDdMmYyyy(
      booking['appointmentDate']?.toString() ?? booking['date']?.toString(),
    );
    final tempRaw = (booking['vitalsTemp']?.toString() ?? '').trim();
    final bpRaw = (booking['vitalsBp']?.toString() ?? '').trim();
    final prRaw = (booking['vitalsPr']?.toString() ?? '').trim();
    final weightRaw = (booking['vitalsWeight']?.toString() ?? '').trim();
    final glucose = (booking['vitalsGlucose']?.toString() ?? '').trim();
    final temp = tempRaw.isNotEmpty ? '$tempRaw °F' : '';
    final bp = bpRaw.isNotEmpty ? '$bpRaw mmHg' : '';
    final pr = prRaw.isNotEmpty ? '$prRaw bpm' : '';
    final weight = weightRaw.isNotEmpty ? '$weightRaw Kg' : '';

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (ctx) {
          final w = ctx.page.pageFormat.width;
          final h = ctx.page.pageFormat.height;
          double x(double left) => left / _designW * w;
          double y(double top) => top / _designH * h;
          double r(double right) => right / _designW * w;

          pw.Widget field(
            String text, {
            double? top,
            double? lineY,
            double? left,
            double? right,
            double? maxWidth,
            double fontSize = 10.5,
            bool bold = true,
            PdfColor? color,
            int? maxLines = 1,
          }) {
            assert(top != null || lineY != null);
            return pw.Positioned(
              top: top != null ? y(top) : null,
              bottom: lineY != null ? (h - y(lineY) + 1.2) : null,
              left: left != null ? x(left) : null,
              right: right != null ? r(right) : null,
              child: pw.SizedBox(
                width: maxWidth != null ? x(maxWidth) : null,
                child: pw.Text(
                  text,
                  maxLines: maxLines,
                  style: pw.TextStyle(
                    fontSize: fontSize,
                    fontWeight:
                        bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: color ?? PdfColors.grey900,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            );
          }

          return pw.Stack(
            children: [
              pw.Positioned.fill(
                child: pw.Image(image, fit: pw.BoxFit.fill),
              ),
              field(fullName, lineY: 116.9, left: 72, maxWidth: 540),
              field(date, lineY: 116.9, left: 656, maxWidth: 112),
              field(age, lineY: 149.7, left: 60, maxWidth: 145),
              field(gender, lineY: 149.7, left: 262, maxWidth: 185),
              field(phone, lineY: 149.7, left: 504, maxWidth: 255),
              field(purpose, lineY: 181.9, left: 92, maxWidth: 665),
              field(temp, lineY: 214.1, left: 70, maxWidth: 150),
              field(bp, lineY: 214.1, left: 250, maxWidth: 180),
              field(pr, lineY: 214.1, left: 462, maxWidth: 140),
              field(weight, lineY: 214.1, left: 656, maxWidth: 112),
              if (glucose.trim().isNotEmpty)
                field(
                  'Glucose: ${glucose.trim()}mg/dl',
                  top: 240,
                  right: 40,
                  fontSize: 12,
                  color: PdfColor.fromInt(0xFF1D4ED8),
                ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static String _formatDdMmYyyy(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'N/A';
    final s = raw.trim();
    final iso = DateTime.tryParse(s);
    if (iso != null) {
      final d = iso.toLocal();
      return '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/'
          '${d.year}';
    }
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    if (m != null) return '${m[3]}/${m[2]}/${m[1]}';
    return s;
  }
}
