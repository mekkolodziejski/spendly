package pixelpulse.spendly.core

import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

/**
 * A month window defined by a reference date and a configurable start day.
 *
 * With `startDay == 1` the period matches a calendar month. With e.g.
 * `startDay == 25`, the period containing December 10, 2026 runs from
 * November 25 to December 25 (end exclusive).
 */
data class MonthPeriod(
    val referenceDate: LocalDate,
    val startDay: Int = 1,
) {
    init {
        require(startDay in MIN_START_DAY..MAX_START_DAY) {
            "startDay must be between $MIN_START_DAY and $MAX_START_DAY"
        }
    }

    companion object {
        const val MIN_START_DAY = 1
        const val MAX_START_DAY = 28

        /** The period immediately before [period]. */
        fun previous(period: MonthPeriod): MonthPeriod =
            MonthPeriod(period.startDate.minusDays(1), period.startDay)

        /**
         * `count` consecutive periods ending with the period containing
         * [endingAt], oldest first.
         */
        fun series(endingAt: LocalDate, count: Int, startDay: Int = 1): List<MonthPeriod> {
            val periods = mutableListOf<MonthPeriod>()
            var current = MonthPeriod(endingAt, startDay)
            repeat(count.coerceIn(0, 120)) {
                periods.add(current)
                current = previous(current)
            }
            return periods.reversed()
        }
    }

    /** First day of the period (inclusive). */
    val startDate: LocalDate
        get() {
            val candidate = referenceDate.withDayOfMonth(startDay)
            return if (referenceDate.isBefore(candidate)) {
                candidate.minusMonths(1)
            } else {
                candidate
            }
        }

    /** First day after the period (exclusive). */
    val endDate: LocalDate
        get() = startDate.plusMonths(1)

    fun contains(date: LocalDate): Boolean =
        !date.isBefore(startDate) && date.isBefore(endDate)

    val title: String
        get() = if (startDay == 1) {
            referenceDate.format(MONTH_YEAR)
        } else {
            val lastDay = endDate.minusDays(1)
            "${startDate.format(SHORT_DAY)} – ${lastDay.format(SHORT_DAY)}"
        }

    private val MONTH_YEAR: DateTimeFormatter =
        DateTimeFormatter.ofPattern("MMMM yyyy", Locale.US)
    private val SHORT_DAY: DateTimeFormatter =
        DateTimeFormatter.ofPattern("d MMM", Locale.US)
}
