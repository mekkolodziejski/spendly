import XCTest
@testable import spendly

@MainActor
final class MonthPeriodTests: XCTestCase {
    private var calendar: Calendar { .current }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)!
    }

    func testCalendarMonthWithStartDayOne() {
        let period = MonthPeriod(referenceDate: date(2026, 12, 15), startDay: 1)
        XCTAssertEqual(period.startDate, date(2026, 12, 1))
        XCTAssertEqual(period.endDate, date(2027, 1, 1))
        XCTAssertTrue(period.contains(date(2026, 12, 1)))
        XCTAssertTrue(period.contains(date(2026, 12, 31)))
        XCTAssertFalse(period.contains(date(2027, 1, 1)))
    }

    func testPeriodWithCustomStartDayBeforeStartDay() {
        // December 10 with start day 25 belongs to Nov 25 – Dec 25.
        let period = MonthPeriod(referenceDate: date(2026, 12, 10), startDay: 25)
        XCTAssertEqual(period.startDate, date(2026, 11, 25))
        XCTAssertEqual(period.endDate, date(2026, 12, 25))
        XCTAssertTrue(period.contains(date(2026, 12, 10)))
        XCTAssertFalse(period.contains(date(2026, 12, 25))) // end exclusive
    }

    func testPeriodWithCustomStartDayAfterStartDay() {
        // December 26 with start day 25 belongs to Dec 25 – Jan 25.
        let period = MonthPeriod(referenceDate: date(2026, 12, 26), startDay: 25)
        XCTAssertEqual(period.startDate, date(2026, 12, 25))
        XCTAssertEqual(period.endDate, date(2027, 1, 25))
    }

    func testStartDayIsClamped() {
        let period = MonthPeriod(referenceDate: date(2026, 6, 15), startDay: 99)
        XCTAssertEqual(period.startDay, 28)
        let low = MonthPeriod(referenceDate: date(2026, 6, 15), startDay: 0)
        XCTAssertEqual(low.startDay, 1)
    }

    func testPreviousPeriod() {
        let current = MonthPeriod(referenceDate: date(2026, 12, 15), startDay: 1)
        let previous = MonthPeriod.previous(current)
        XCTAssertEqual(previous.startDate, date(2026, 11, 1))
        XCTAssertEqual(previous.endDate, date(2026, 12, 1))
        XCTAssertFalse(previous.contains(current.startDate))
        XCTAssertTrue(current.contains(previous.endDate))
    }

    func testSeriesIsOldestFirstAndContiguous() {
        let periods = MonthPeriod.series(endingAt: date(2026, 12, 15), count: 4, startDay: 1)
        XCTAssertEqual(periods.count, 4)
        XCTAssertEqual(periods.first?.startDate, date(2026, 9, 1))
        XCTAssertEqual(periods.last?.startDate, date(2026, 12, 1))
        for index in 1..<periods.count {
            XCTAssertEqual(periods[index - 1].endDate, periods[index].startDate)
        }
    }

    func testTitleForCalendarMonth() {
        let period = MonthPeriod(referenceDate: date(2026, 12, 15), startDay: 1)
        XCTAssertFalse(period.title.isEmpty)
        XCTAssertTrue(period.title.contains("2026"))
    }
}