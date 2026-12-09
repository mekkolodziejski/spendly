import Foundation
import SwiftData

enum PersistenceError: Error, LocalizedError {
    case containerFailure(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .containerFailure(let error):
            "Could not open the local database: \(error.localizedDescription)"
        }
    }
}

enum ModelContainerFactory {
    /// Bump when the schema changes and provide a migration plan.
    static let schemaVersion = 1

    static func makeSchema() -> Schema {
        Schema([Transaction.self, Category.self, Budget.self])
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = makeSchema()
        let configuration = ModelConfiguration(
            "Spendly",
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            throw PersistenceError.containerFailure(underlying: error)
        }
    }
}