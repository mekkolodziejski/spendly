package pixelpulse.spendly.core

import java.text.NumberFormat
import java.util.Locale

/** Formats integer cents as currency strings for a given locale and currency. */
class CurrencyFormatter(
    val currencyCode: String = "USD",
    val locale: Locale = Locale.US,
) {
    companion object {
        val SYMBOLS: Map<String, String> = mapOf(
            "USD" to "$",
            "EUR" to "€",
            "GBP" to "£",
            "PLN" to "zł",
            "CHF" to "CHF",
            "JPY" to "¥",
            "CAD" to "CA$",
            "AUD" to "A$",
            "SEK" to "kr",
            "NOK" to "kr",
            "DKK" to "kr",
            "CZK" to "Kč",
        )

        fun symbolFor(code: String): String = SYMBOLS[code] ?: code
    }

    /** Formats a signed amount (negative values render with a minus sign). */
    fun format(cents: Long): String {
        val value = cents / 100.0
        val formatter = NumberFormat.getCurrencyInstance(locale)
        formatter.currency = java.util.Currency.getInstance(
            if (SYMBOLS.containsKey(currencyCode)) currencyCode else "USD"
        )
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.format(value)
    }

    /** Plain decimal string with grouping, used in charts and CSV exports. */
    fun plain(cents: Long): String = Money.decimalStringFromCents(cents)
}
