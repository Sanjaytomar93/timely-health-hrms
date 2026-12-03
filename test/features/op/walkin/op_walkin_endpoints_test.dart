import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/op/walkin/data/endpoints/op_walkin_endpoints.dart';

void main() {
  final referenceDate = DateTime(2026, 11, 27);

  test('uses the requested date range for every Walk-in period', () {
    expect(OpWalkinDateRange.forPeriod('Yesterday', now: referenceDate), (
      '2026-11-26',
      '2026-11-26',
    ));
    expect(OpWalkinDateRange.forPeriod('This Week', now: referenceDate), (
      '2026-11-23',
      '2026-11-27',
    ));
    expect(OpWalkinDateRange.forPeriod('Last 7 Days', now: referenceDate), (
      '2026-11-21',
      '2026-11-27',
    ));
    expect(OpWalkinDateRange.forPeriod('This Month', now: referenceDate), (
      '2026-11-01',
      '2026-11-30',
    ));
    expect(OpWalkinDateRange.forPeriod('Last Month', now: referenceDate), (
      '2026-10-01',
      '2026-10-31',
    ));
    expect(OpWalkinDateRange.forPeriod('This Year', now: referenceDate), (
      '2026-01-01',
      '2026-12-31',
    ));
    expect(OpWalkinDateRange.forPeriod('All', now: referenceDate), (
      null,
      null,
    ));
  });

  test('always includes summary=true in Walk-in bookings requests', () {
    final yesterdayUrl = Uri.parse(
      OpWalkinEndpoints.getAllBookings(
        apptFrom: '2026-11-26',
        apptTo: '2026-11-26',
      ),
    );
    final allUrl = Uri.parse(OpWalkinEndpoints.getAllBookings());
    final bookingsUrl = Uri.parse(
      OpWalkinEndpoints.getAllBookings(
        apptFrom: '2026-11-23',
        apptTo: '2026-11-27',
        summary: false,
      ),
    );

    expect(yesterdayUrl.path, '/api/appointment-slots/getallbookings');
    expect(yesterdayUrl.queryParameters, {
      'apptFrom': '2026-11-26',
      'apptTo': '2026-11-26',
      'opOnly': '1',
      'summary': 'true',
    });
    expect(allUrl.queryParameters, {'opOnly': '1', 'summary': 'true'});
    expect(bookingsUrl.queryParameters, {
      'apptFrom': '2026-11-23',
      'apptTo': '2026-11-27',
      'opOnly': '1',
    });
  });

  test('generates exact filter URLs matching user web dashboard requests', () {
    final filters = {
      'Yesterday': {
        'apptFrom': '2026-11-26',
        'apptTo': '2026-11-26',
        'opOnly': '1',
        'summary': 'true',
      },
      'This Week': {
        'apptFrom': '2026-11-23',
        'apptTo': '2026-11-27',
        'opOnly': '1',
        'summary': 'true',
      },
      'Last 7 Days': {
        'apptFrom': '2026-11-21',
        'apptTo': '2026-11-27',
        'opOnly': '1',
        'summary': 'true',
      },
      'This Month': {
        'apptFrom': '2026-11-01',
        'apptTo': '2026-11-30',
        'opOnly': '1',
        'summary': 'true',
      },
      'Last Month': {
        'apptFrom': '2026-10-01',
        'apptTo': '2026-10-31',
        'opOnly': '1',
        'summary': 'true',
      },
      'This Year': {
        'apptFrom': '2026-01-01',
        'apptTo': '2026-12-31',
        'opOnly': '1',
        'summary': 'true',
      },
      'All': {'opOnly': '1', 'summary': 'true'},
    };

    for (final entry in filters.entries) {
      final (from, to) = OpWalkinDateRange.forPeriod(entry.key, now: referenceDate);
      final url = Uri.parse(
        OpWalkinEndpoints.getAllBookings(apptFrom: from, apptTo: to, summary: true),
      );
      expect(url.queryParameters, entry.value, reason: 'Failed for ${entry.key}');
    }
  });
}
