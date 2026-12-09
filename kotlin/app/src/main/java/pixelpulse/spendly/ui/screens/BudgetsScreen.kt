package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.core.Money
import pixelpulse.spendly.core.MonthPeriod
import pixelpulse.spendly.data.Budget
import pixelpulse.spendly.domain.BudgetCalculator
import pixelpulse.spendly.domain.BudgetProgress
import pixelpulse.spendly.domain.FinancialCalculator
import pixelpulse.spendly.ui.CategoryBadge
import pixelpulse.spendly.ui.SpendlyColors
import java.time.LocalDate

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BudgetsScreen() {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val formatter = remember(data.settings.currencyCode) {
        CurrencyFormatter(data.settings.currencyCode)
    }
    val period = MonthPeriod(LocalDate.now(), data.settings.monthStartDay)
    val periodTransactions = data.transactions.filter { period.contains(it.date) }

    var editorBudget by remember { mutableStateOf<Budget?>(null) }
    var sheetOpen by remember { mutableStateOf(false) }
    var pendingDelete by remember { mutableStateOf<Budget?>(null) }

    val spendingByCategory = remember(periodTransactions) {
        periodTransactions
            .filter { !it.type.isCredit }
            .groupBy { it.categoryId }
            .mapValues { entry -> entry.value.sumOf { it.amountCents } }
    }

    Scaffold(
        topBar = { TopAppBar(title = { Text("Budgets") }) },
        floatingActionButton = {
            FloatingActionButton(
                onClick = {
                    editorBudget = null
                    sheetOpen = true
                },
            ) { Icon(Icons.Rounded.Add, contentDescription = "Add budget") }
        },
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            item {
                Text(
                    "Period: ${period.title}",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }

            item {
                val overall = store.overallBudget
                if (overall == null) {
                    Card {
                        Column(Modifier.padding(16.dp)) {
                            Text("No overall budget")
                            Text(
                                "Set a limit for total monthly spending.",
                                style = MaterialTheme.typography.bodySmall,
                            )
                            TextButton(
                                onClick = {
                                    editorBudget = null
                                    sheetOpen = true
                                },
                            ) { Text("Add") }
                        }
                    }
                } else {
                    BudgetCard(
                        title = "Total monthly spending",
                        category = null,
                        progress = BudgetCalculator.progress(
                            FinancialCalculator.expenses(periodTransactions),
                            overall.monthlyLimitCents,
                        ),
                        formatter = formatter,
                        onEdit = {
                            editorBudget = overall
                            sheetOpen = true
                        },
                        onDelete = { pendingDelete = overall },
                    )
                }
            }

            item {
                Text(
                    "Category budgets",
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(top = 8.dp),
                )
            }

            val categoryBudgets = store.categoryBudgets
                .mapNotNull { budget ->
                    val category = store.categoryById(budget.categoryId)
                        ?: return@mapNotNull null
                    budget to category
                }
                .sortedByDescending { (budget, _) ->
                    spendingByCategory[budget.categoryId] ?: 0
                }

            if (categoryBudgets.isEmpty()) {
                item {
                    Card {
                        Column(Modifier.padding(16.dp)) {
                            Text("No category budgets")
                            Text(
                                "Limit spending for individual categories.",
                                style = MaterialTheme.typography.bodySmall,
                            )
                            TextButton(
                                onClick = {
                                    editorBudget = null
                                    sheetOpen = true
                                },
                            ) { Text("Add") }
                        }
                    }
                }
            } else {
                items(categoryBudgets, key = { (budget, _) -> budget.id }) { (budget, category) ->
                    BudgetCard(
                        title = category.name,
                        category = category,
                        progress = BudgetCalculator.progress(
                            spendingByCategory[budget.categoryId] ?: 0,
                            budget.monthlyLimitCents,
                        ),
                        formatter = formatter,
                        onEdit = {
                            editorBudget = budget
                            sheetOpen = true
                        },
                        onDelete = { pendingDelete = budget },
                    )
                }
            }

            item { Box(Modifier.padding(bottom = 88.dp)) }
        }
    }

    if (sheetOpen) {
        BudgetEditorSheet(
            budget = editorBudget,
            onDismiss = { sheetOpen = false },
            onSave = { budget, isNew ->
                if (isNew) store.addBudget(budget) else store.updateBudget(budget)
                sheetOpen = false
            },
        )
    }

    pendingDelete?.let { budget ->
        AlertDialog(
            onDismissRequest = { pendingDelete = null },
            title = { Text("Delete budget?") },
            text = { Text("This action cannot be undone.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        store.deleteBudget(budget.id)
                        pendingDelete = null
                    },
                ) { Text("Delete", color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { pendingDelete = null }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun BudgetCard(
    title: String,
    category: pixelpulse.spendly.data.Category?,
    progress: BudgetProgress,
    formatter: CurrencyFormatter,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
) {
    val color = when {
        progress.isExceeded -> SpendlyColors.Expense
        progress.percentage > 80 -> SpendlyColors.Warning
        else -> MaterialTheme.colorScheme.primary
    }
    Card {
        Column(Modifier.padding(16.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Row(
                    verticalAlignment = androidx.compose.ui.Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                ) {
                    if (category != null) CategoryBadge(category)
                    Text(title, style = MaterialTheme.typography.titleMedium)
                }
                Row {
                    TextButton(onClick = onEdit) { Text("Edit") }
                    TextButton(onClick = onDelete) { Text("Delete") }
                }
            }
            LinearProgressIndicator(
                progress = { progress.fraction.toFloat() },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 10.dp),
                color = color,
            )
            Text(
                "${formatter.format(progress.spentCents)} of ${formatter.format(progress.limitCents)}" +
                    if (progress.isExceeded)
                        " · over by ${formatter.format(progress.spentCents - progress.limitCents)}"
                    else "",
                style = MaterialTheme.typography.bodySmall,
                color = color,
            )
        }
    }
}

@Composable
private fun BudgetEditorSheet(
    budget: Budget?,
    onDismiss: () -> Unit,
    onSave: (Budget, Boolean) -> Unit,
) {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    var limitText by remember {
        mutableStateOf(budget?.let { Money.decimalStringFromCents(it.monthlyLimitCents) } ?: "")
    }
    var categoryId by remember { mutableStateOf(budget?.categoryId) }
    val expenseCategories = data.categories.filter { it.type == pixelpulse.spendly.domain.TransactionType.EXPENSE }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(if (budget == null) "New Budget" else "Edit Budget") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                OutlinedTextField(
                    value = limitText,
                    onValueChange = { limitText = it },
                    label = { Text("Monthly limit") },
                    singleLine = true,
                )
                Text("Applies to", style = MaterialTheme.typography.titleSmall)
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    ChoiceRow(
                        selected = categoryId == null,
                        label = "Total monthly spending",
                        onClick = { categoryId = null },
                    )
                    expenseCategories.forEach { category ->
                        ChoiceRow(
                            selected = categoryId == category.id,
                            label = category.name,
                            onClick = { categoryId = category.id },
                        )
                    }
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    val cents = Money.centsFromDecimalString(limitText) ?: return@TextButton
                    if (cents <= 0) return@TextButton
                    onSave(
                        if (budget == null) {
                            Budget(monthlyLimitCents = cents, categoryId = categoryId)
                        } else {
                            budget.copy(monthlyLimitCents = cents, categoryId = categoryId)
                        },
                        budget == null,
                    )
                },
            ) { Text(if (budget == null) "Add" else "Save") }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("Cancel") }
        },
    )
}

@Composable
private fun ChoiceRow(selected: Boolean, label: String, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 6.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        androidx.compose.material3.RadioButton(
            selected = selected,
            onClick = onClick,
        )
        Text(label)
    }
}
