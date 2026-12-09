import XCTest
@testable import spendly

@MainActor
final class FinancialCalculatorTests: XCTestCase {
    private struct TestEntry: MonetaryEntry {
        let amount: Decimal
        let type: TransactionType
        let date: Date
    }

    private struct TestCategorizedEntry: CategorizedEntry {
        let amount: Decimal
        let type: TransactionType
        let date: Date
        let categoryName: String?
    }

    private let referenceDate = Date(timeIntervalSince1970: 1_767_225_600) // 2026-01-01 00:00 UTC

    // MARK: - Totals

    func testTotalBalanceSumsIncomeMinusExpenses() {
        let entries = [
            TestEntry(amount: 100, type: .income, date: referenceDate),
            TestEntry(amount: 30, type: .expense, date: referenceDate),
            TestEntry(amount: 20.5, type: .expense, date: referenceDate),
        ]
        XCTAssertEqual(FinancialCalculator.totalBalance(entries), 49.5)
    }

    func testEmptyEntriesReturnZero() {
        XCTAssertEqual(FinancialCalculator.totalBalance([]), 0)
        XCTAssertEqual(FinancialCalculator.income([]), 0)
        XCTAssertEqual(FinancialCalculator.expenses([]), 0)
        XCTAssertEqual(FinancialCalculator.net([]), 0)
    }

    func testIncomeAndExpenseSumsIgnoreOppositeType() {
        let entries = [
            TestEntry(amount: 100, type: .income, date: referenceDate),
            TestEntry(amount: 40, type: .expense, date: referenceDate),
        ]
        XCTAssertEqual(FinancialCalculator.income(entries), 100)
        XCTAssertEqual(FinancialCalculator.expenses(entries), 40)
        XCTAssertEqual(FinancialCalculator.net(entries), 60)
    }

    func testNegativeNetResult() {
        let entries = [
            TestEntry(amount: 10, type: .income, date: referenceDate),
            TestEntry(amount: 40, type: .expense, date: referenceDate),
        ]
        XCTAssertEqual(FinancialCalculator.net(entries), -30)
    }

    // MARK: - Decimal precision

    func testDecimalPrecisionAvoidsFloatingPointErrors() {
        let entries = [
            TestEntry(amount: Decimal(string: "0.1")!, type: .expense, date: referenceDate),
            TestEntry(amount: Decimal(string: "0.2")!, type: .expense, date: referenceDate),
        ]
        // With Double this would be 0.30000000000000004.
        XCTAssertEqual(FinancialCalculator.expenses(entries), Decimal(string: "0.3"))
    }

    func testLargeAmountsStayExact() {
        let entries = [
            TestEntry(amount: Decimal(string: "999999999.99")!, type: .income, date: referenceDate),
            TestEntry(amount: Decimal(string: "0.01")!, type: .expense, date: referenceDate),
        ]
        XCTAssertEqual(FinancialCalculator.net(entries), Decimal(string: "999999999.98"))
    }

    // MARK: - Period filtering

    func testEntriesInPeriodRespectsBoundaries() {
        let period = MonthPeriod(referenceDate: referenceDate, startDay: 1)
        let inside = period.startDate.addingTimeInterval(3600)
        let entries = [
            TestEntry(amount: 10, type: .expense, date: period.startDate),
            TestEntry(amount: 20, type: .expense, date: inside),
            TestEntry(amount: 30, type: .expense, date: period.endDate), // exclusive
        ]
        let filtered = FinancialCalculator.entries(in: period, from: entries)
        XCTAssertEqual(filtered.count, 2)
        XCTAssertEqual(FinancialCalculator.expenses(filtered), 30)
    }

    func testEntriesInDateInterval() {
        let start = referenceDate
        let end = referenceDate.addingTimeInterval(86_400)
        let entries = [
            TestEntry(amount: 10, type: .expense, date: start.addingTimeInterval(100)),
            TestEntry(amount: 20, type: .expense, date: end.addingTimeInterval(100)),
        ]
        let filtered = FinancialCalculator.entries(in: DateInterval(start: start, end: end), from: entries)
        XCTAssertEqual(filtered.count, 1)
    }

    // MARK: - Category breakdown

    func testSpendingByCategoryGroupsAndSorts() {
        let entries = [
            TestCategorizedEntry(amount: 30, type: .expense, date: referenceDate, categoryName: "Food"),
            TestCategorizedEntry(amount: 70, type: .expense, date: referenceDate, categoryName: "Rent"),
            TestCategorizedEntry(amount: 20, type: .expense, date: referenceDate, categoryName: "Food"),
            TestCategorizedEntry(amount: 999, type: .income, date: referenceDate, categoryName: "Salary"),
        ]
        let result = FinancialCalculator.spendingByCategory(entries)
        XCTAssertEqual(result.map(\.categoryName), ["Rent", "Food"])
        XCTAssertEqual(result.first?.amount, 70)
        XCTAssertEqual(result[1].amount, 50)
    }

    func testSpendingByCategoryUsesUncategorizedBucket() {
        let entries = [
            TestCategorizedEntry(amount: 15, type: .expense, date: referenceDate, categoryName: nil),
        ]
        let result = FinancialCalculator.spendingByCategory(entries)
        XCTAssertEqual(result.first?.categoryName, "Uncategorized")
        XCTAssertEqual(result.first?.amount, 15)
    }

    // MARK: - Daily spending

    func testDailySpendingAggregatesByDay() {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: referenceDate)
        let entries = [
            TestEntry(amount: 10, type: .expense, date: day.addingTimeInterval(3600)),
            TestEntry(amount: 5, type: .expense, date: day.addingTimeInterval(7200)),
            TestEntry(amount: 7, type: .expense, date: day.addingTimeInterval(86_400 + 60)),
            TestEntry(amount: 100, type: .income, date: day), // ignored
        ]
        let result = FinancialCalculator.dailySpending(entries, calendar: calendar)
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].amount, 15)
        XCTAssertEqual(result[1].amount, 7)
        XCTAssertEqual(result[0].day, day)
    }

    // MARK: - Monthly totals

    func testMonthlyTotalsPerPeriod() {
        let periodA = MonthPeriod(referenceDate: referenceDate, startDay: 1)
        let periodB = MonthPeriod.previous(periodA)
        let entries = [
            TestEntry(amount: 100, type: .income, date: periodA.startDate),
            TestEntry(amount: 40, type: .expense, date: periodA.startDate),
            TestEntry(amount: 10, type: .expense, date: periodB.startDate),
        ]
        let totals = FinancialCalculator.monthlyTotals(entries, periods: [periodA, periodB])
        XCTAssertEqual(totals.count, 2)
        XCTAssertEqual(totals[0].income, 100)
        XCTAssertEqual(totals[0].expenses, 40)
        XCTAssertEqual(totals[0].net, 60)
        XCTAssertEqual(totals[1].income, 0)
        XCTAssertEqual(totals[1].expenses, 10)
        XCTAssertEqual(totals[1].net, -10)
    }
}