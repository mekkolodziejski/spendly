import XCTest
import SwiftData
@testable import spendly

@MainActor
final class ImportExportTests: XCTestCase {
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

    private func makeTransaction(
        id: UUID = UUID(),
        amount: Decimal = 12.34,
        type: TransactionType = .expense,
        description: String = "Coffee",
        category: spendly.Category? = nil
    ) -> Transaction {
        Transaction(
            id: id,
            amount: amount,
            type: type,
            currencyCode: "USD",
            description: description,
            date: Date(timeIntervalSince1970: 1_767_225_600),
            category: category
        )
    }

    // MARK: - CSV

    func testCSVEscaping() {
        XCTAssertEqual(CSVExporter.escape("plain"), "plain")
        XCTAssertEqual(CSVExporter.escape("with,comma"), "\"with,comma\"")
        XCTAssertEqual(CSVExporter.escape("with\"quote"), "\"with\"\"quote\"")
        XCTAssertEqual(CSVExporter.escape("with\nnewline"), "\"with\nnewline\"")
    }

    func testCSVExportStructure() {
        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        let transactions = [
            makeTransaction(description: "Lunch, fast", category: category),
            makeTransaction(amount: 100, type: .income, description: "Salary"),
        ]
        let csv = CSVExporter.export(transactions)
        let lines = csv.components(separatedBy: "\n")
        XCTAssertEqual(lines.count, 3)
        XCTAssertEqual(lines[0], CSVExporter.header)
        XCTAssertTrue(lines[1].contains("\"Lunch, fast\""))
        XCTAssertTrue(lines[1].contains("Food"))
        XCTAssertTrue(lines[2].contains("Salary"))
        XCTAssertTrue(lines[1].contains("12.34"))
    }

    // MARK: - JSON backup

    func testBackupRoundTrip() throws {
        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        context.insert(category)
        context.insert(makeTransaction(category: category))
        context.insert(Budget(monthlyLimit: 500, category: category))
        try context.save()

        let data = try JSONBackupService.export(context: context)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(SpendlyBackup.self, from: data)

        XCTAssertEqual(decoded.format, SpendlyBackup.formatIdentifier)
        XCTAssertEqual(decoded.version, SpendlyBackup.currentVersion)
        XCTAssertEqual(decoded.categories.count, 1)
        XCTAssertEqual(decoded.transactions.count, 1)
        XCTAssertEqual(decoded.budgets.count, 1)
        XCTAssertEqual(decoded.transactions[0].amount, "12.34")
        XCTAssertEqual(decoded.transactions[0].categoryName, "Food")
    }

    func testImportValidBackup() throws {
        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        context.insert(category)
        context.insert(makeTransaction(category: category))
        context.insert(Budget(monthlyLimit: 500))
        try context.save()

        let data = try JSONBackupService.export(context: context)

        // Import into a fresh container.
        let freshContainer = try ModelContainerFactory.makeContainer(inMemory: true)
        let freshContext = freshContainer.mainContext
        let report = try JSONBackupService.importBackup(data: data, into: freshContext)

        XCTAssertEqual(report.importedCategories, 1)
        XCTAssertEqual(report.importedTransactions, 1)
        XCTAssertEqual(report.importedBudgets, 1)
        XCTAssertEqual(report.errors.isEmpty, true)

        let transactions = try freshContext.fetch(FetchDescriptor<Transaction>())
        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(transactions[0].category?.name, "Food")
        XCTAssertEqual(transactions[0].amount, Decimal(string: "12.34"))
    }

    func testImportSkipsDuplicates() throws {
        context.insert(makeTransaction())
        try context.save()

        let data = try JSONBackupService.export(context: context)
        let report = try JSONBackupService.importBackup(data: data, into: context)

        XCTAssertEqual(report.importedTransactions, 0)
        XCTAssertEqual(report.skippedDuplicates, 1)

        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        XCTAssertEqual(transactions.count, 1)
    }

    func testImportReportsInvalidRecordsWithoutFailing() throws {
        let category = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        context.insert(category)
        try context.save()

        let backup = SpendlyBackup(
            format: SpendlyBackup.formatIdentifier,
            version: SpendlyBackup.currentVersion,
            exportedAt: Date.now,
            categories: [],
            transactions: [
                TransactionRecord(
                    id: UUID(), amount: "-10", type: .expense, currencyCode: "USD",
                    description: "Negative", date: Date.now, notes: nil,
                    categoryID: nil, categoryName: nil, createdAt: Date.now
                ),
                TransactionRecord(
                    id: UUID(), amount: "   ", type: .expense, currencyCode: "USD",
                    description: "Blank amount", date: Date.now, notes: nil,
                    categoryID: nil, categoryName: nil, createdAt: Date.now
                ),
                TransactionRecord(
                    id: UUID(), amount: "10", type: .expense, currencyCode: "USD",
                    description: "   ", date: Date.now, notes: nil,
                    categoryID: nil, categoryName: nil, createdAt: Date.now
                ),
                TransactionRecord(
                    id: UUID(), amount: "25.50", type: .expense, currencyCode: "USD",
                    description: "Valid", date: Date.now, notes: nil,
                    categoryID: UUID(), categoryName: "Missing Category", createdAt: Date.now
                ),
            ],
            budgets: [
                BudgetRecord(id: UUID(), monthlyLimit: "0", categoryID: nil),
                BudgetRecord(id: UUID(), monthlyLimit: "100", categoryID: nil),
            ]
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)

        let report = try JSONBackupService.importBackup(data: data, into: context)

        XCTAssertEqual(report.importedTransactions, 1) // only "Valid"
        XCTAssertEqual(report.importedBudgets, 1) // zero limit rejected
        // 3 invalid transactions + 1 missing category + 1 invalid budget limit.
        XCTAssertEqual(report.errors.count, 5)

        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        XCTAssertEqual(transactions.count, 1)
        XCTAssertEqual(transactions[0].descriptionText, "Valid")
        XCTAssertNil(transactions[0].category)
    }

    func testImportMatchesCategoryByNameFallback() throws {
        // Existing category with a different id than the backup record.
        let existing = spendly.Category(name: "Food", symbolName: "fork.knife", colorHex: "#FFFFFF", type: .expense)
        context.insert(existing)
        try context.save()

        let backup = SpendlyBackup(
            format: SpendlyBackup.formatIdentifier,
            version: SpendlyBackup.currentVersion,
            exportedAt: Date.now,
            categories: [],
            transactions: [
                TransactionRecord(
                    id: UUID(), amount: "10", type: .expense, currencyCode: "USD",
                    description: "Lunch", date: Date.now, notes: nil,
                    categoryID: UUID(), categoryName: "food", createdAt: Date.now
                ),
            ],
            budgets: []
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)

        let report = try JSONBackupService.importBackup(data: data, into: context)
        XCTAssertEqual(report.importedTransactions, 1)

        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        XCTAssertEqual(transactions[0].category?.id, existing.id)
    }

    func testImportGarbageThrows() {
        let garbage = Data("not json at all".utf8)
        XCTAssertThrowsError(try JSONBackupService.importBackup(data: garbage, into: context)) { error in
            XCTAssertEqual(error as? BackupError, .unreadableData)
        }
    }

    func testImportUnsupportedFormatThrows() throws {
        let backup = SpendlyBackup(
            format: "other.app.backup",
            version: 1,
            exportedAt: Date.now,
            categories: [],
            transactions: [],
            budgets: []
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)
        XCTAssertThrowsError(try JSONBackupService.importBackup(data: data, into: context)) { error in
            XCTAssertEqual(error as? BackupError, .unsupportedFormat("other.app.backup"))
        }
    }

    func testImportUnsupportedVersionThrows() throws {
        let backup = SpendlyBackup(
            format: SpendlyBackup.formatIdentifier,
            version: SpendlyBackup.currentVersion + 1,
            exportedAt: Date.now,
            categories: [],
            transactions: [],
            budgets: []
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(backup)
        XCTAssertThrowsError(try JSONBackupService.importBackup(data: data, into: context)) { error in
            XCTAssertEqual(error as? BackupError, .unsupportedVersion(SpendlyBackup.currentVersion + 1))
        }
    }
}