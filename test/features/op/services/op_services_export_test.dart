import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/op/services/presentation/models/op_services_ui.dart';
import 'package:timelay_health/features/op/services/presentation/utils/op_services_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OpServicesExport (CSV)', () {
    test('throws exception when exporting an empty list', () {
      expect(
        () => OpServicesExport.generateCsv(const []),
        throwsA(isA<Exception>()),
      );
    });

    test('generates valid CSV matching expected headers and formatting', () {
      final services = [
        const OpServiceUi(
          id: 's1',
          name: 'General Consultation',
          price: 800,
          createdAt: '28 Nov 2026',
          description: 'General doctor consultation service, outpatient',
        ),
        const OpServiceUi(
          id: 's2',
          name: 'ECG, Test',
          price: 300,
          createdAt: '2026-11-20',
          description: 'Heart "rhythm" test',
        ),
      ];

      final csv = OpServicesExport.generateCsv(services);
      final lines = csv.trim().split('\n');

      // Verify header matching screenshot
      expect(lines[0], '#,Service Name,Price (INR),Description,Created At');

      // Verify first row
      expect(
        lines[1],
        '1,General Consultation,800,"General doctor consultation service, outpatient",28/11/2026',
      );

      // Verify second row with escaped comma and quotes
      expect(
        lines[2],
        '2,"ECG, Test",300,"Heart ""rhythm"" test",20/11/2026',
      );
    });

    test('generates expected filename format', () {
      final name = OpServicesExport.fileName(DateTime(2026, 11, 28));
      expect(name, 'services_2026-11-28.csv');
    });
  });
}
