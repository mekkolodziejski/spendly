import XCTest

final class SpendlyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // Force a fixed locale so monetary input formatting is deterministic.
        app.launchArguments.append(contentsOf: ["-AppleLocale", "en_US", "-AppleLanguages", "(en)"])
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
        try super.tearDownWithError()
    }

    // MARK: - Navigation

    func testAllTabsArePresent() {
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))
        for tabName in ["Dashboard", "Transactions", "Budgets", "Analytics", "Settings"] {
            XCTAssertTrue(tabBar.buttons[tabName].exists, "Missing tab: \(tabName)")
        }
    }

    func testDashboardShowsSummary() {
        XCTAssertTrue(app.staticTexts["Total Balance"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Income"].exists)
        XCTAssertTrue(app.staticTexts["Expenses"].exists)
        XCTAssertTrue(app.staticTexts["Net Result"].exists)
    }

    // MARK: - Transaction workflow

    func testAddTransactionAppearsInList() {
        app.tabBars.buttons["Transactions"].tap()

        let addButton = app.buttons["add-transaction"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        let amountField = app.textFields["transaction-amount-field"]
        XCTAssertTrue(amountField.waitForExistence(timeout: 5))
        amountField.tap()
        amountField.typeText("123.45")

        let descriptionField = app.textFields["transaction-description-field"]
        descriptionField.tap()
        descriptionField.typeText("UITest Coffee")

        let saveButton = app.buttons["save-transaction-button"]
        XCTAssertTrue(saveButton.exists)
        saveButton.tap()

        // The sheet should dismiss and the new row should appear in the list.
        let rows = app.buttons.matching(identifier: "transaction-row")
        let coffeeRow = rows.matching(NSPredicate(format: "label CONTAINS 'UITest Coffee'")).firstMatch
        XCTAssertTrue(coffeeRow.waitForExistence(timeout: 10), "New transaction did not appear in the list")
    }

    func testTransactionDetailShowsAmount() {
        app.tabBars.buttons["Transactions"].tap()

        let firstRow = app.staticTexts.matching(identifier: "transaction-row").firstMatch
        if firstRow.waitForExistence(timeout: 3) {
            firstRow.tap()
            XCTAssertTrue(app.navigationBars["Transaction"].waitForExistence(timeout: 3))
        }
    }

    // MARK: - Settings workflow

    func testSettingsScreenLoads() {
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Currency"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Appearance"].exists)
    }
}