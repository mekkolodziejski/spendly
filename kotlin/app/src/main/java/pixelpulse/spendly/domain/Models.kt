package pixelpulse.spendly.domain

import java.time.LocalDate

/** Transaction kind. Income counts positively, expenses negatively. */
enum class TransactionType(val title: String) {
    INCOME("Income"),
    EXPENSE("Expense");

    val isCredit: Boolean get() = this == INCOME

    companion object {
        fun fromName(name: String?): TransactionType? =
            entries.firstOrNull { it.name == name }
    }
}

/**
 * Minimal monetary record consumed by the financial calculation layer.
 * Keeps domain calculations independent from persistence types.
 */
interface MonetaryEntry {
    val amountCents: Long
    val type: TransactionType
    val date: LocalDate

    /** Positive for income, negative for expenses. */
    val signedCents: Long
        get() = if (type.isCredit) amountCents else -amountCents
}

interface CategorizedEntry : MonetaryEntry {
    val categoryName: String?
}

/** Lightweight entry for tests and calculations. */
data class SimpleEntry(
    override val amountCents: Long,
    override val type: TransactionType,
    override val date: LocalDate,
    override val categoryName: String? = null,
) : CategorizedEntry
