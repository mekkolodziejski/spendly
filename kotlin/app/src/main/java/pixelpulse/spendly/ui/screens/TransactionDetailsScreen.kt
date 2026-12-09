package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Edit
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.ui.CategoryBadge
import pixelpulse.spendly.ui.SpendlyColors
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TransactionDetailsScreen(
    transactionId: String,
    onBack: () -> Unit,
    onEdit: () -> Unit,
) {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val transaction = data.transactions.firstOrNull { it.id == transactionId }
    val category = store.categoryById(transaction?.categoryId)
    val formatter = remember(data.settings.currencyCode) {
        CurrencyFormatter(data.settings.currencyCode)
    }
    var confirmDelete by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Transaction") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "Back")
                    }
                },
                actions = {
                    if (transaction != null) {
                        IconButton(onClick = onEdit) {
                            Icon(Icons.Rounded.Edit, contentDescription = "Edit")
                        }
                        IconButton(onClick = { confirmDelete = true }) {
                            Icon(Icons.Rounded.Delete, contentDescription = "Delete")
                        }
                    }
                },
            )
        },
    ) { padding ->
        if (transaction == null) {
            Text(
                "Transaction no longer exists.",
                modifier = Modifier.padding(padding).padding(16.dp),
            )
            return@Scaffold
        }

        Column(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Card {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    CategoryBadge(category)
                    Text(
                        "${if (transaction.type.isCredit) "+" else "-"}${formatter.format(transaction.amountCents)}",
                        style = MaterialTheme.typography.displaySmall,
                        color = if (transaction.type.isCredit) SpendlyColors.Income
                        else MaterialTheme.colorScheme.onSurface,
                    )
                    Text(
                        transaction.description,
                        style = MaterialTheme.typography.titleMedium,
                    )
                }
            }

            Card {
                Column {
                    DetailRow("Type", transaction.type.title)
                    DetailRow("Date", LONG_DATE.format(transaction.date))
                    DetailRow("Category", category?.name ?: "Uncategorized")
                    DetailRow("Currency", transaction.currencyCode)
                    transaction.notes?.takeIf { it.isNotEmpty() }?.let {
                        DetailRow("Notes", it)
                    }
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                FilledTonalButton(
                    onClick = { onBack() },
                    modifier = Modifier.weight(1f),
                ) { Text("Close") }
            }
        }
    }

    // Edit opens the editor on top of details by navigating back and forward.
    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text("Delete transaction?") },
            text = { Text("This action cannot be undone.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        transaction?.let { store.deleteTransaction(it.id) }
                        confirmDelete = false
                        onBack()
                    },
                ) { Text("Delete", color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { confirmDelete = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun DetailRow(label: String, value: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(
            label,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Text(value, style = MaterialTheme.typography.bodyMedium)
    }
}

private val LONG_DATE = DateTimeFormatter.ofPattern("EEEE, MMMM d, yyyy")
