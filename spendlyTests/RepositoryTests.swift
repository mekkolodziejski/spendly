import XCTest
import SwiftData
@testable import spendly

@MainActor
final class RepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        try super.setUpWithError()
        container = try ModelContainerFactory.makeContainer(inMemory: true)
        context = container.mainContext
    }

    override func tearDownWithError() throws {
        container = nil
        context = nil
        try super.tearDownWithError()
    }

    private func makeTransaction(amount: Decimal = 10, date: Date = Date()) -> Transaction {
        Transaction(
            amount: amount,
            type: .expense,
            currencyCode: "USD",
            description: "Test",
            date: date
        )
    }

    // MARK: - Transactions

    func testSaveFetchDeleteTransaction() throws {
        let repository = SwiftDataTransactionRepository(context: context)
        let transaction = makeTransaction(amount: 42.5)

        try repository.save(transaction)
        var fetched = try repository.fetchAll()
        XCTAssertEqual(fetched.count, 1)
        XCTAssertEqual(fetched[0].amount, 42.5)

        try repository.delete(transaction)
        fetched = try repository.fetchAll()
        XCTAssertTrue(fetched.isEmpty)
    }

    func testFetchInInterval() throws {
        let repository = SwiftDataTransactionRepository(context: context)
        let now = Date()
        try repository.save(makeTransaction(date: now.addingTimeInterval(-3600)))
        try repository.save(makeTransaction(date: now))
        try repository.save(makeTransaction(date: now.addingTimeInterval(3600)))

        let interval = DateInterval(start: now.addingTimeInterval(-1800), end: now.addingTimeInterval(1800))
        let result = try repository.fetch(in: interval)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[0].date, now)
    }

    func testDeleteAllTransactions() throws {
        let repository = SwiftDataTransactionRepository(context: context)
        try repository.save(makeTransaction())
        try repository.save(makeTransaction())
        try repository.deleteAll()
        XCTAssertTrue(try repository.fetchAll().isEmpty)
    }

    // MARK: - Categories

    func testSaveAndFetchCategories() throws {
        let repository = SwiftDataCategoryRepository(context: context)
        try repository.save(spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense))
        try repository.save(spendly.Category(name: "Salary", symbolName: "banknote.fill", colorHex: "#00FF00", type: .income))

        let categories = try repository.fetchAll()
        XCTAssertEqual(categories.count, 2)
    }

    func testDeleteCategoryNullifiesTransactionAndRemovesBudgets() throws {
        let categoryRepository = SwiftDataCategoryRepository(context: context)
        let transactionRepository = SwiftDataTransactionRepository(context: context)
        let budgetRepository = SwiftDataBudgetRepository(context: context)

        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        try categoryRepository.save(category)

        let transaction = makeTransaction()
        transaction.category = category
        try transactionRepository.save(transaction)

        try budgetRepository.save(Budget(monthlyLimit: 100, category: category))

        try categoryRepository.delete(category)

        let transactions = try transactionRepository.fetchAll()
        XCTAssertEqual(transactions.count, 1)
        XCTAssertNil(transactions[0].category)

        let budgets = try budgetRepository.fetchAll()
        XCTAssertTrue(budgets.isEmpty)

        let categories = try categoryRepository.fetchAll()
        XCTAssertTrue(categories.isEmpty)
    }

    func testDeleteNonSystemKeepsSystemCategories() throws {
        let repository = SwiftDataCategoryRepository(context: context)
        try repository.save(spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense, isSystem: true))
        try repository.save(spendly.Category(name: "Pets", symbolName: "pawprint.fill", colorHex: "#FFFFFF", type: .expense, isSystem: false))

        try repository.deleteNonSystem()

        let categories = try repository.fetchAll()
        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(categories[0].name, "Food")
    }

    // MARK: - Budgets

    func testOverallBudgetLookup() throws {
        let repository = SwiftDataBudgetRepository(context: context)
        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        context.insert(category)
        try repository.save(Budget(monthlyLimit: 100, category: category))

        XCTAssertNil(try repository.overallBudget())

        try repository.save(Budget(monthlyLimit: 1_000))
        let overall = try repository.overallBudget()
        XCTAssertEqual(overall?.monthlyLimit, 1_000)
    }

    func testDeleteAllBudgets() throws {
        let repository = SwiftDataBudgetRepository(context: context)
        try repository.save(Budget(monthlyLimit: 100))
        try repository.deleteAll()
        XCTAssertTrue(try repository.fetchAll().isEmpty)
    }

    // MARK: - Sample data

    func testSampleDataSeedsAndResets() throws {
        let currencyCode = "USD"
        SampleDataService.seed(context: context, currencyCode: currencyCode)

        let categories = try context.fetch(FetchDescriptor<spendly.Category>())
        XCTAssertFalse(categories.isEmpty)
        XCTAssertTrue(categories.contains { $0.isSystem })

        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        XCTAssertFalse(transactions.isEmpty)

        let budgets = try context.fetch(FetchDescriptor<Budget>())
        XCTAssertFalse(budgets.isEmpty)

        // Add a custom category and transaction, then reset.
        context.insert(spendly.Category(name: "Custom", symbolName: "star.fill", colorHex: "#123456", type: .expense))
        context.insert(makeTransaction())
        try context.save()

        SampleDataService.resetDemoData(context: context, currencyCode: currencyCode)

        let categoriesAfterReset = try context.fetch(FetchDescriptor<spendly.Category>())
        XCTAssertFalse(categoriesAfterReset.contains { $0.name == "Custom" })

        let seededTransactions = try context.fetch(FetchDescriptor<Transaction>())
        XCTAssertFalse(seededTransactions.isEmpty)
        XCTAssertTrue(seededTransactions.allSatisfy { $0.currencyCode == currencyCode })
    }

    func testSeedIfNeededDoesNotDuplicate() throws {
        let defaults = UserDefaults(suiteName: "spendly.tests.\(UUID().uuidString)")!
        SampleDataService.seedIfNeeded(context: context, currencyCode: "USD", defaults: defaults)
        let firstCount = try context.fetch(FetchDescriptor<Transaction>()).count

        SampleDataService.seedIfNeeded(context: context, currencyCode: "USD", defaults: defaults)
        let secondCount = try context.fetch(FetchDescriptor<Transaction>()).count

        XCTAssertEqual(firstCount, secondCount)
        XCTAssertGreaterThan(firstCount, 0)
    }
}