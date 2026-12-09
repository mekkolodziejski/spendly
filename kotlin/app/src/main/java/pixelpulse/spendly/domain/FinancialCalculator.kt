package pixelpulse.spendly.domain

import pixelpulse.spendly.core.MonthPeriod
import java.time.LocalDate

data class CategorySpending(val categoryName: String, val amountCents: Long)

data class DailySpending(val day: LocalDate, val amountCents: Long)

data class MonthlyTotals(
    val period: MonthPeriod,
    val incomeCents: Long,
    val expensesCents: Long,
) {
    val netCents: Long get() = incomeCents - expensesCents
}

/**
 * Pure financial calculations on integer cents.
 * Income counts positively, expenses negatively; no floating point involved.
 */
object FinancialCalculator {

    fun totalBalance(entries: Iterable<MonetaryEntry>): Long =
        entries.sumOf { it.signedCents }

    fun income(entries: Iterable<MonetaryEntry>): Long =
        entries.filter { it.type.isCredit }.sumOf { it.amountCents }

    fun expenses(entries: Iterable<MonetaryEntry>): Long =
        entries.filter { !it.type.isCredit }.sumOf { it.amountCents }

    fun net(entries: Iterable<MonetaryEntry>): Long = income(entries) - expenses(entries)

    fun entriesInPeriod(period: MonthPeriod, entries: Iterable<MonetaryEntry>): List<MonetaryEntry> =
        entries.filter { period.contains(it.date) }

    fun entriesInInterval(start: LocalDate, end: LocalDate, entries: Iterable<MonetaryEntry>): List<MonetaryEntry> =
        entries.filter { !it.date.isBefore(start) && it.date.isBefore(end) }

    /** Expense totals grouped by category, sorted by amount descending. */
    fun spendingByCategory(entries: Iterable<CategorizedEntry>): List<CategorySpending> {
        val totals = HashMap<String, Long>()
        for (entry in entries) {
            if (!entry.type.isCredit) {
                totals[entry.categoryName ?: "Uncategorized"] =
                    (totals[entry.categoryName ?: "Uncategorized"] ?: 0) + entry.amountCents
            }
        }
        return totals.entries
            .map { CategorySpending(it.key, it.value) }
            .sortedByDescending { it.amountCents }
    }

    /** Expense totals aggregated per calendar day, sorted chronologically. */
    fun dailySpending(entries: Iterable<MonetaryEntry>): List<DailySpending> {
        val totals = HashMap<LocalDate, Long>()
        for (entry in entries) {
            if (!entry.type.isCredit) {
                totals[entry.date] = (totals[entry.date] ?: 0) + entry.amountCents
            }
        }
        return totals.entries
            .sortedBy { it.key }
            .map { DailySpending(it.key, it.value) }
    }

    /** Totals for each of the given periods, in the order provided. */
    fun monthlyTotals(entries: List<MonetaryEntry>, periods: List<MonthPeriod>): List<MonthlyTotals> =
        periods.map { period ->
            val inPeriod = entriesInPeriod(period, entries)
            MonthlyTotals(period, income(inPeriod), expenses(inPeriod))
        }
}
