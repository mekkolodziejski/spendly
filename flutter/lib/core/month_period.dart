import 'package:intl/intl.dart';

/// A month window defined by a reference date and a configurable start day.
///
/// With `startDay == 1` the period matches a calendar month. With e.g.
/// `startDay == 25`, the period containing December 10, 2026 runs from
/// November 25 to December 25 (end exclusive).
class MonthPeriod {
  final DateTime referenceDate;
  final int startDay;

  MonthPeriod(this.referenceDate, {int startDay = 1})
      : startDay = startDay.clamp(minimumStartDay, maximumStartDay);

  static const int minimumStartDay = 1;
  static const int maximumStartDay = 28;

  /// First instant of the period (inclusive), local midnight.
  DateTime get startDate {
    final candidate =
        DateTime(referenceDate.year, referenceDate.month, startDay);
    if (referenceDate.isBefore(candidate)) {
      return DateTime(referenceDate.year, referenceDate.month - 1, startDay);
    }
    return candidate;
  }

  /// First instant after the period (exclusive).
  DateTime get endDate => DateTime(startDate.year, startDate.month + 1, startDay);

  bool contains(DateTime date) =>
      !date.isBefore(startDate) && date.isBefore(endDate);

  String get title {
    if (startDay == 1) {
      return DateFormat.yMMMM('en_US').format(referenceDate);
    }
    final lastDay = endDate.subtract(const Duration(days: 1));
    final formatter = DateFormat('d MMM');
    return '${formatter.format(startDate)} – ${formatter.format(lastDay)}';
  }

  /// The period immediately before this one.
  static MonthPeriod previous(MonthPeriod period) =>
      MonthPeriod(period.startDate.subtract(const Duration(days: 1)),
          startDay: period.startDay);

  /// `count` consecutive periods ending with the period containing
  /// [endingAt], oldest first.
  static List<MonthPeriod> series({
    required DateTime endingAt,
    required int count,
    int startDay = 1,
  }) {
    final periods = <MonthPeriod>[];
    var current = MonthPeriod(endingAt, startDay: startDay);
    for (var i = 0; i < count.clamp(0, 120); i++) {
      periods.add(current);
      current = previous(current);
    }
    return periods.reversed.toList();
  }

  @override
  bool operator ==(Object other) =>
      other is MonthPeriod &&
      other.startDay == startDay &&
      startDate.isAtSameMomentAs(other.startDate);

  @override
  int get hashCode => Object.hash(startDate, startDay);

  @override
  String toString() => 'MonthPeriod($title)';
}