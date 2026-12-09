import Foundation
import SwiftData

struct SwiftDataTransactionRepository: TransactionRepositoryProtocol {
    let context: ModelContext

    func fetchAll() throws -> [Transaction] {
        try context.fetch(FetchDescriptor<Transaction>())
    }

    func fetch(in interval: DateInterval) throws -> [Transaction] {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.date >= interval.start && $0.date < interval.end }
        )
        return try context.fetch(descriptor)
    }

    func save(_ transaction: Transaction) throws {
        context.insert(transaction)
        try context.save()
    }

    func delete(_ transaction: Transaction) throws {
        context.delete(transaction)
        try context.save()
    }

    func deleteAll() throws {
        let transactions = try context.fetch(FetchDescriptor<Transaction>())
        for transaction in transactions {
            context.delete(transaction)
        }
        try context.save()
    }
}

struct SwiftDataCategoryRepository: CategoryRepositoryProtocol {
    let context: ModelContext

    func fetchAll() throws -> [Category] {
        try context.fetch(FetchDescriptor<Category>())
    }

    func save(_ category: Category) throws {
        context.insert(category)
        try context.save()
    }

    func delete(_ category: Category) throws {
        let budgets = try context.fetch(FetchDescriptor<Budget>())
        for budget in budgets where budget.category?.id == category.id {
            context.delete(budget)
        }
        context.delete(category)
        try context.save()
    }

    func deleteNonSystem() throws {
        let categories: [Category] = try context.fetch(
            FetchDescriptor<Category>(predicate: #Predicate { !$0.isSystem })
        )
        for category in categories {
            try delete(category)
        }
    }
}

struct SwiftDataBudgetRepository: BudgetRepositoryProtocol {
    let context: ModelContext

    func fetchAll() throws -> [Budget] {
        try context.fetch(FetchDescriptor<Budget>())
    }

    func overallBudget() throws -> Budget? {
        try fetchAll().first { $0.category == nil }
    }

    func save(_ budget: Budget) throws {
        context.insert(budget)
        try context.save()
    }

    func delete(_ budget: Budget) throws {
        context.delete(budget)
        try context.save()
    }

    func deleteAll() throws {
        try context.delete(model: Budget.self)
        try context.save()
    }
}