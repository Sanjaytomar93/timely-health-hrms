import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';
import 'package:timelay_health/features/op/revenue/presentation/models/op_revenue_analytics_ui.dart';
import 'package:timelay_health/features/op/revenue/presentation/widgets/op_revenue_widgets.dart';

void main() {
  test('OpRevenueAnalyticsRow parses savedBy and rowKey properly', () {
    final rowWithEmp = OpRevenueAnalyticsRow.fromJson({
      'date': '2026-11-30',
      'label': '2026-11-30',
      'categoryBreakdown': {
        'clinic': {'total': 1750, 'cash': 100, 'online': 1650, 'footFall': 6},
        'lab': {'total': 2210, 'cash': 0, 'online': 2210, 'footFall': 4},
        'pharmacy': {'total': 147, 'cash': 0, 'online': 147, 'footFall': 1},
      },
      'bankCredit': {
        'bankCredit': 0,
        'cashReceived': 0,
        'retailPharmacy': {
          'cash': 940,
          'online': 3919,
          'total': 4859,
          'footFall': 60,
        },
        'savedBy': 'G NARESH KUMAR',
      },
    });

    expect(rowWithEmp.rowKey, equals('2026-11-30'));
    expect(rowWithEmp.savedBy, equals('G NARESH KUMAR'));
    expect(rowWithEmp.retailPharmacy.cash, equals(940));
    expect(rowWithEmp.retailPharmacy.online, equals(3919));
    expect(rowWithEmp.retailPharmacy.footFall, equals(60));

    final rowEmpty = OpRevenueAnalyticsRow.fromJson({
      'date': '2026-12-01',
      'label': '2026-12-01',
      'bankCredit': null,
    });
    expect(rowEmpty.rowKey, equals('2026-12-01'));
    expect(rowEmpty.savedBy, isNull);
  });

  testWidgets(
    'OpRevenueAuditTable shows EMPLOYEE SUBMITTED BY column and allows entering Total Pharmacy Cash, Online, Footfall',
    (tester) async {
      final changes = <String, Map<String, num?>>{};
      String? savedRowKey;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OpRevenueAuditTable(
                rows: const [
                  OpAuditTableRowUi(
                    rowKey: '2026-11-30',
                    dateLabel: '30/11/26',
                    clinicCash: '100',
                    clinicOnline: '1,650',
                    clinicDue: '0',
                    clinicTotal: '1,750',
                    clinicFootfall: '6',
                    labCash: '0',
                    labOnline: '2,210',
                    labDue: '0',
                    labTotal: '2,210',
                    labFootfall: '4',
                    clinicPharmCash: '0',
                    clinicPharmOnline: '147',
                    clinicPharmDue: '0',
                    clinicPharmTotal: '147',
                    clinicPharmFootfall: '1',
                    ivPharmCash: '940',
                    ivPharmOnline: '3,772',
                    ivPharmDue: '0',
                    ivPharmTotal: '4,712',
                    ivPharmFootfall: '59',
                    totalPharmCash: '940',
                    totalPharmOnline: '3,919',
                    totalPharmTotal: '4,859',
                    totalPharmFootfall: '60',
                    rawTotalPharmCash: 940,
                    rawTotalPharmOnline: 3919,
                    rawTotalPharmFootfall: 60,
                    isRetailEditable: true,
                    hasUnsavedRetailChange: true,
                    grandCash: '1,040',
                    grandOnline: '7,779',
                    grandDue: '0',
                    grandTotal: '8,819',
                    grandFootfall: '70',
                    cashRcvd: '-',
                    cashDw: '-',
                    cashStatus: '-',
                    bankCredit: '-',
                    creditedDw: '-',
                    bankStatus: '-',
                    employeeSubmittedBy: 'G NARESH KUMAR',
                  ),
                  OpAuditTableRowUi(
                    dateLabel: 'TOTAL\n(1 row)',
                    isSummaryRow: true,
                    clinicCash: '100',
                    clinicOnline: '1,650',
                    clinicDue: '0',
                    clinicTotal: '1,750',
                    clinicFootfall: '6',
                    labCash: '0',
                    labOnline: '2,210',
                    labDue: '0',
                    labTotal: '2,210',
                    labFootfall: '4',
                    clinicPharmCash: '0',
                    clinicPharmOnline: '147',
                    clinicPharmDue: '0',
                    clinicPharmTotal: '147',
                    clinicPharmFootfall: '1',
                    ivPharmCash: '940',
                    ivPharmOnline: '3,772',
                    ivPharmDue: '0',
                    ivPharmTotal: '4,712',
                    ivPharmFootfall: '59',
                    totalPharmCash: '940',
                    totalPharmOnline: '3,919',
                    totalPharmTotal: '4,859',
                    totalPharmFootfall: '60',
                    grandCash: '1,040',
                    grandOnline: '7,779',
                    grandDue: '0',
                    grandTotal: '8,819',
                    grandFootfall: '70',
                    cashRcvd: '-',
                    cashDw: '-',
                    cashStatus: '-',
                    bankCredit: '-',
                    creditedDw: '-',
                    bankStatus: '-',
                    employeeSubmittedBy: '—',
                  ),
                ],
                onRetailPharmacyChanged: (key, {cash, online, footfall}) {
                  changes[key] = {
                    'cash': cash,
                    'online': online,
                    'footfall': footfall,
                  };
                },
                onSaveRetailPharmacy: (key) {
                  savedRowKey = key;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('EMPLOYEE SUBMITTED BY'), findsOneWidget);
      expect(find.text('G NARESH KUMAR'), findsOneWidget);

      // Exactly 3 TextFields (Total Pharmacy Cash, Online, Footfall only)
      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(3));

      await tester.enterText(textFields.at(0), '1000');
      expect(changes['2026-11-30']?['cash'], equals(1000));

      await tester.enterText(textFields.at(1), '4000');
      expect(changes['2026-11-30']?['online'], equals(4000));

      await tester.enterText(textFields.at(2), '65');
      expect(changes['2026-11-30']?['footfall'], equals(65));

      await tester.ensureVisible(find.byIcon(Icons.save_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.save_rounded));
      expect(savedRowKey, equals('2026-11-30'));
    },
  );
}
