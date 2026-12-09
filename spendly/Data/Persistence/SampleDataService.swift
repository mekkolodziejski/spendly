import Foundation
import SwiftData

/// Provides default categories and demonstration data.
enum SampleDataService {
    static let hasSeededKey = "spendly.sampleDataSeeded"

    // MARK: - Seeding

    /// Seeds demonstration data on first launch, only when the database is empty.
    static func seedIfNeeded(context: ModelContext, currencyCode: String = "USD", defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: hasSeededKey) else { return }
        let existingCategories = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        let existingTransactions = (try? context.fetch(FetchDescriptor<Transaction>())) ?? []
        guard existingCategories.isEmpty && existingTransactions.isEmpty else {
            defaults.set(true, forKey: hasSeededKey)
            return
        }
        seed(context: context, currencyCode: currencyCode)
        defaults.set(true, forKey: hasSeededKey)
    }

    static func seed(context: ModelContext, currencyCode: String) {
        let categories = defaultCategories()
        for category in categories {
            context.insert(category)
        }
        let byName = Dictionary(categories.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })

        for transaction in sampleTransactions(categories: byName, currencyCode: currencyCode) {
            context.insert(transaction)
        }

        if let groceries = byName["Groceries"] {
            context.insert(Budget(monthlyLimit: 600, category: groceries))
        }
        if let restaurants = byName["Restaurants"] {
            context.insert(Budget(monthlyLimit: 300, category: restaurants))
        }
        if let transport = byName["Transport"] {
            context.insert(Budget(monthlyLimit: 250, category: transport))
        }
        context.insert(Budget(monthlyLimit: 3_000))
        try? context.save()
    }

    /// Removes transactions, budgets and custom categories, then reseeds.
    static func resetDemoData(context: ModelContext, currencyCode: String) {
        let transactions = (try? context.fetch(FetchDescriptor<Transaction>())) ?? []
        for transaction in transactions {
            context.delete(transaction)
        }
        let budgets = (try? context.fetch(FetchDescriptor<Budget>())) ?? []
        for budget in budgets {
            context.delete(budget)
        }
        let customCategories = (try? context.fetch(
            FetchDescriptor<Category>(predicate: #Predicate { !$0.isSystem })
        )) ?? []
        for category in customCategories {
            context.delete(category)
        }
        try? context.save()
        seed(context: context, currencyCode: currencyCode)
    }

    // MARK: - Default categories

    static func defaultCategories() -> [Category] {
        [
            Category(name: "Groceries", symbolName: "cart.fill", colorHex: "#34C759", type: .expense, isSystem: true),
            Category(name: "Restaurants", symbolName: "fork.knife", colorHex: "#FF9500", type: .expense, isSystem: true),
            Category(name: "Transport", symbolName: "car.fill", colorHex: "#0A84FF", type: .expense, isSystem: true),
            Category(name: "Housing", symbolName: "house.fill", colorHex: "#BF5AF2", type: .expense, isSystem: true),
            Category(name: "Utilities", symbolName: "bolt.fill", colorHex: "#FFD60A", type: .expense, isSystem: true),
            Category(name: "Entertainment", symbolName: "gamecontroller.fill", colorHex: "#FF375F", type: .expense, isSystem: true),
            Category(name: "Health", symbolName: "cross.case.fill", colorHex: "#FF453A", type: .expense, isSystem: true),
            Category(name: "Shopping", symbolName: "bag.fill", colorHex: "#5E5CE6", type: .expense, isSystem: true),
            Category(name: "Other", symbolName: "square.grid.2x2.fill", colorHex: "#98989D", type: .expense, isSystem: true),
            Category(name: "Salary", symbolName: "banknote.fill", colorHex: "#30D158", type: .income, isSystem: true),
            Category(name: "Freelance", symbolName: "laptopcomputer", colorHex: "#64D2FF", type: .income, isSystem: true),
            Category(name: "Investments", symbolName: "chart.line.uptrend.xyaxis", colorHex: "#0A84FF", type: .income, isSystem: true),
            Category(name: "Other Income", symbolName: "plus.circle.fill", colorHex: "#98989D", type: .income, isSystem: true),
        ]
    }

    // MARK: - Sample transactions

    /// Four months of deterministic demonstration activity relative to `today`.
    static func sampleTransactions(
        categories: [String: Category],
        currencyCode: String,
        today: Date = Date.now,
        calendar: Calendar = .current
    ) -> [Transaction] {
        var result: [Transaction] = []
        var random = SeededRandom(seed: 42)

        func category(_ name: String) -> Category? { categories[name] }

        func add(
            _ name: String,
            type: TransactionType,
            day: Int,
            monthOffset: Int,
            amountRange: ClosedRange<Int>,
            description: String,
            notes: String? = nil
        ) {
            guard let category = category(name) else { return }
            guard let date = date(in: today, day: day, monthOffset: monthOffset, calendar: calendar),
                  date <= today else { return }
            let amount = Decimal(random.int(in: amountRange))
            result.append(
                Transaction(
                    amount: amount,
                    type: type,
                    currencyCode: currencyCode,
                    description: description,
                    date: date,
                    notes: notes,
                    category: category
                )
            )
        }

        for monthOffset in 0...3 {
            add("Salary", type: .income, day: 1, monthOffset: monthOffset, amountRange: 5_100...5_300, description: "Monthly salary")
            if monthOffset % 2 == 0 {
                add("Freelance", type: .income, day: 14, monthOffset: monthOffset, amountRange: 600...1_100, description: "Freelance project")
            }
            if monthOffset == 1 {
                add("Investments", type: .income, day: 20, monthOffset: monthOffset, amountRange: 120...340, description: "Dividend payout")
            }

            add("Housing", type: .expense, day: 1, monthOffset: monthOffset, amountRange: 1_200...1_200, description: "Rent")
            add("Utilities", type: .expense, day: 5, monthOffset: monthOffset, amountRange: 120...190, description: "Electricity & water")

            for day in [3, 9, 16, 23, 28] {
                add("Groceries", type: .expense, day: day, monthOffset: monthOffset, amountRange: 35...130, description: "Grocery run")
            }
            for day in [5, 12, 19, 26] {
                add("Restaurants", type: .expense, day: day, monthOffset: monthOffset, amountRange: 15...80, description: "Eating out")
            }
            for day in [2, 8, 15, 21, 27] {
                add("Transport", type: .expense, day: day, monthOffset: monthOffset, amountRange: 4...38, description: "Transit & fuel")
            }
            for day in [7, 20] {
                add("Entertainment", type: .expense, day: day, monthOffset: monthOffset, amountRange: 12...48, description: "Movies & games")
            }
            for day in [11, 24] {
                add("Shopping", type: .expense, day: day, monthOffset: monthOffset, amountRange: 25...160, description: "Shopping")
            }
            if monthOffset % 2 == 1 {
                add("Health", type: .expense, day: 17, monthOffset: monthOffset, amountRange: 40...95, description: "Pharmacy", notes: "Repeat prescription")
            }
        }

        return result.sorted { $0.date < $1.date }
    }

    private static func date(in today: Date, day: Int, monthOffset: Int, calendar: Calendar) -> Date? {
        guard let monthAnchor = calendar.date(byAdding: .month, value: -monthOffset, to: today) else { return nil }
        var components = calendar.dateComponents([.year, .month], from: monthAnchor)
        let daysInMonth = calendar.range(of: .day, in: .month, for: monthAnchor)?.count ?? 28
        components.day = min(day, daysInMonth)
        components.hour = 12
        return calendar.date(from: components)
    }
}

/// Small deterministic pseudo-random generator (LCG) for reproducible sample data.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state
    }

    mutating func int(in range: ClosedRange<Int>) -> Int {
        guard range.lowerBound < range.upperBound else { return range.lowerBound }
        let span = UInt64(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(next() % span)
    }
}