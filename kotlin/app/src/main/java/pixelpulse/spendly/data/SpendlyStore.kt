package pixelpulse.spendly.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import org.json.JSONArray
import org.json.JSONObject
import pixelpulse.spendly.core.MonthPeriod
import pixelpulse.spendly.domain.TransactionType
import java.time.LocalDate

data class AppSettings(
    val currencyCode: String = "USD",
    val appearance: Appearance = Appearance.SYSTEM,
    val monthStartDay: Int = 1,
) {
    enum class Appearance { SYSTEM, LIGHT, DARK }

    fun toJson(): JSONObject = JSONObject().apply {
        put("currencyCode", currencyCode)
        put("appearance", appearance.name)
        put("monthStartDay", monthStartDay)
    }

    companion object {
        fun fromJson(json: JSONObject?): AppSettings {
            if (json == null) return AppSettings()
            val appearance = runCatching {
                Appearance.valueOf(json.optString("appearance", "SYSTEM"))
            }.getOrDefault(Appearance.SYSTEM)
            return AppSettings(
                currencyCode = json.optString("currencyCode", "USD"),
                appearance = appearance,
                monthStartDay = json.optInt("monthStartDay", 1)
                    .coerceIn(MonthPeriod.MIN_START_DAY, MonthPeriod.MAX_START_DAY),
            )
        }
    }
}

/** Immutable snapshot of everything the app displays. */
data class AppData(
    val transactions: List<Transaction> = emptyList(),
    val categories: List<Category> = emptyList(),
    val budgets: List<Budget> = emptyList(),
    val settings: AppSettings = AppSettings(),
)

enum class CategoryDeletionResult { DELETED, SYSTEM_PROTECTED, IN_USE }

/**
 * Single source of truth for app data. Holds categories, transactions,
 * budgets and settings; persists to JSON after every mutation.
 */
class SpendlyStore(private val persistence: StorePersistence) {

    private val _data = MutableStateFlow(AppData())
    val data: StateFlow<AppData> = _data.asStateFlow()

    private var sampleDataSeeded = false

    init {
        load()
    }

    private fun load() {
        val document = persistence.read()
        if (document != null) {
            _data.value = decode(document)
            sampleDataSeeded = document.optBoolean("sampleDataSeeded")
        }
        val current = _data.value
        if (!sampleDataSeeded && current.categories.isEmpty() && current.transactions.isEmpty()) {
            seedInto(current)
            sampleDataSeeded = true
            persist()
        }
    }

    private fun decode(document: JSONObject): AppData {
        fun <T> list(key: String, decode: (JSONObject) -> T?): List<T> {
            val array = document.optJSONArray(key) ?: return emptyList()
            val result = mutableListOf<T>()
            for (i in 0 until array.length()) {
                val element = array.optJSONObject(i) ?: continue
                decode(element)?.let { result.add(it) }
            }
            return result
        }
        return AppData(
            transactions = list("transactions", Transaction::fromJson),
            categories = list("categories", Category::fromJson),
            budgets = list("budgets", Budget::fromJson),
            settings = AppSettings.fromJson(document.optJSONObject("settings")),
        )
    }

    private fun seedInto(data: AppData) {
        val categories = data.categories.toMutableList()
        categories.addAll(SampleDataService.defaultCategories())
        val byName = categories.associateBy { it.name }
        val transactions = data.transactions.toMutableList()
        transactions.addAll(
            SampleDataService.sampleTransactions(
                byName = byName,
                currencyCode = data.settings.currencyCode,
                today = LocalDate.now(),
            )
        )
        val budgets = data.budgets.toMutableList()
        byName["Groceries"]?.let { budgets.add(Budget(monthlyLimitCents = 60_000, categoryId = it.id)) }
        byName["Restaurants"]?.let { budgets.add(Budget(monthlyLimitCents = 30_000, categoryId = it.id)) }
        byName["Transport"]?.let { budgets.add(Budget(monthlyLimitCents = 25_000, categoryId = it.id)) }
        budgets.add(Budget(monthlyLimitCents = 300_000))
        _data.value = data.copy(
            categories = categories,
            transactions = transactions,
            budgets = budgets,
        )
    }

    private fun persist() {
        val data = _data.value
        val document = JSONObject().apply {
            put("version", 1)
            put("sampleDataSeeded", sampleDataSeeded)
            put("settings", data.settings.toJson())
            put("categories", JSONArray(data.categories.map { it.toJson() }))
            put("transactions", JSONArray(data.transactions.map { it.toJson() }))
            put("budgets", JSONArray(data.budgets.map { it.toJson() }))
        }
        persistence.write(document)
    }

    private fun mutate(block: (AppData) -> AppData) {
        _data.value = block(_data.value)
        persist()
    }

    // MARK: - Reads

    fun categoryById(id: String?): Category? =
        id?.let { key -> _data.value.categories.firstOrNull { it.id == key } }

    fun transactionsInPeriod(period: MonthPeriod): List<Transaction> =
        _data.value.transactions.filter { period.contains(it.date) }

    val overallBudget: Budget?
        get() = _data.value.budgets.firstOrNull { it.isOverall }

    val categoryBudgets: List<Budget>
        get() = _data.value.budgets.filter { !it.isOverall }

    // MARK: - Transactions

    fun addTransaction(transaction: Transaction) =
        mutate { it.copy(transactions = it.transactions + transaction) }

    fun updateTransaction(updated: Transaction) =
        mutate { data ->
            data.copy(
                transactions = data.transactions.map {
                    if (it.id == updated.id) updated else it
                }
            )
        }

    fun deleteTransaction(id: String) =
        mutate { it.copy(transactions = it.transactions.filterNot { t -> t.id == id }) }

    // MARK: - Categories

    fun addCategory(category: Category) =
        mutate { it.copy(categories = it.categories + category) }

    fun updateCategory(updated: Category) =
        mutate { data ->
            data.copy(
                categories = data.categories.map {
                    if (it.id == updated.id) updated else it
                }
            )
        }

    /** Deletes a custom category that is not referenced by transactions. */
    fun deleteCategory(id: String): CategoryDeletionResult {
        val category = categoryById(id) ?: return CategoryDeletionResult.DELETED
        if (category.isSystem) return CategoryDeletionResult.SYSTEM_PROTECTED
        if (_data.value.transactions.any { it.categoryId == id }) {
            return CategoryDeletionResult.IN_USE
        }
        mutate { data ->
            data.copy(
                categories = data.categories.filterNot { it.id == id },
                budgets = data.budgets.filterNot { it.categoryId == id },
            )
        }
        return CategoryDeletionResult.DELETED
    }

    // MARK: - Budgets

    fun addBudget(budget: Budget) =
        mutate { it.copy(budgets = it.budgets + budget) }

    fun updateBudget(updated: Budget) =
        mutate { data ->
            data.copy(
                budgets = data.budgets.map {
                    if (it.id == updated.id) updated else it
                }
            )
        }

    fun deleteBudget(id: String) =
        mutate { it.copy(budgets = it.budgets.filterNot { b -> b.id == id }) }

    // MARK: - Settings

    fun setCurrencyCode(code: String) {
        if (_data.value.settings.currencyCode == code) return
        mutate { it.copy(settings = it.settings.copy(currencyCode = code)) }
    }

    fun setAppearance(appearance: AppSettings.Appearance) {
        if (_data.value.settings.appearance == appearance) return
        mutate { it.copy(settings = it.settings.copy(appearance = appearance)) }
    }

    fun setMonthStartDay(day: Int) {
        val clamped = day.coerceIn(MonthPeriod.MIN_START_DAY, MonthPeriod.MAX_START_DAY)
        if (_data.value.settings.monthStartDay == clamped) return
        mutate { it.copy(settings = it.settings.copy(monthStartDay = clamped)) }
    }

    // MARK: - Import / export / reset

    fun exportBackup(): JSONObject =
        ImportExport.exportFrom(_data.value)

    /** Merges a parsed backup, skipping entries whose ids already exist. */
    fun importBackup(parsed: ParsedBackup): ImportSummary {
        val existingCategories = _data.value.categories.map { it.id }.toSet()
        val existingTransactions = _data.value.transactions.map { it.id }.toSet()
        val existingBudgets = _data.value.budgets.map { it.id }.toSet()

        var addedCategories = 0
        var addedTransactions = 0
        var addedBudgets = 0

        mutate { data ->
            val categories = data.categories.toMutableList()
            for (category in parsed.categories) {
                if (category.id !in existingCategories) {
                    categories.add(category)
                    addedCategories++
                }
            }
            val transactions = data.transactions.toMutableList()
            for (transaction in parsed.transactions) {
                if (transaction.id !in existingTransactions) {
                    transactions.add(transaction)
                    addedTransactions++
                }
            }
            val budgets = data.budgets.toMutableList()
            for (budget in parsed.budgets) {
                if (budget.id !in existingBudgets) {
                    budgets.add(budget)
                    addedBudgets++
                }
            }
            data.copy(
                categories = categories,
                transactions = transactions,
                budgets = budgets,
            )
        }
        return ImportSummary(addedTransactions, addedCategories, addedBudgets, parsed.warnings.size)
    }

    /** Removes transactions, budgets and custom categories, then reseeds. */
    fun resetDemoData() {
        mutate { data ->
            val categories = data.categories.filter { it.isSystem }.toMutableList()
            val byName = categories.associateBy { it.name }
            data.copy(
                categories = categories,
                transactions = SampleDataService.sampleTransactions(
                    byName = byName,
                    currencyCode = data.settings.currencyCode,
                    today = LocalDate.now(),
                ),
                budgets = mutableListOf<Budget>().also { budgets ->
                    byName["Groceries"]?.let { budgets.add(Budget(monthlyLimitCents = 60_000, categoryId = it.id)) }
                    byName["Restaurants"]?.let { budgets.add(Budget(monthlyLimitCents = 30_000, categoryId = it.id)) }
                    byName["Transport"]?.let { budgets.add(Budget(monthlyLimitCents = 25_000, categoryId = it.id)) }
                    budgets.add(Budget(monthlyLimitCents = 300_000))
                },
            )
        }
        sampleDataSeeded = true
        persist()
    }
}

data class ImportSummary(
    val transactions: Int,
    val categories: Int,
    val budgets: Int,
    val skipped: Int,
)
