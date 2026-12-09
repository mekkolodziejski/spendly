package pixelpulse.spendly.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import pixelpulse.spendly.core.MonthPeriod
import java.time.LocalDate

class FinancialCalculatorTest {
    private val january = MonthPeriod(LocalDate.of(2026, 1, 15))

    private fun entry(cents: Long, type: TransactionType, day: Int = 10) =
        SimpleEntry(cents, type, LocalDate.of(2026, 1, day))

    @Test
    fun `total balance sums signed amounts`() {
        val entries = listOf(
            entry(500_00, TransactionType.INCOME),
            entry(200_00, TransactionType.EXPENSE),
        )
        assertEquals(300_00L, FinancialCalculator.totalBalance(entries))
    }

    @Test
    fun `income and expenses are separated`() {
        val entries = listOf(
            entry(100_00, TransactionType.INCOME),
            entry(30_00, TransactionType.EXPENSE),
            entry(20_00, TransactionType.EXPENSE),
        )
        assertEquals(100_00L, FinancialCalculator.income(entries))
        assertEquals(50_00L, FinancialCalculator.expenses(entries))
        assertEquals(50_00L, FinancialCalculator.net(entries))
    }

    @Test
    fun `period filter uses half-open interval`() {
        val entries = listOf(
            entry(10_00, TransactionType.EXPENSE, day = 1),
            entry(20_00, TransactionType.EXPENSE, day = 31),
            SimpleEntry(30_00, TransactionType.EXPENSE, LocalDate.of(2026, 2, 1)),
        )
        val inPeriod = FinancialCalculator.entriesInPeriod(january, entries)
        assertEquals(2, inPeriod.size)
    }

    @Test
    fun `spending by category sorts descending`() {
        val entries = listOf(
            SimpleEntry(30_00, TransactionType.EXPENSE, LocalDate.of(2026, 1, 5), "Food"),
            SimpleEntry(70_00, TransactionType.EXPENSE, LocalDate.of(2026, 1, 6), "Rent"),
            SimpleEntry(99_00, TransactionType.INCOME, LocalDate.of(2026, 1, 7), "Salary"),
        )
        val result = FinancialCalculator.spendingByCategory(entries)
        assertEquals(listOf("Rent", "Food"), result.map { it.categoryName })
        assertEquals(70_00L, result[0].amountCents)
    }

    @Test
    fun `daily spending aggregates per day`() {
        val entries = listOf(
            entry(10_00, TransactionType.EXPENSE, day = 5),
            entry(20_00, TransactionType.EXPENSE, day = 5),
            entry(30_00, TransactionType.EXPENSE, day = 6),
        )
        val result = FinancialCalculator.dailySpending(entries)
        assertEquals(2, result.size)
        assertEquals(30_00L, result[0].amountCents)
        assertEquals(LocalDate.of(2026, 1, 5), result[0].day)
    }

    @Test
    fun `monthly totals map to periods in order`() {
        val periods = MonthPeriod.series(LocalDate.of(2026, 1, 15), 2)
        val entries = listOf(entry(100_00, TransactionType.INCOME))
        val totals = FinancialCalculator.monthlyTotals(entries, periods)
        assertEquals(2, totals.size)
        assertEquals(100_00L, totals[1].incomeCents)
        assertEquals(0L, totals[0].incomeCents)
        assertTrue(totals[1].period.contains(LocalDate.of(2026, 1, 15)))
    }
}

class BudgetCalculatorTest {
    @Test
    fun `progress computes remaining and fraction`() {
        val progress = BudgetCalculator.progress(25_00, 100_00)
        assertEquals(75_00L, progress.remainingCents)
        assertEquals(25.0, progress.percentage, 0.001)
        assertEquals(0.25, progress.fraction, 0.001)
        org.junit.Assert.assertFalse(progress.isExceeded)
    }

    @Test
    fun `over budget flags exceeded and clamps fraction`() {
        val progress = BudgetCalculator.progress(150_00, 100_00)
        org.junit.Assert.assertTrue(progress.isExceeded)
        assertEquals(-50_00L, progress.remainingCents)
        assertEquals(1.0, progress.fraction, 0.001)
        assertEquals(150.0, progress.percentage, 0.001)
    }

    @Test
    fun `zero limit avoids division by zero`() {
        val progress = BudgetCalculator.progress(0, 0)
        assertEquals(0.0, progress.percentage, 0.001)
        assertEquals(0.0, progress.fraction, 0.001)
    }
}
