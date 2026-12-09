package pixelpulse.spendly.data

import org.json.JSONObject
import pixelpulse.spendly.core.Money
import pixelpulse.spendly.domain.CategorizedEntry
import pixelpulse.spendly.domain.TransactionType
import java.time.LocalDate
import java.util.UUID

/** Reads a string field, treating missing values and JSON null as absent. */
internal fun JSONObject.stringField(key: String): String? {
    val value = opt(key)
    if (value == null || value == JSONObject.NULL) return null
    return value.toString().takeIf { it.isNotEmpty() }
}

/** A transaction category. System categories ship with the app. */
data class Category(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val iconName: String,
    val colorHex: String,
    val type: TransactionType,
    val isSystem: Boolean = false,
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("name", name)
        put("symbolName", iconName)
        put("colorHex", colorHex)
        put("type", type.name)
        put("isSystem", isSystem)
    }

    companion object {
        fun fromJson(json: JSONObject): Category? {
            val id = json.stringField("id") ?: return null
            val name = json.stringField("name") ?: return null
            val type = TransactionType.fromName(json.stringField("type")) ?: return null
            return Category(
                id = id,
                name = name,
                iconName = json.stringField("symbolName") ?: "circle",
                colorHex = json.stringField("colorHex") ?: "#0A84FF",
                type = type,
                isSystem = json.optBoolean("isSystem"),
            )
        }
    }
}

/**
 * A single income or expense. Amount is always stored as positive cents;
 * the sign is derived from [type].
 */
data class Transaction(
    val id: String = UUID.randomUUID().toString(),
    override val amountCents: Long,
    override val type: TransactionType,
    val currencyCode: String,
    val description: String,
    override val date: LocalDate,
    val notes: String? = null,
    val categoryId: String? = null,
    val createdAt: LocalDate = date,
) : CategorizedEntry {

    override val signedCents: Long
        get() = if (type.isCredit) amountCents else -amountCents

    override val categoryName: String? get() = null

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("amount", Money.decimalStringFromCents(amountCents))
        put("type", type.name)
        put("currencyCode", currencyCode)
        put("description", description)
        put("date", date.toString())
        put("notes", notes ?: JSONObject.NULL)
        put("categoryID", categoryId ?: JSONObject.NULL)
        put("createdAt", createdAt.toString())
    }

    companion object {
        fun fromJson(json: JSONObject): Transaction? {
            val amount = Money.centsFromDecimalString(json.optString("amount")) ?: return null
            val type = TransactionType.fromName(json.optString("type")) ?: return null
            val id = json.stringField("id") ?: return null
            val description = json.stringField("description") ?: return null
            val date = runCatching { LocalDate.parse(json.optString("date")) }.getOrNull() ?: return null
            val currency = json.stringField("currencyCode") ?: return null
            return Transaction(
                id = id,
                amountCents = amount,
                type = type,
                currencyCode = currency,
                description = description,
                date = date,
                notes = json.stringField("notes"),
                categoryId = json.stringField("categoryID"),
                createdAt = runCatching { LocalDate.parse(json.optString("createdAt")) }.getOrNull() ?: date,
            )
        }
    }
}

/**
 * A monthly spending budget. A `null` [categoryId] means the budget applies
 * to total monthly spending; otherwise it is category-specific.
 */
data class Budget(
    val id: String = UUID.randomUUID().toString(),
    val monthlyLimitCents: Long,
    val categoryId: String? = null,
) {
    val isOverall: Boolean get() = categoryId == null

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("monthlyLimit", Money.decimalStringFromCents(monthlyLimitCents))
        put("categoryID", categoryId ?: JSONObject.NULL)
    }

    companion object {
        fun fromJson(json: JSONObject): Budget? {
            val id = json.stringField("id") ?: return null
            val limit = Money.centsFromDecimalString(json.optString("monthlyLimit")) ?: return null
            return Budget(
                id = id,
                monthlyLimitCents = limit,
                categoryId = json.stringField("categoryID"),
            )
        }
    }
}
