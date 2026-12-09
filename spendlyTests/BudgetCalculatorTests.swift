import XCTest
@testable import spendly

@MainActor
final class BudgetCalculatorTests: XCTestCase {
    func testProgressWithinBudget() {
        let progress = BudgetCalculator.progress(spent: 50, limit: 100)
        XCTAssertEqual(progress.percentage, 50)
        XCTAssertEqual(progress.remaining, 50)
        XCTAssertFalse(progress.isExceeded)
        XCTAssertEqual(progress.fraction, 0.5, accuracy: 0.0001)
    }

    func testProgressExceededBudget() {
        let progress = BudgetCalculator.progress(spent: 150, limit: 100)
        XCTAssertTrue(progress.isExceeded)
        XCTAssertEqual(progress.remaining, -50)
        XCTAssertEqual(progress.percentage, 150)
        // Fraction is clamped for progress bars.
        XCTAssertEqual(progress.fraction, 1.0, accuracy: 0.0001)
    }

    func testZeroLimit() {
        let progress = BudgetCalculator.progress(spent: 0, limit: 0)
        XCTAssertEqual(progress.percentage, 0)
        XCTAssertFalse(progress.isExceeded)
        XCTAssertEqual(progress.fraction, 0)

        let spentWithZeroLimit = BudgetCalculator.progress(spent: 10, limit: 0)
        XCTAssertTrue(spentWithZeroLimit.isExceeded)
        XCTAssertEqual(spentWithZeroLimit.fraction, 1.0)
    }

    func testNegativeValuesAreClamped() {
        let progress = BudgetCalculator.progress(spent: -20, limit: -5)
        XCTAssertEqual(progress.spent, 0)
        XCTAssertEqual(progress.limit, 0)
    }

    func testDecimalPrecisionInPercentage() {
        let progress = BudgetCalculator.progress(
            spent: Decimal(string: "33.33")!,
            limit: Decimal(string: "100")!
        )
        XCTAssertEqual(progress.percentage, Decimal(string: "3333")! / 100)
    }

    func testExactDivision() {
        let progress = BudgetCalculator.progress(spent: Decimal(string: "0.3")!, limit: Decimal(string: "0.6")!)
        XCTAssertEqual(progress.percentage, 50)
        XCTAssertFalse(progress.isExceeded)
    }
}