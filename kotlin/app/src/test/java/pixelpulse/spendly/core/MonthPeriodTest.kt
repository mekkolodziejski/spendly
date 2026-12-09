package pixelpulse.spendly.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class MonthPeriodTest {
    @Test
    fun `calendar month when start day is 1`() {
        val period = MonthPeriod(LocalDate.of(2026, 12, 10))
        assertEquals(LocalDate.of(2026, 12, 1), period.startDate)
        assertEquals(LocalDate.of(2027, 1, 1), period.endDate)
        assertTrue(period.contains(LocalDate.of(2026, 12, 31)))
        assertFalse(period.contains(LocalDate.of(2027, 1, 1)))
    }

    @Test
    fun `custom start day shifts the window`() {
        val period = MonthPeriod(LocalDate.of(2026, 12, 10), startDay = 25)
        assertEquals(LocalDate.of(2026, 11, 25), period.startDate)
        assertEquals(LocalDate.of(2026, 12, 25), period.endDate)
        assertTrue(period.contains(LocalDate.of(2026, 12, 10)))
    }

    @Test
    fun `reference before start day belongs to previous period`() {
        val period = MonthPeriod(LocalDate.of(2026, 12, 20), startDay = 25)
        assertEquals(LocalDate.of(2026, 11, 25), period.startDate)
    }

    @Test
    fun `previous returns the period before`() {
        val period = MonthPeriod(LocalDate.of(2026, 12, 10))
        val previous = MonthPeriod.previous(period)
        assertEquals(LocalDate.of(2026, 11, 1), previous.startDate)
    }

    @Test
    fun `series returns consecutive periods oldest first`() {
        val series = MonthPeriod.series(LocalDate.of(2026, 12, 10), 3)
        assertEquals(3, series.size)
        assertEquals(LocalDate.of(2026, 10, 1), series.first().startDate)
        assertEquals(LocalDate.of(2026, 12, 1), series.last().startDate)
    }

    @Test
    fun `rejects invalid start day`() {
        org.junit.Assert.assertThrows(IllegalArgumentException::class.java) {
            MonthPeriod(LocalDate.now(), startDay = 0)
        }
        org.junit.Assert.assertThrows(IllegalArgumentException::class.java) {
            MonthPeriod(LocalDate.now(), startDay = 29)
        }
    }
}
