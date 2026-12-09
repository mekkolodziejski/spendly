import XCTest
@testable import spendly

@MainActor
final class TransactionValidationTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_767_225_600)

    private func validate(
        amount: String = "10.00",
        description: String = "Coffee",
        hasCategory: Bool = true,
        date: Date = Date(timeIntervalSince1970: 1_767_225_600),
        locale: Locale = Locale(identifier: "en_US")
    ) -> TransactionValidationError? {
        do {
            try TransactionValidator.validate(
                amountText: amount,
                description: description,
                hasCategory: hasCategory,
                date: date,
                locale: locale
            )
            return nil
        } catch let error as TransactionValidationError {
            return error
        } catch {
            return nil
        }
    }

    func testValidInputPasses() {
        XCTAssertNil(validate())
    }

    func testMissingAmount() {
        XCTAssertEqual(validate(amount: ""), .missingAmount)
        XCTAssertEqual(validate(amount: "   "), .missingAmount)
    }

    func testInvalidAmount() {
        XCTAssertEqual(validate(amount: "abc"), .invalidAmount)
        XCTAssertEqual(validate(amount: "12.34.56"), .invalidAmount)
        XCTAssertEqual(validate(amount: "-5"), .invalidAmount)
        XCTAssertEqual(validate(amount: "0"), .invalidAmount)
        XCTAssertEqual(validate(amount: "0.00"), .invalidAmount)
    }

    func testAmountOutOfRange() {
        let huge = String(repeating: "9", count: 15)
        XCTAssertEqual(validate(amount: huge), .amountOutOfRange)
    }

    func testEmptyDescription() {
        XCTAssertEqual(validate(description: ""), .emptyDescription)
        XCTAssertEqual(validate(description: "   \n "), .emptyDescription)
    }

    func testMissingCategory() {
        XCTAssertEqual(validate(hasCategory: false), .missingCategory)
    }

    // MARK: - Amount parsing

    func testParseUSFormat() {
        let locale = Locale(identifier: "en_US")
        XCTAssertEqual(AmountParser.parse("1,234.56", locale: locale), Decimal(string: "1234.56"))
        XCTAssertEqual(AmountParser.parse("1234.56", locale: locale), Decimal(string: "1234.56"))
        XCTAssertEqual(AmountParser.parse("0.1", locale: locale), Decimal(string: "0.1"))
    }

    func testParseGermanFormat() {
        let locale = Locale(identifier: "de_DE")
        XCTAssertEqual(AmountParser.parse("1.234,56", locale: locale), Decimal(string: "1234.56"))
        XCTAssertEqual(AmountParser.parse("0,1", locale: locale), Decimal(string: "0.1"))
    }

    func testParseRejectsGarbage() {
        let locale = Locale(identifier: "en_US")
        XCTAssertNil(AmountParser.parse("", locale: locale))
        XCTAssertNil(AmountParser.parse("abc", locale: locale))
        XCTAssertNil(AmountParser.parse("12.34.56", locale: locale))
    }

    func testParseNegativeValueIsParsedButRejectedByValidator() {
        let locale = Locale(identifier: "en_US")
        XCTAssertEqual(AmountParser.parse("-5", locale: locale), -5)
        XCTAssertEqual(validate(amount: "-5"), .invalidAmount)
    }
}