import Foundation

/// A month window defined by a reference date and a configurable start day.
///
/// With `startDay == 1` the period matches a calendar month. With e.g.
/// `startDay == 25`, the period containing December 10, 2026 runs from
/// November 25 to December 25 (end exclusive).
struct MonthPeriod: Identifiable, Hashable {
    var referenceDate: Date
    var startDay: Int

    static let minimumStartDay = 1
    static let maximumStartDay = 28

    init(referenceDate: Date, startDay: Int) {
        self.referenceDate = referenceDate
        self.startDay = min(max(startDay, Self.minimumStartDay), Self.maximumStartDay)
    }

    var id: String { "\(startDate.timeIntervalSinceReferenceDate)|\(startDay)" }

    var calendar: Calendar { .current }

    /// First instant of the period (inclusive).
    var startDate: Date {
        var components = calendar.dateComponents([.year, .month], from: referenceDate)
        components.day = startDay
        let candidate = calendar.date(from: components) ?? calendar.startOfDay(for: referenceDate)
        if referenceDate < candidate {
            return calendar.date(byAdding: .month, value: -1, to: candidate) ?? candidate
        }
        return candidate
    }

    /// First instant after the period (exclusive).
    var endDate: Date {
        calendar.date(byAdding: .month, value: 1, to: startDate) ?? startDate
    }

    func contains(_ date: Date) -> Bool {
        date >= startDate && date < endDate
    }

    var title: String {
        if startDay == 1 {
            return Self.monthYearFormatter.string(from: referenceDate)
        }
        let start = Self.dayMonthFormatter.string(from: startDate)
        let lastDay = calendar.date(byAdding: .day, value: -1, to: endDate) ?? endDate
        let end = Self.dayMonthFormatter.string(from: lastDay)
        return "\(start) – \(end)"
    }

    /// The period immediately before this one.
    static func previous(_ period: MonthPeriod) -> MonthPeriod {
        let dayBeforeStart = period.calendar.date(byAdding: .day, value: -1, to: period.startDate)
            ?? period.referenceDate
        return MonthPeriod(referenceDate: dayBeforeStart, startDay: period.startDay)
    }

    /// `count` consecutive periods ending with the period containing `reference`, oldest first.
    static func series(endingAt reference: Date, count: Int, startDay: Int) -> [MonthPeriod] {
        var periods: [MonthPeriod] = []
        var current = MonthPeriod(referenceDate: reference, startDay: startDay)
        for _ in 0..<max(count, 0) {
            periods.append(current)
            current = previous(current)
        }
        return periods.reversed()
    }

    private static let monthYearFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter
    }()

    private static let dayMonthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("d MMM")
        return formatter
    }()
}