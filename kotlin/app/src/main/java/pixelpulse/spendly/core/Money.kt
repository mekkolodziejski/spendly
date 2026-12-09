package pixelpulse.spendly.core

/**
 * Monetary amounts are stored as integer cents (Long) so all math is exact.
 * No floating point ever touches stored values; doubles are only used for
 * display formatting and chart rendering.
 */
object Money {

    /**
     * Parses a decimal string such as "12.34" into cents. Values with more
     * than two decimal places are rounded half-up. Returns null for
     * malformed input.
     */
    fun centsFromDecimalString(input: String): Long? {
        var text = input.trim()
        if (text.isEmpty()) return null

        val negative = text.startsWith("-")
        if (negative) text = text.substring(1)

        if (!Regex("^\\d+(\\.\\d+)?$").matches(text)) return null

        val dot = text.indexOf('.')
        val whole = if (dot < 0) text else text.substring(0, dot)
        val fraction = if (dot < 0) "" else text.substring(dot + 1)

        val wholeCents = whole.toLongOrNull() ?: return null

        var cents = wholeCents * 100
        if (fraction.isNotEmpty()) {
            val padded = fraction.padEnd(3, '0')
            val firstTwo = padded.substring(0, 2).toInt()
            val thirdDigit = padded[2].digitToInt()
            cents += firstTwo + if (thirdDigit >= 5) 1 else 0
        }
        return if (negative) -cents else cents
    }

    /** Formats cents as a plain decimal string, e.g. 1234 -> "12.34". */
    fun decimalStringFromCents(cents: Long): String {
        val negative = cents < 0
        val absolute = kotlin.math.abs(cents)
        val whole = absolute / 100
        val fraction = (absolute % 100).toString().padStart(2, '0')
        return "${if (negative) "-" else ""}$whole.$fraction"
    }
}
