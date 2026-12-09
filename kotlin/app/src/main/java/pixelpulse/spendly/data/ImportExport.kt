package pixelpulse.spendly.data

import org.json.JSONArray
import org.json.JSONObject
import pixelpulse.spendly.core.Money

data class ParsedBackup(
    val categories: List<Category>,
    val transactions: List<Transaction>,
    val budgets: List<Budget>,
    val warnings: List<String>,
)

/** Builds and validates the JSON backup format used by export/import. */
object ImportExport {
    const val FORMAT_VERSION = 1

    fun exportFrom(data: AppData): JSONObject = JSONObject().apply {
        put("format", "spendly.backup")
        put("version", FORMAT_VERSION)
        put("exportedAt", java.time.Instant.now().toString())
        put("categories", JSONArray(data.categories.map { it.toJson() }))
        put("transactions", JSONArray(data.transactions.map { it.toJson() }))
        put("budgets", JSONArray(data.budgets.map { it.toJson() }))
    }

    /**
     * Validates a decoded backup document. Returns null when the document is
     * not a Spendly backup, otherwise the parsed collections plus warnings
     * for skipped invalid entries.
     */
    fun parse(document: JSONObject): ParsedBackup? {
        if (document.optString("format") != "spendly.backup") return null
        val version = document.optInt("version", -1)
        if (version !in 1..FORMAT_VERSION) return null

        val warnings = mutableListOf<String>()
        val categories = mutableListOf<Category>()
        val transactions = mutableListOf<Transaction>()
        val budgets = mutableListOf<Budget>()

        fun <T> collect(key: String, decode: (JSONObject) -> T?, into: MutableList<T>) {
            val array = document.optJSONArray(key) ?: return
            for (i in 0 until array.length()) {
                val element = array.optJSONObject(i) ?: continue
                val decoded = decode(element)
                if (decoded != null) {
                    into.add(decoded)
                } else {
                    warnings.add("Skipped an invalid entry.")
                }
            }
        }

        collect("categories", Category::fromJson, categories)
        collect("transactions", Transaction::fromJson, transactions)
        collect("budgets", Budget::fromJson, budgets)

        return ParsedBackup(categories, transactions, budgets, warnings)
    }
}

/** Exports transactions as CSV with RFC 4180 escaping. */
object CSVExporter {
    const val HEADER = "Date,Type,Amount,Currency,Description,Category,Notes"

    fun export(transactions: List<Transaction>, categories: List<Category>): String {
        val lines = mutableListOf(HEADER)
        val sorted = transactions.sortedBy { it.date }
        for (transaction in sorted) {
            val fields = listOf(
                transaction.date.toString(),
                transaction.type.name,
                Money.decimalStringFromCents(transaction.amountCents),
                transaction.currencyCode,
                transaction.description,
                categories.firstOrNull { it.id == transaction.categoryId }?.name ?: "",
                transaction.notes ?: "",
            )
            lines.add(fields.joinToString(",") { escape(it) })
        }
        return lines.joinToString("\n")
    }

    /** Fields containing commas, quotes or newlines are quoted. */
    fun escape(field: String): String {
        if (field.any { it == ',' || it == '"' || it == '\n' || it == '\r' }) {
            return "\"" + field.replace("\"", "\"\"") + "\""
        }
        return field
    }
}
