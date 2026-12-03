import 'package:flutter/material.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';
import 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart';

export 'package:timelay_health/features/op/shared/utils/op_csv_delivery.dart'
    show OpCsvAction;

class OpServicesExport {
  const OpServicesExport._();

  static String fileName([DateTime? date]) =>
      'services_${OpCsvDelivery.isoDateStamp(date)}.csv';

  static String _formatCreatedDate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return '';
    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      final dd = parsed.day.toString().padLeft(2, '0');
      final mm = parsed.month.toString().padLeft(2, '0');
      return '$dd/$mm/${parsed.year}';
    }
    const months = {
      'jan': '01',
      'feb': '02',
      'mar': '03',
      'apr': '04',
      'may': '05',
      'jun': '06',
      'jul': '07',
      'aug': '08',
      'sep': '09',
      'oct': '10',
      'nov': '11',
      'dec': '12',
    };
    final parts = text.split(' ');
    if (parts.length == 3 && months.containsKey(parts[1].toLowerCase())) {
      final dd = parts[0].padLeft(2, '0');
      final mm = months[parts[1].toLowerCase()]!;
      final yyyy = parts[2];
      return '$dd/$mm/$yyyy';
    }
    return text;
  }

  static String generateCsv(List<OpServiceUi> services) {
    if (services.isEmpty) {
      throw Exception('No records to export');
    }
    const headers = ['#', 'Service Name', 'Price (INR)', 'Description', 'Created At'];
    final rows = <List<String>>[
      for (var i = 0; i < services.length; i++)
        [
          '${i + 1}',
          services[i].name.trim(),
          '${services[i].price}',
          services[i].description.trim(),
          _formatCreatedDate(services[i].createdAt),
        ],
    ];
    return OpCsvDelivery.buildCsv(headers: headers, rows: rows);
  }

  static Future<OpCsvAction?> showActionSheet(BuildContext context) {
    return OpCsvDelivery.showActionSheet(
      context: context,
      title: 'Export Services CSV',
      subtitle: 'Download or share service records CSV file',
    );
  }

  static Future<String?> export({
    required List<OpServiceUi> services,
    required OpCsvAction action,
    DateTime? date,
  }) {
    final csvContent = generateCsv(services);
    final file = fileName(date);
    return OpCsvDelivery.deliver(
      csvContent: csvContent,
      fileName: file,
      action: action,
      subject: file.replaceAll('.csv', ''),
    );
  }
}
