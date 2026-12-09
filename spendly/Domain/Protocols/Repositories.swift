import Foundation

protocol TransactionRepositoryProtocol {
    func fetchAll() throws -> [Transaction]
    func fetch(in interval: DateInterval) throws -> [Transaction]
    func save(_ transaction: Transaction) throws
    func delete(_ transaction: Transaction) throws
    func deleteAll() throws
}

protocol CategoryRepositoryProtocol {
    func fetchAll() throws -> [Category]
    func save(_ category: Category) throws
    /// Deletes the category and any budgets attached to it.
    /// Transactions survive but lose their category reference.
    func delete(_ category: Category) throws
    func deleteNonSystem() throws
}

protocol BudgetRepositoryProtocol {
    func fetchAll() throws -> [Budget]
    func overallBudget() throws -> Budget?
    func save(_ budget: Budget) throws
    func delete(_ budget: Budget) throws
    func deleteAll() throws
}