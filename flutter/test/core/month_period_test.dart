import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/month_period.dart';

void main() {
  group('MonthPeriod with default start day', () {
    test('matches the calendar month', () {
      final period = MonthPeriod(DateTime(2026, 12, 15));
      expect(period.startDate, DateTime(2026, 12, 1));
      expect(period.endDate, DateTime(2027, 1, 1));
    });

    test('contains dates inside the month', () {
      final period = MonthPeriod(DateTime(2026, 12, 15));
      expect(period.contains(DateTime(2026, 12, 1)), isTrue);
      expect(period.contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
      expect(period.contains(DateTime(2027, 1, 1)), isFalse);
      expect(period.contains(DateTime(2026, 11, 30)), isFalse);
    });
  });

  group('MonthPeriod with custom start day', () {
    test('period spanning two calendar months', () {
      final period = MonthPeriod(DateTime(2026, 12, 10), startDay: 25);
      expect(period.startDate, DateTime(2026, 11, 25));
      expect(period.endDate, DateTime(2026, 12, 25));
    });

    test('reference date on the start day belongs to the new period', () {
      final period = MonthPeriod(DateTime(2026, 12, 25), startDay: 25);
      expect(period.startDate, DateTime(2026, 12, 25));
      expect(period.endDate, DateTime(2027, 1, 25));
    });

    test('clamps start day to 1...28', () {
      expect(MonthPeriod(DateTime(2026, 6, 1), startDay: 0).startDay, 1);
      expect(MonthPeriod(DateTime(2026, 6, 1), startDay: 99).startDay, 28);
    });

    test('handles year boundaries', () {
      final period = MonthPeriod(DateTime(2027, 1, 5), startDay: 20);
      expect(period.startDate, DateTime(2026, 12, 20));
      expect(period.endDate, DateTime(2027, 1, 20));
    });
  });

  group('series', () {
    test('returns consecutive periods oldest first', () {
      final periods = MonthPeriod.series(
        endingAt: DateTime(2026, 12, 15),
        count: 3,
      );
      expect(periods.length, 3);
      expect(periods.first.startDate, DateTime(2026, 10, 1));
      expect(periods.last.startDate, DateTime(2026, 12, 1));
    });

    test('previous period walks backwards', () {
      final current = MonthPeriod(DateTime(2026, 12, 15));
      final previous = MonthPeriod.previous(current);
      expect(previous.startDate, DateTime(2026, 11, 1));
      expect(previous.endDate, DateTime(2026, 12, 1));
    });
  });

  test('equality is based on start date and start day', () {
    expect(
      MonthPeriod(DateTime(2026, 12, 1)),
      MonthPeriod(DateTime(2026, 12, 31)),
    );
    expect(
      MonthPeriod(DateTime(2026, 12, 1), startDay: 5),
      isNot(MonthPeriod(DateTime(2026, 12, 1))),
    );
  });
}
