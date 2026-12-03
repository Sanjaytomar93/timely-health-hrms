import 'package:flutter_test/flutter_test.dart';
import 'package:timelay_health/features/admin/attendance/data/endpoints/late_today_endpoints.dart';
import 'package:timelay_health/features/admin/attendance/domain/repositories/late_today_repository.dart';
import 'package:timelay_health/features/admin/attendance/presentation/bloc/late_today_cubit.dart';
import 'package:timelay_health/features/admin/attendance/presentation/bloc/late_today_state.dart';
import 'package:timelay_health/features/admin/attendance/presentation/models/late_today_ui.dart';

class MockLateTodayRepository implements LateTodayRepository {
  String? lastDate;
  String? lastMonth;
  String? lastFromDate;
  String? lastToDate;

  @override
  Future<LateTodayUi> getLateRecords({
    String? date,
    String? month,
    String? fromDate,
    String? toDate,
  }) async {
    lastDate = date;
    lastMonth = month;
    lastFromDate = fromDate;
    lastToDate = toDate;
    return LateTodayUi.empty;
  }
}

void main() {
  group('LateTodayEndpoints', () {
    test('builds URL for today only', () {
      final url = LateTodayEndpoints.lateToday(date: '2026-11-28');
      expect(url, contains('today=2026-11-28'));
      expect(url, contains('fromDate=2026-11-28'));
      expect(url, contains('toDate=2026-11-28'));
      expect(url, isNot(contains('month=')));
    });

    test('builds URL for date range', () {
      final url = LateTodayEndpoints.lateToday(
        fromDate: '2026-11-01',
        toDate: '2026-11-10',
      );
      expect(url, contains('fromDate=2026-11-01'));
      expect(url, contains('toDate=2026-11-10'));
      expect(url, contains('today=null'));
      expect(url, isNot(contains('month=')));
    });

    test('builds URL for month selection', () {
      final url = LateTodayEndpoints.lateToday(month: '2026-11');
      expect(url, contains('month=2026-11'));
      expect(url, contains('today=null'));
      expect(url, isNot(contains('fromDate=')));
    });
  });

  group('LateTodayCubit', () {
    late MockLateTodayRepository repository;
    late LateTodayCubit cubit;

    setUp(() {
      repository = MockLateTodayRepository();
      cubit = LateTodayCubit(repository: repository);
    });

    tearDown(() {
      cubit.close();
    });

    test('load today records', () async {
      await cubit.load(date: '2026-11-28');
      expect(repository.lastDate, equals('2026-11-28'));
      expect(repository.lastMonth, isNull);
      expect(repository.lastFromDate, isNull);
      expect(repository.lastToDate, isNull);
      expect(cubit.state, isA<LateTodayLoaded>());
    });

    test('load date range records', () async {
      await cubit.load(fromDate: '2026-11-01', toDate: '2026-11-10');
      expect(repository.lastFromDate, equals('2026-11-01'));
      expect(repository.lastToDate, equals('2026-11-10'));
      expect(repository.lastDate, isNull);
      expect(repository.lastMonth, isNull);
      expect(cubit.state, isA<LateTodayLoaded>());
    });

    test('load month records', () async {
      await cubit.load(month: '2026-11');
      expect(repository.lastMonth, equals('2026-11'));
      expect(repository.lastDate, isNull);
      expect(repository.lastFromDate, isNull);
      expect(repository.lastToDate, isNull);
      expect(cubit.state, isA<LateTodayLoaded>());
    });
  });
}
