package pixelpulse.spendly.domain

/** Progress of spending against a monthly budget limit (integer cents). */
data class BudgetProgress(
    val spentCents: Long,
    val limitCents: Long,
) {
    val remainingCents: Long get() = limitCents - spentCents
    val isExceeded: Boolean get() = spentCents > limitCents

    /** Percentage of the limit spent. May exceed 100 when over budget. */
    val percentage: Double
        get() = if (limitCents <= 0) 0.0 else spentCents.toDouble() / limitCents * 100

    /** Clamped 0...1 fraction suitable for progress bars. */
    val fraction: Double
        get() = when {
            limitCents <= 0 -> if (spentCents > 0) 1.0 else 0.0
            else -> (spentCents.toDouble() / limitCents).coerceIn(0.0, 1.0)
        }
}

object BudgetCalculator {

    /** Builds progress for a budget. Negative spent/limit values are clamped. */
    fun progress(spentCents: Long, limitCents: Long): BudgetProgress =
        BudgetProgress(
            spentCents = spentCents.coerceIn(0, Long.MAX_VALUE / 4),
            limitCents = limitCents.coerceIn(0, Long.MAX_VALUE / 4),
        )
}
