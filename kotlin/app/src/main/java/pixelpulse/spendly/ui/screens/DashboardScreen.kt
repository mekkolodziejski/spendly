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
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.core.MonthPeriod
import pixelpulse.spendly.domain.BudgetCalculator
import pixelpulse.spendly.domain.FinancialCalculator
import pixelpulse.spendly.domain.TransactionType
import pixelpulse.spendly.ui.CategoryBadge
import pixelpulse.spendly.ui.SpendlyColors
import pixelpulse.spendly.ui.TransactionRow
import java.time.LocalDate

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DashboardScreen(onOpenTransaction: (String) -> Unit) {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val formatter = remember(data.settings.currencyCode) {
        CurrencyFormatter(data.settings.currencyCode)
    }
    val period = MonthPeriod(LocalDate.now(), data.settings.monthStartDay)
    val periodTransactions = data.transactions.filter { period.contains(it.date) }

    val balance = FinancialCalculator.totalBalance(data.transactions)
    val income = FinancialCalculator.income(periodTransactions)
    val expenses = FinancialCalculator.expenses(periodTransactions)
    val recent = data.transactions.sortedByDescending { it.date }.take(5)

    Scaffold(
        topBar = { TopAppBar(title = { Text("Spendly") }) },
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Card {
                Column(Modifier.padding(20.dp)) {
                    Text("Total balance", style = MaterialTheme.typography.bodyMedium)
                    Text(
                        formatter.format(balance),
                        style = MaterialTheme.typography.displaySmall,
                        color = if (balance >= 0) MaterialTheme.colorScheme.onSurface
                        else SpendlyColors.Expense,
                    )
                    Text(
                        "${period.title} · net ${if (net(income, expenses) >= 0) "+" else "-"}${formatter.format(kotlin.math.abs(net(income, expenses)))}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                SummaryCard("Income", income, SpendlyColors.Income, Modifier.weight(1f), formatter)
                SummaryCard("Expenses", expenses, SpendlyColors.Expense, Modifier.weight(1f), formatter)
            }

            store.overallBudget?.let { budget ->
                val progress = BudgetCalculator.progress(expenses, budget.monthlyLimitCents)
                Card {
                    Column(Modifier.padding(16.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                        ) {
                            Text("Monthly budget", style = MaterialTheme.typography.titleMedium)
                            Text(
                                if (progress.isExceeded) "Over budget"
                                else "${formatter.format(progress.remainingCents)} left",
                                style = MaterialTheme.typography.bodySmall,
                                color = progressColor(progress.percentage, progress.isExceeded),
                            )
                        }
                        LinearProgressIndicator(
                            progress = { progress.fraction.toFloat() },
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 10.dp),
                            color = progressColor(progress.percentage, progress.isExceeded),
                        )
                        Text(
                            "${formatter.format(progress.spentCents)} spent · ${progress.percentage.toInt()}%",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                }
            }

            Text(
                "Recent transactions",
                style = MaterialTheme.typography.titleMedium,
            )
            Card {
                Column {
                    if (recent.isEmpty()) {
                        Text(
                            "No transactions yet.",
                            modifier = Modifier.padding(24.dp),
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    recent.forEach { transaction ->
                        TransactionRow(
                            transaction = transaction,
                            category = store.categoryById(transaction.categoryId),
                            formatter = formatter,
                            onClick = { onOpenTransaction(transaction.id) },
                        )
                    }
                }
            }
        }
    }
}

private fun net(income: Long, expenses: Long) = income - expenses

@Composable
private fun progressColor(percentage: Double, exceeded: Boolean) = when {
    exceeded -> SpendlyColors.Expense
    percentage > 80 -> SpendlyColors.Warning
    else -> MaterialTheme.colorScheme.primary
}

@Composable
private fun SummaryCard(
    title: String,
    amountCents: Long,
    color: androidx.compose.ui.graphics.Color,
    modifier: Modifier = Modifier,
    formatter: CurrencyFormatter,
) {
    Card(modifier = modifier) {
        Column(Modifier.padding(16.dp)) {
            Row(verticalAlignment = androidx.compose.ui.Alignment.CenterVertically) {
                Text(
                    title,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            Text(
                formatter.format(amountCents),
                style = MaterialTheme.typography.titleLarge,
            )
        }
    }
}
