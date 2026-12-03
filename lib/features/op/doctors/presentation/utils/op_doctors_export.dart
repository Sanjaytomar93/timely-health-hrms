import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/camp/dashboard/presentation/utils/camp_pdf_delivery.dart';
import 'package:timelay_health/features/op/dashboard/presentation/theme/op_colors.dart';
import 'package:timelay_health/features/op/doctors/presentation/models/op_doctors_ui.dart';

export 'package:timelay_health/features/camp/dashboard/presentation/utils/camp_pdf_delivery.dart'
    show CampPdfAction;

class OpDoctorsExport {
  const OpDoctorsExport._();

  static const _dayFull = {
    'Mon': 'Monday',
    'Tue': 'Tuesday',
    'Wed': 'Wednesday',
    'Thu': 'Thursday',
    'Fri': 'Friday',
    'Sat': 'Saturday',
    'Sun': 'Sunday',
  };

  static String _dateStamp([DateTime? date]) {
    final now = date ?? DateTime.now();
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    return '$dd-$mm-${now.year}';
  }

  static String _fileName([DateTime? date]) =>
      'doctor_records ${_dateStamp(date)}.pdf';

  static String _daysLabel(List<String> days) {
    if (days.isEmpty) return '—';
    return days.map((d) => _dayFull[d] ?? d).join('; ');
  }

  static String _dash(String value) {
    final text = value.trim();
    return text.isEmpty ? '—' : text;
  }

  static Future<({pw.Font regular, pw.Font bold})> _fonts() async {
    try {
      final r = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      );
      final b = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
      );
      return (regular: r, bold: b);
    } catch (_) {
      return (regular: pw.Font.helvetica(), bold: pw.Font.helveticaBold());
    }
  }

  static pw.Widget _cell(
    String text, {
    bool header = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Container(
      alignment: align == pw.TextAlign.center
          ? pw.Alignment.center
          : align == pw.TextAlign.right
              ? pw.Alignment.centerRight
              : pw.Alignment.centerLeft,
      padding: pw.EdgeInsets.symmetric(
        horizontal: 4,
        vertical: header ? 6 : 5,
      ),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: header ? 7.5 : 7,
          fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: PdfColors.black,
        ),
      ),
    );
  }

  static Future<CampPdfAction?> showActionSheet(BuildContext context) {
    return showModalBottomSheet<CampPdfAction>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(12, 0, 12, 10 + bottom),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8DEE6),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Export Doctors',
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: OpColors.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Download or share doctor records PDF',
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: OpColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                _ActionTile(
                  icon: Icons.download_rounded,
                  title: 'Download',
                  subtitle: 'Save PDF on this device',
                  color: OpColors.primary,
                  onTap: () => Navigator.pop(ctx, CampPdfAction.download),
                ),
                _ActionTile(
                  icon: Icons.share_rounded,
                  title: 'Share',
                  subtitle: 'Send via WhatsApp, Drive, Files…',
                  color: OpColors.green,
                  onTap: () => Navigator.pop(ctx, CampPdfAction.share),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<String?> export({
    required List<OpDoctorUi> doctors,
    required CampPdfAction action,
  }) async {
    if (doctors.isEmpty) {
      throw Exception('No records to export');
    }

    final fonts = await _fonts();
    final fileName = _fileName();
    final title = fileName.replaceAll('.pdf', '');
    final doc = pw.Document();

    final headers = [
      _cell('Sl No', header: true, align: pw.TextAlign.center),
      _cell('Doctor ID', header: true),
      _cell('Doctor Name', header: true),
      _cell('Specialization', header: true),
      _cell('Qualification', header: true),
      _cell('Experience (Years)', header: true, align: pw.TextAlign.center),
      _cell('Phone', header: true),
      _cell('Email', header: true),
      _cell('Consultation Fee (INR)', header: true, align: pw.TextAlign.right),
      _cell('Available Days', header: true),
      _cell('Available Time', header: true),
      _cell('Status', header: true, align: pw.TextAlign.center),
      _cell('Joined Date', header: true),
    ];

    final rows = <List<pw.Widget>>[
      for (var i = 0; i < doctors.length; i++)
        [
          _cell('${i + 1}', align: pw.TextAlign.center),
          _cell(_dash(doctors[i].id)),
          _cell(_dash(doctors[i].name)),
          _cell(_dash(doctors[i].specialization)),
          _cell(_dash(doctors[i].qualification)),
          _cell('${doctors[i].experienceYrs}', align: pw.TextAlign.center),
          _cell(_dash(doctors[i].phone)),
          _cell(_dash(doctors[i].email)),
          _cell('${doctors[i].fee}', align: pw.TextAlign.right),
          _cell(_daysLabel(doctors[i].scheduleDays)),
          _cell(_dash(doctors[i].scheduleTime)),
          _cell(
            doctors[i].active ? 'active' : 'inactive',
            align: pw.TextAlign.center,
          ),
          _cell(_dash(doctors[i].joinedAt)),
        ],
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
        header: (_) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.black,
            ),
          ),
        ),
        build: (_) => [
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
            columnWidths: {
              0: const pw.FixedColumnWidth(28),
              1: const pw.FlexColumnWidth(1.4),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(1.1),
              5: const pw.FixedColumnWidth(52),
              6: const pw.FlexColumnWidth(1.0),
              7: const pw.FlexColumnWidth(1.6),
              8: const pw.FixedColumnWidth(58),
              9: const pw.FlexColumnWidth(1.6),
              10: const pw.FlexColumnWidth(1.2),
              11: const pw.FixedColumnWidth(42),
              12: const pw.FlexColumnWidth(1.0),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey400),
                repeat: true,
                children: headers,
              ),
              for (final row in rows) pw.TableRow(children: row),
            ],
          ),
        ],
      ),
    );

    return CampPdfDelivery.deliver(
      bytes: await doc.save(),
      fileName: fileName,
      action: action,
      subject: title,
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: portalText(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: OpColors.heading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: portalText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: OpColors.muted,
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
}
