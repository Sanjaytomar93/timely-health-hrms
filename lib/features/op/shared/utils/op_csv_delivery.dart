import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timelay_health/core/notifications/download_notification.dart';
import 'package:timelay_health/core/theme/portal_text.dart';
import 'package:timelay_health/features/op/shared/theme/op_colors.dart';

enum OpCsvAction { download, share }

/// Generic, production-grade CSV delivery and export utility.
/// Handles RFC 4180 escaping, modal action sheets, Android/iOS download directories,
/// system notification on download complete, and file sharing with SharePlus.
class OpCsvDelivery {
  const OpCsvDelivery._();

  /// Standard dd-MM-yyyy date stamp (e.g. 30-11-2026).
  static String dateStamp([DateTime? date]) {
    final now = date ?? DateTime.now();
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    return '$dd-$mm-${now.year}';
  }

  /// ISO yyyy-MM-dd date stamp (e.g. 2026-11-30).
  static String isoDateStamp([DateTime? date]) {
    final now = date ?? DateTime.now();
    final yyyy = now.year.toString();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  /// Escapes CSV values according to RFC 4180.
  static String escape(String val) {
    if (val.contains(',') ||
        val.contains('"') ||
        val.contains('\n') ||
        val.contains('\r')) {
      return '"${val.replaceAll('"', '""')}"';
    }
    return val;
  }

  /// Builds a complete CSV string from headers and table rows.
  static String buildCsv({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final buf = StringBuffer();
    buf.writeln(headers.map(escape).join(','));
    for (final row in rows) {
      buf.writeln(row.map(escape).join(','));
    }
    return buf.toString();
  }

  /// Resolves the device's public or app download directory.
  static Future<Directory> downloadDirectory() async {
    if (Platform.isAndroid) {
      final public = Directory('/storage/emulated/0/Download');
      if (await public.exists()) {
        try {
          final probe = File('${public.path}/.timely_write_probe');
          await probe.writeAsString('ok', flush: true);
          await probe.delete();
          return public;
        } catch (_) {}
      }
    }
    final downloads = await getDownloadsDirectory();
    if (downloads != null) return downloads;
    return getApplicationDocumentsDirectory();
  }

  /// Displays the modal action sheet offering Download CSV or Share CSV.
  static Future<OpCsvAction?> showActionSheet({
    required BuildContext context,
    required String title,
    required String subtitle,
    String downloadTitle = 'Download CSV',
    String downloadSubtitle = 'Save CSV file on this device (Downloads)',
    String shareTitle = 'Share CSV',
    String shareSubtitle = 'Send via WhatsApp, Drive, Files, Gmail…',
  }) {
    return showModalBottomSheet<OpCsvAction>(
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
                  title,
                  style: portalText(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: OpColors.heading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: portalText(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: OpColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                _ActionTile(
                  icon: Icons.download_rounded,
                  title: downloadTitle,
                  subtitle: downloadSubtitle,
                  color: OpColors.primary,
                  onTap: () => Navigator.pop(ctx, OpCsvAction.download),
                ),
                _ActionTile(
                  icon: Icons.share_rounded,
                  title: shareTitle,
                  subtitle: shareSubtitle,
                  color: OpColors.green,
                  onTap: () => Navigator.pop(ctx, OpCsvAction.share),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Delivers CSV file via download (with system notification) or system share sheet.
  static Future<String?> deliver({
    required String csvContent,
    required String fileName,
    required OpCsvAction action,
    String? subject,
  }) async {
    if (action == OpCsvAction.share) {
      final dir = await getTemporaryDirectory();
      final shareFile = File('${dir.path}/$fileName');
      await shareFile.writeAsString(csvContent, encoding: utf8, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(shareFile.path, mimeType: 'text/csv', name: fileName),
          ],
          subject: subject ?? fileName.replaceAll('.csv', ''),
        ),
      );
      return null;
    }

    final bytes = utf8.encode(csvContent);
    // Trigger native download notification (shows in mobile notification tray & opens on tap)
    final native = await DownloadNotification.saveFileAndNotify(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'text/csv',
    );

    // Also write to public download directory if possible so user can access from Downloads
    try {
      final dir = await downloadDirectory();
      final downloadFile = File('${dir.path}/$fileName');
      await downloadFile.writeAsString(csvContent, encoding: utf8, flush: true);
      return downloadFile.path;
    } catch (_) {}

    return native?.path;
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
