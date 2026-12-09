package pixelpulse.spendly.core

import java.util.Locale

/** Locale-aware parsing of user-entered amounts into exact integer cents. */
object AmountParser {

    fun parseCents(text: String, locale: Locale = Locale.US): Long? {
        val trimmed = text.trim()
        if (trimmed.isEmpty()) return null

        val symbols = java.text.DecimalFormatSymbols.getInstance(locale)
        val decimalSeparator = symbols.decimalSeparator.toString()
        val groupingSeparator = symbols.groupingSeparator.toString()

        var normalized = trimmed.replace(groupingSeparator, "")
        for (separator in listOf("\u00A0", "\u202F", " ")) {
            normalized = normalized.replace(separator, "")
        }
        if (decimalSeparator != ".") {
            normalized = normalized.replace(decimalSeparator, ".")
        }
        return Money.centsFromDecimalString(normalized)
    }
}

enum class TransactionValidationError(val message: String) {
    MISSING_AMOUNT("Enter an amount."),
    INVALID_AMOUNT("Amount must be a positive number."),
    AMOUNT_OUT_OF_RANGE("Amount is too large."),
    EMPTY_DESCRIPTION("Description can't be empty."),
    MISSING_CATEGORY("Choose a category."),
    INVALID_DATE("Choose a valid date.");
}

object TransactionValidator {
    const val MAXIMUM_AMOUNT_CENTS: Long = 99_999_999_999_900

    /** Validates transaction input and returns the first error found, or null. */
    fun validate(
        amountText: String,
        description: String,
        hasCategory: Boolean,
        date: java.time.LocalDate?,
        locale: Locale = Locale.US,
    ): TransactionValidationError? {
        val trimmed = amountText.trim()
        if (trimmed.isEmpty()) return TransactionValidationError.MISSING_AMOUNT
        val cents = AmountParser.parseCents(trimmed, locale)
        if (cents == null || cents <= 0) return TransactionValidationError.INVALID_AMOUNT
        if (cents > MAXIMUM_AMOUNT_CENTS) return TransactionValidationError.AMOUNT_OUT_OF_RANGE
        if (description.trim().isEmpty()) return TransactionValidationError.EMPTY_DESCRIPTION
        if (!hasCategory) return TransactionValidationError.MISSING_CATEGORY
        if (date == null) return TransactionValidationError.INVALID_DATE
        return null
    }
}
