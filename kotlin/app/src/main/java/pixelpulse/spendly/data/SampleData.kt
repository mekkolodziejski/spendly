package pixelpulse.spendly.data

import pixelpulse.spendly.domain.TransactionType
import java.time.LocalDate

/** Small deterministic pseudo-random generator (LCG) for sample data. */
class SeededRandom(seed: Long) {
    private var state = seed

    fun next(): Long {
        state = (state * 6364136223846793005L + 1442695040888963407L) and Long.MAX_VALUE
        return state
    }

    fun intInRange(lower: Int, upper: Int): Int {
        if (lower >= upper) return lower
        val span = (upper - lower + 1).toLong()
        return (lower + next() % span).toInt()
    }
}

/** Provides default categories and demonstration data. */
object SampleDataService {

    fun defaultCategories(): List<Category> = listOf(
        Category(name = "Groceries", iconName = "groceries", colorHex = "#34C759", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Restaurants", iconName = "restaurant", colorHex = "#FF9500", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Transport", iconName = "transport", colorHex = "#0A84FF", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Housing", iconName = "housing", colorHex = "#BF5AF2", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Utilities", iconName = "utilities", colorHex = "#FFD60A", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Entertainment", iconName = "entertainment", colorHex = "#FF375F", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Health", iconName = "health", colorHex = "#FF453A", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Shopping", iconName = "shopping", colorHex = "#5E5CE6", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Other", iconName = "other", colorHex = "#98989D", type = TransactionType.EXPENSE, isSystem = true),
        Category(name = "Salary", iconName = "salary", colorHex = "#30D158", type = TransactionType.INCOME, isSystem = true),
        Category(name = "Freelance", iconName = "freelance", colorHex = "#64D2FF", type = TransactionType.INCOME, isSystem = true),
        Category(name = "Investments", iconName = "investments", colorHex = "#0A84FF", type = TransactionType.INCOME, isSystem = true),
        Category(name = "Other Income", iconName = "otherIncome", colorHex = "#98989D", type = TransactionType.INCOME, isSystem = true),
    )

    /** Seeds four months of deterministic demonstration activity. */
    fun sampleTransactions(
        byName: Map<String, Category>,
        currencyCode: String,
        today: LocalDate,
    ): List<Transaction> {
        val result = mutableListOf<Transaction>()
        val random = SeededRandom(42)

        fun add(
            name: String,
            type: TransactionType,
            day: Int,
            monthOffset: Int,
            amountLower: Int,
            amountUpper: Int,
            description: String,
            notes: String? = null,
        ) {
            val category = byName[name] ?: return
            val anchor = today.withDayOfMonth(1).minusMonths(monthOffset.toLong())
            val daysInMonth = anchor.lengthOfMonth()
            val date = anchor.withDayOfMonth(day.coerceIn(1, daysInMonth))
            if (date.isAfter(today)) return
            val cents = random.intInRange(amountLower, amountUpper) * 100L
            result.add(
                Transaction(
                    amountCents = cents,
                    type = type,
                    currencyCode = currencyCode,
                    description = description,
                    date = date,
                    notes = notes,
                    categoryId = category.id,
                )
            )
        }

        for (monthOffset in 0..3) {
            add("Salary", TransactionType.INCOME, 1, monthOffset, 5100, 5300, "Monthly salary")
            if (monthOffset % 2 == 0) {
                add("Freelance", TransactionType.INCOME, 14, monthOffset, 600, 1100, "Freelance project")
            }
            if (monthOffset == 1) {
                add("Investments", TransactionType.INCOME, 20, monthOffset, 120, 340, "Dividend payout")
            }

            add("Housing", TransactionType.EXPENSE, 1, monthOffset, 1200, 1200, "Rent")
            add("Utilities", TransactionType.EXPENSE, 5, monthOffset, 120, 190, "Electricity & water")

            for (day in listOf(3, 9, 16, 23, 28)) {
                add("Groceries", TransactionType.EXPENSE, day, monthOffset, 35, 130, "Grocery run")
            }
            for (day in listOf(5, 12, 19, 26)) {
                add("Restaurants", TransactionType.EXPENSE, day, monthOffset, 15, 80, "Eating out")
            }
            for (day in listOf(2, 8, 15, 21, 27)) {
                add("Transport", TransactionType.EXPENSE, day, monthOffset, 4, 38, "Transit & fuel")
            }
            for (day in listOf(7, 20)) {
                add("Entertainment", TransactionType.EXPENSE, day, monthOffset, 12, 48, "Movies & games")
            }
            for (day in listOf(11, 24)) {
                add("Shopping", TransactionType.EXPENSE, day, monthOffset, 25, 160, "Shopping")
            }
            if (monthOffset % 2 == 1) {
                add("Health", TransactionType.EXPENSE, 17, monthOffset, 40, 95, "Pharmacy", notes = "Repeat prescription")
            }
        }

        return result.sortedBy { it.date }
    }
}
