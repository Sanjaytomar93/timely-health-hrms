import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/op/cash_closing/data/datasources/op_cash_closing_remote_datasource.dart';
import 'package:timelay_health/features/op/cash_closing/presentation/screens/op_cash_closing_screen.dart';
import 'package:timelay_health/features/op/cash_closing/presentation/widgets/op_cash_closing_confirm_dialog.dart';
import 'package:timelay_health/features/op/cash_closing/presentation/widgets/op_denomination_sheet.dart';
import 'package:timelay_health/features/op/revenue/data/models/op_revenue_analytics_api_response.dart';

class _FakeCashClosingRemoteDataSource extends OpCashClosingRemoteDataSource {
  _FakeCashClosingRemoteDataSource(this.handler);

  final Future<OpRevenueAnalyticsApiResponse> Function(String from, String to)
      handler;

  @override
  Future<OpRevenueAnalyticsApiResponse> fetchRevenueAnalytics({
    required String from,
    required String to,
  }) =>
      handler(from, to);
}

void main() {
  testWidgets(
    'OpCashClosingScreen shows Save and — on unsaved Today even if API savedBy is Admin, and Saved on Yesterday',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final now = DateTime.now();
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final fakeDs = _FakeCashClosingRemoteDataSource((from, to) async {
        if (from == todayStr) {
          return OpRevenueAnalyticsApiResponse.fromJson({
            'success': true,
            'rows': [
              {
                'date': todayStr,
                'label': todayStr,
                'bankCredit': {
                  'clinicCashReceived': 0,
                  'labCashReceived': 0,
                  'retailPharmacy': {
                    'cash': 0,
                    'online': 0,
                    'due': 0,
                    'total': 0,
                    'footFall': 0,
                  },
                  'savedBy': 'Admin',
                },
              },
            ],
          });
        }
        return OpRevenueAnalyticsApiResponse.fromJson({
          'success': true,
          'rows': [
            {
              'date': from,
              'label': from,
              'bankCredit': {
                'clinicCashReceived': 800,
                'labCashReceived': 0,
                'retailPharmacy': {
                  'cash': 860,
                  'online': 4738,
                  'due': 0,
                  'total': 5598,
                  'footFall': 65,
                },
                'savedBy': 'G NARESH KUMAR',
              },
            },
          ],
        });
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OpCashClosingScreen(remoteDataSource: fakeDs),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cash Closing'), findsAtLeastNWidgets(1));
      expect(find.text('Daily accounts & reconciliation'), findsOneWidget);
      expect(find.text('Admin'), findsNothing);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Saved'), findsNothing);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);

      // Tapping Retail Pharmacy Cash opens Cash Denomination modal
      await tester.dragUntilVisible(
        find.text('Breakdown'),
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cash').last);
      await tester.pumpAndSettle();
      expect(find.text('Cash Denomination'), findsOneWidget);
      expect(
        find.textContaining('Entry for Retail Pharmacy'),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Tapping Online opens direct number dialog, not denomination sheet
      await tester.tap(find.text('Online').last);
      await tester.pumpAndSettle();
      expect(find.text('Enter Online'), findsOneWidget);
      final onlineField = tester.widget<TextField>(find.byType(TextField));
      expect(onlineField.controller?.text, isEmpty);
      expect(onlineField.decoration?.hintText, equals('0'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Tapping Save opens the confirmation dialog
      await tester.dragUntilVisible(
        find.text('Save'),
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Please Re-check Your Entry'), findsOneWidget);
      expect(find.text('Go Back'), findsNothing);
      expect(find.text('Yes, Save Permanently'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Switch to Yesterday -> shows saved state & employee name
      await tester.dragUntilVisible(
        find.text('Yesterday'),
        find.byType(ListView),
        const Offset(0, 300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();

      expect(find.text('G NARESH KUMAR'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('Save'), findsNothing);
    },
  );

  testWidgets('OpDenominationSheet has headings, no Cancel button, and applies',
      (WidgetTester tester) async {
    Map<int, int>? savedCounts;

    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OpDenominationSheet(
            departmentTitle: 'Lab',
            dateText: '03/12/2026',
            initialCounts: const {500: 2, 100: 3},
            onSave: (counts) {
              savedCounts = counts;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Cash Denomination'), findsOneWidget);
    expect(find.text('Entry for Lab · 03/12/2026'), findsOneWidget);
    expect(find.text('DENOMINATION'), findsOneWidget);
    expect(find.text('QTY'), findsOneWidget);
    expect(find.text('AMOUNT'), findsOneWidget);
    expect(find.text('TOTAL CASH'), findsOneWidget);
    expect(find.text('₹1,300'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.text('Apply ₹1,300'), findsOneWidget);

    await tester.tap(find.text('Apply ₹1,300'));
    await tester.pump();

    expect(savedCounts, isNotNull);
    expect(savedCounts?[500], equals(2));
    expect(savedCounts?[100], equals(3));
  });

  testWidgets('OpDenominationSheet Clear resets counts to zero', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OpDenominationSheet(
            departmentTitle: 'Clinic',
            initialCounts: const {500: 1},
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Apply ₹500'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pump();

    expect(find.text('Apply ₹0'), findsOneWidget);
  });

  testWidgets('OpCashClosingConfirmDialog shows summary and confirms save', (
    WidgetTester tester,
  ) async {
    bool confirmed = false;

    await tester.binding.setSurfaceSize(const Size(440, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OpCashClosingConfirmDialog(
            dateText: '02/12/2026',
            retailCash: 500,
            retailOnline: 500,
            retailFootfall: 10,
            clinicCash: 0,
            labCash: 0,
            clinicDenominations: const {500: 1},
            labDenominations: const {},
            onConfirm: () {
              confirmed = true;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Please Re-check Your Entry'), findsOneWidget);
    expect(find.text('Saving for 02/12/2026'), findsOneWidget);
    expect(find.text('GRAND TOTAL'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);
    expect(find.text('CASH DENOMINATION BREAKDOWN'), findsOneWidget);
    expect(find.text('Clinic · ₹500 × 1'), findsOneWidget);

    await tester.tap(find.text('Yes, Save Permanently'));
    await tester.pump();

    expect(confirmed, isTrue);
  });
}
