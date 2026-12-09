import Foundation
import SwiftData

enum BackupError: Error, LocalizedError, Equatable {
    case unreadableData
    case unsupportedFormat(String)
    case unsupportedVersion(Int)

    var errorDescription: String? {
        switch self {
        case .unreadableData:
            "The selected file is not a valid Spendly backup."
        case .unsupportedFormat(let format):
            "Unsupported backup format \"\(format)\". Expected a Spendly JSON backup."
        case .unsupportedVersion(let version):
            "Backup version \(version) is not supported by this app version."
        }
    }
}

// MARK: - Document format

struct SpendlyBackup: Codable {
    static let formatIdentifier = "spendly.backup"
    static let currentVersion = 1

    var format: String
    var version: Int
    var exportedAt: Date
    var categories: [CategoryRecord]
    var transactions: [TransactionRecord]
    var budgets: [BudgetRecord]
}

struct CategoryRecord: Codable, Equatable {
    var id: UUID
    var name: String
    var symbolName: String
    var colorHex: String
    var type: TransactionType
    var isSystem: Bool
}

struct TransactionRecord: Codable, Equatable {
    var id: UUID
    /// Decimal string to preserve exact monetary precision.
    var amount: String
    var type: TransactionType
    var currencyCode: String
    var description: String
    var date: Date
    var notes: String?
    var categoryID: UUID?
    /// Fallback matching key when the category id is unknown on import.
    var categoryName: String?
    var createdAt: Date
}

struct BudgetRecord: Codable, Equatable {
    var id: UUID
    var monthlyLimit: String
    var categoryID: UUID?
}

// MARK: - Service

enum JSONBackupService {
    struct ImportReport: Equatable {
        var importedCategories = 0
        var importedTransactions = 0
        var importedBudgets = 0
        var skippedDuplicates = 0
        var errors: [String] = []

        var summary: String {
            var parts = ["\(importedTransactions) transactions",
                         "\(importedCategories) categories",
                         "\(importedBudgets) budgets"]
            if skippedDuplicates > 0 {
                parts.append("\(skippedDuplicates) duplicates skipped")
            }
            var text = "Imported: " + parts.joined(separator: ", ") + "."
            if !errors.isEmpty {
                text += " \(errors.count) record(s) had issues."
            }
            return text
        }
    }

    // MARK: Export

    static func export(context: ModelContext) throws -> Data {
        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        let categories = try context.fetch(FetchDescriptor<Category>())
        let budgets = try context.fetch(FetchDescriptor<Budget>())

        let backup = SpendlyBackup(
            format: SpendlyBackup.formatIdentifier,
            version: SpendlyBackup.currentVersion,
            exportedAt: Date.now,
            categories: categories.map {
                CategoryRecord(
                    id: $0.id,
                    name: $0.name,
                    symbolName: $0.symbolName,
                    colorHex: $0.colorHex,
                    type: $0.type,
                    isSystem: $0.isSystem
                )
            },
            transactions: transactions.map {
                TransactionRecord(
                    id: $0.id,
                    amount: ($0.amount as NSDecimalNumber).stringValue,
                    type: $0.type,
                    currencyCode: $0.currencyCode,
                    description: $0.descriptionText,
                    date: $0.date,
                    notes: $0.notes,
                    categoryID: $0.category?.id,
                    categoryName: $0.category?.name,
                    createdAt: $0.createdAt
                )
            },
            budgets: budgets.map {
                BudgetRecord(
                    id: $0.id,
                    monthlyLimit: ($0.monthlyLimit as NSDecimalNumber).stringValue,
                    categoryID: $0.category?.id
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(backup)
    }

    // MARK: Import

    /// Imports a backup document. Invalid records are reported individually
    /// instead of failing the whole import; existing ids are treated as duplicates.
    static func importBackup(data: Data, into context: ModelContext) throws -> ImportReport {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let backup: SpendlyBackup
        do {
            backup = try decoder.decode(SpendlyBackup.self, from: data)
        } catch {
            throw BackupError.unreadableData
        }
        guard backup.format == SpendlyBackup.formatIdentifier else {
            throw BackupError.unsupportedFormat(backup.format)
        }
        guard backup.version <= SpendlyBackup.currentVersion else {
            throw BackupError.unsupportedVersion(backup.version)
        }

        var report = ImportReport()

        let existingCategories = try context.fetch(FetchDescriptor<Category>())
        var existingCategoryIDs = Set(existingCategories.map(\.id))
        var categoriesByID = Dictionary(existingCategories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var categoriesByName = Dictionary(
            grouping: existingCategories,
            by: { "\($0.name.lowercased())|\($0.type.rawValue)" }
        )

        for record in backup.categories {
            guard !existingCategoryIDs.contains(record.id) else {
                report.skippedDuplicates += 1
                continue
            }
            let category = Category(
                id: record.id,
                name: record.name,
                symbolName: record.symbolName,
                colorHex: record.colorHex,
                type: record.type,
                isSystem: record.isSystem
            )
            context.insert(category)
            categoriesByID[record.id] = category
            categoriesByName["\(record.name.lowercased())|\(record.type.rawValue)", default: []].append(category)
            existingCategoryIDs.insert(record.id)
            report.importedCategories += 1
        }

        let existingTransactions = try context.fetch(FetchDescriptor<Transaction>())
        var existingTransactionIDs = Set(existingTransactions.map(\.id))

        for record in backup.transactions {
            guard let amount = Decimal(string: record.amount), amount > 0 else {
                report.errors.append("Transaction \"\(record.description)\": invalid amount.")
                continue
            }
            guard !record.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                report.errors.append("Transaction skipped: empty description.")
                continue
            }
            guard !existingTransactionIDs.contains(record.id) else {
                report.skippedDuplicates += 1
                continue
            }

            var category: Category?
            if let id = record.categoryID, let match = categoriesByID[id] {
                category = match
            } else if let name = record.categoryName,
                      let match = categoriesByName["\(name.lowercased())|\(record.type.rawValue)"]?.first {
                category = match
            } else if record.categoryID != nil || record.categoryName != nil {
                report.errors.append("Transaction \"\(record.description)\": category not found; imported without category.")
            }

            let transaction = Transaction(
                id: record.id,
                amount: amount,
                type: record.type,
                currencyCode: record.currencyCode,
                description: record.description,
                date: record.date,
                notes: record.notes,
                category: category,
                createdAt: record.createdAt
            )
            context.insert(transaction)
            existingTransactionIDs.insert(record.id)
            report.importedTransactions += 1
        }

        let existingBudgetIDs = Set(try context.fetch(FetchDescriptor<Budget>()).map(\.id))
        for record in backup.budgets {
            guard let limit = Decimal(string: record.monthlyLimit), limit > 0 else {
                report.errors.append("Budget skipped: invalid monthly limit.")
                continue
            }
            guard !existingBudgetIDs.contains(record.id) else {
                report.skippedDuplicates += 1
                continue
            }
            let category = record.categoryID.flatMap { categoriesByID[$0] }
            context.insert(Budget(id: record.id, monthlyLimit: limit, category: category))
            report.importedBudgets += 1
        }

        try context.save()
        return report
    }
}