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
    final temp = booking['vitalsTemp']?.toString() ?? '';
    final bp = booking['vitalsBp']?.toString() ?? '';
    final pr = booking['vitalsPr']?.toString() ?? '';
    final weight = booking['vitalsWeight']?.toString() ?? '';
    final glucose = booking['vitalsGlucose']?.toString() ?? '';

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
            required double top,
            double? left,
            double? right,
            double? maxWidth,
            double fontSize = 11,
            bool bold = true,
            PdfColor? color,
          }) {
            return pw.Positioned(
              top: y(top),
              left: left != null ? x(left) : null,
              right: right != null ? r(right) : null,
              child: pw.SizedBox(
                width: maxWidth != null ? x(maxWidth) : null,
                child: pw.Text(
                  text,
                  style: pw.TextStyle(
                    fontSize: fontSize,
                    fontWeight:
                        bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: color ?? PdfColors.grey900,
                    letterSpacing: 0.2,
                    lineSpacing: 1.3,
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
              field(fullName, top: 102, left: 90, maxWidth: 280),
              field(date, top: 106, right: 40),
              field(age, top: 138, left: 90),
              field(gender, top: 138, left: 320),
              field(phone, top: 138, right: 100),
              field(purpose, top: 168, left: 90, maxWidth: 320),
              field(temp, top: 200, left: 90),
              field(bp, top: 200, left: 300),
              field(pr, top: 200, left: 500),
              field(weight, top: 200, right: 80),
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
