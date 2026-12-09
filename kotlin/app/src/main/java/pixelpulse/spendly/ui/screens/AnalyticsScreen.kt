package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Card
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.core.MonthPeriod
import pixelpulse.spendly.domain.FinancialCalculator
import pixelpulse.spendly.ui.BarChart
import pixelpulse.spendly.ui.CategoryIcons
import pixelpulse.spendly.ui.GroupedBarChart
import pixelpulse.spendly.ui.LegendRow
import pixelpulse.spendly.ui.LineChart
import pixelpulse.spendly.ui.PieSpendChart
import pixelpulse.spendly.ui.SpendlyColors
import pixelpulse.spendly.ui.TopCategoryRows
import java.time.LocalDate
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AnalyticsScreen() {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val formatter = remember(data.settings.currencyCode) {
        CurrencyFormatter(data.settings.currencyCode)
    }
    val period = MonthPeriod(LocalDate.now(), data.settings.monthStartDay)
    val periodTransactions = data.transactions.filter { period.contains(it.date) }

    val categorySpending = remember(periodTransactions, data.categories) {
        FinancialCalculator.spendingByCategory(
            periodTransactions.map {
                pixelpulse.spendly.domain.SimpleEntry(
                    amountCents = it.amountCents,
                    type = it.type,
                    date = it.date,
                    categoryName = store.categoryById(it.categoryId)?.name ?: "Other",
                )
            }
        )
    }
    val colorByName = data.categories.associate { it.name to CategoryIcons.colorFromHex(it.colorHex) }
    val spendingColors = categorySpending.map {
        colorByName[it.categoryName] ?: SpendlyColors.Accent
    }

    val daily = remember(periodTransactions) {
        FinancialCalculator.dailySpending(periodTransactions)
    }
    val monthly = remember(data.transactions, data.settings.monthStartDay) {
        FinancialCalculator.monthlyTotals(
            data.transactions,
            MonthPeriod.series(LocalDate.now(), 6, data.settings.monthStartDay),
        )
    }
    val balanceTrend = remember(data.transactions) {
        val days = 30
        val start = LocalDate.now().minusDays((days - 1).toLong())
        val before = FinancialCalculator.totalBalance(
            data.transactions.filter { it.date.isBefore(start) }
        )
        var running = before
        (0 until days).map { offset ->
            val day = start.plusDays(offset.toLong())
            val next = day.plusDays(1)
            running += FinancialCalculator.net(
                data.transactions.filter { !it.date.isBefore(day) && it.date.isBefore(next) }
            )
            day to running
        }
    }

    Scaffold(
        topBar = { TopAppBar(title = { Text("Analytics") }) },
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text(
                period.title,
                style = MaterialTheme.typography.titleMedium,
            )

            ChartCard("Spending by category") {
                if (categorySpending.isEmpty()) {
                    EmptyChart()
                } else {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        PieSpendChart(
                            spending = categorySpending.take(8),
                            colors = spendingColors,
                            modifier = Modifier.weight(1f),
                        )
                        Column(
                            modifier = Modifier
                                .weight(1f)
                                .padding(start = 12.dp),
                        ) {
                            val total = categorySpending.sumOf { it.amountCents }
                            categorySpending.take(6).forEachIndexed { index, item ->
                                LegendRow(
                                    color = spendingColors.getOrElse(index) { SpendlyColors.Accent },
                                    label = item.categoryName,
                                    value = if (total > 0)
                                        "${item.amountCents * 100 / total}%"
                                    else "",
                                )
                            }
                        }
                    }
                }
            }

            ChartCard("Daily spending") {
                if (daily.isEmpty()) {
                    EmptyChart()
                } else {
                    BarChart(
                        values = daily.map { it.amountCents / 100.0 },
                        labels = daily
                            .filterIndexed { index, _ -> index % daily.size.coerceAtMost(6).coerceAtLeast(1) == 0 }
                            .map { SHORT_DAY.format(it.day) },
                        colors = List(daily.size) { SpendlyColors.Accent },
                    )
                }
            }

            ChartCard("Income vs expenses (6 months)") {
                GroupedBarChart(
                    groups = monthly.map {
                        it.incomeCents / 100.0 to it.expensesCents / 100.0
                    },
                    labels = monthly.map { SHORT_MONTH.format(it.period.startDate) },
                    firstColor = SpendlyColors.Income,
                    secondColor = SpendlyColors.Expense,
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                ) {
                    LegendRow(SpendlyColors.Income, "Income", "", Modifier.weight(1f))
                    LegendRow(SpendlyColors.Expense, "Expenses", "", Modifier.weight(1f))
                }
            }

            ChartCard("Balance trend (30 days)") {
                LineChart(
                    values = balanceTrend.map { it.second / 100.0 },
                    lineColor = SpendlyColors.Accent,
                )
            }

            ChartCard("Top categories") {
                if (categorySpending.isEmpty()) {
                    EmptyChart()
                } else {
                    TopCategoryRows(
                        spending = categorySpending.take(5),
                        formatter = { formatter.format(it) },
                        color = SpendlyColors.Accent,
                    )
                }
            }
        }
    }
}

@Composable
private fun ChartCard(title: String, content: @Composable () -> Unit) {
    Card {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            content()
        }
    }
}

@Composable
private fun EmptyChart() {
    Text(
        "No data for this period.",
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        modifier = Modifier.padding(vertical = 24.dp),
    )
}

private val SHORT_DAY = DateTimeFormatter.ofPattern("d MMM")
private val SHORT_MONTH = DateTimeFormatter.ofPattern("MMM")
