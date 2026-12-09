package pixelpulse.spendly.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object SpendlyColors {
    val Income = Color(0xFF30D158)
    val Expense = Color(0xFFFF453A)
    val Accent = Color(0xFF0A84FF)
    val Warning = Color(0xFFFF9500)
}

private val LightScheme = lightColorScheme(
    primary = SpendlyColors.Accent,
    error = SpendlyColors.Expense,
)

private val DarkScheme = darkColorScheme(
    primary = SpendlyColors.Accent,
    error = SpendlyColors.Expense,
)

@Composable
fun SpendlyTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit,
) {
    MaterialTheme(
        colorScheme = if (darkTheme) DarkScheme else LightScheme,
        typography = Typography(),
        content = content,
    )
}
