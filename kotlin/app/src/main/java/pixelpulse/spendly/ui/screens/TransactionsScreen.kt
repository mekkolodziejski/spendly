package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Category
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material.icons.rounded.Sort
import androidx.compose.material3.Card
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.data.Transaction
import pixelpulse.spendly.domain.TransactionType
import pixelpulse.spendly.ui.TransactionRow

enum class TransactionSort(val label: String) {
    DATE_NEWEST("Date (newest)"),
    DATE_OLDEST("Date (oldest)"),
    AMOUNT_HIGHEST("Amount (highest)"),
    AMOUNT_LOWEST("Amount (lowest)"),
}

enum class TransactionFilter(val label: String) {
    ALL("All"),
    INCOME("Income"),
    EXPENSE("Expenses"),
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TransactionsScreen(
    onOpenCategories: () -> Unit,
    onOpenEditor: () -> Unit,
    onOpenDetails: (String) -> Unit,
) {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val formatter = remember(data.settings.currencyCode) {
        CurrencyFormatter(data.settings.currencyCode)
    }

    var query by rememberSaveable { mutableStateOf("") }
    var filter by rememberSaveable { mutableStateOf(TransactionFilter.ALL) }
    var sort by rememberSaveable { mutableStateOf(TransactionSort.DATE_NEWEST) }
    var sortMenuOpen by remember { mutableStateOf(false) }

    val visible = remember(data.transactions, query, filter, sort) {
        var transactions = data.transactions
        val needle = query.trim().lowercase()
        if (needle.isNotEmpty()) {
            transactions = transactions.filter { transaction ->
                transaction.description.lowercase().contains(needle) ||
                    (transaction.notes?.lowercase()?.contains(needle) == true) ||
                    (store.categoryById(transaction.categoryId)?.name
                        ?.lowercase()?.contains(needle) == true)
            }
        }
        when (filter) {
            TransactionFilter.ALL -> Unit
            TransactionFilter.INCOME ->
                transactions = transactions.filter { it.type == TransactionType.INCOME }
            TransactionFilter.EXPENSE ->
                transactions = transactions.filter { it.type == TransactionType.EXPENSE }
        }
        when (sort) {
            TransactionSort.DATE_NEWEST -> transactions.sortedByDescending { it.date }
            TransactionSort.DATE_OLDEST -> transactions.sortedBy { it.date }
            TransactionSort.AMOUNT_HIGHEST -> transactions.sortedByDescending { it.amountCents }
            TransactionSort.AMOUNT_LOWEST -> transactions.sortedBy { it.amountCents }
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Transactions") },
                actions = {
                    IconButton(onClick = onOpenCategories) {
                        Icon(Icons.Rounded.Category, contentDescription = "Categories")
                    }
                },
            )
        },
        floatingActionButton = {
            FloatingActionButton(onClick = onOpenEditor) {
                Icon(Icons.Rounded.Add, contentDescription = "Add transaction")
            }
        },
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            OutlinedTextField(
                value = query,
                onValueChange = { query = it },
                modifier = Modifier.fillMaxWidth(),
                placeholder = { Text("Search description, notes, category…") },
                leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null) },
                trailingIcon = {
                    if (query.isNotEmpty()) {
                        IconButton(onClick = { query = "" }) {
                            Icon(Icons.Rounded.Close, contentDescription = "Clear search")
                        }
                    }
                },
                singleLine = true,
            )

            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                SingleChoiceSegmentedButtonRow(modifier = Modifier.weight(1f)) {
                    TransactionFilter.entries.forEachIndexed { index, option ->
                        SegmentedButton(
                            selected = filter == option,
                            onClick = { filter = option },
                            shape = SegmentedButtonDefaults.itemShape(
                                index = index,
                                count = TransactionFilter.entries.size,
                            ),
                        ) { Text(option.label) }
                    }
                }
                Column {
                    IconButton(onClick = { sortMenuOpen = true }) {
                        Icon(Icons.Rounded.Sort, contentDescription = "Sort")
                    }
                    DropdownMenu(
                        expanded = sortMenuOpen,
                        onDismissRequest = { sortMenuOpen = false },
                    ) {
                        TransactionSort.entries.forEach { option ->
                            DropdownMenuItem(
                                text = { Text(option.label) },
                                onClick = {
                                    sort = option
                                    sortMenuOpen = false
                                },
                            )
                        }
                    }
                }
            }

            if (visible.isEmpty()) {
                Text(
                    if (query.isNotEmpty() || filter != TransactionFilter.ALL)
                        "No matching transactions."
                    else
                        "No transactions yet.\nTap + to add one.",
                    modifier = Modifier.padding(top = 48.dp),
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            } else {
                LazyColumn(verticalArrangement = Arrangement.spacedBy(0.dp)) {
                    items(visible, key = { it.id }) { transaction ->
                        Card {
                            TransactionRow(
                                transaction = transaction,
                                category = store.categoryById(transaction.categoryId),
                                formatter = formatter,
                                onClick = { onOpenDetails(transaction.id) },
                            )
                        }
                    }
                    item {
                        androidx.compose.foundation.layout.Spacer(Modifier.padding(bottom = 88.dp))
                    }
                }
            }
        }
    }
}
