package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberDatePickerState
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
import pixelpulse.spendly.core.AmountParser
import pixelpulse.spendly.core.TransactionValidator
import pixelpulse.spendly.data.Transaction
import pixelpulse.spendly.domain.TransactionType
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun TransactionEditorScreen(
    transactionId: String?,
    onDone: () -> Unit,
) {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val existing = data.transactions.firstOrNull { it.id == transactionId }

    var type by remember { mutableStateOf(existing?.type ?: TransactionType.EXPENSE) }
    var amountText by remember { mutableStateOf(existing?.let { pixelpulse.spendly.core.Money.decimalStringFromCents(it.amountCents) } ?: "") }
    var description by remember { mutableStateOf(existing?.description ?: "") }
    var notes by remember { mutableStateOf(existing?.notes ?: "") }
    var categoryId by remember { mutableStateOf(existing?.categoryId) }
    var date by remember { mutableStateOf(existing?.date ?: LocalDate.now()) }
    var dateDialogOpen by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }

    val categories = data.categories.filter { it.type == type }

    fun save() {
        val validationError = TransactionValidator.validate(
            amountText = amountText,
            description = description,
            hasCategory = categoryId != null,
            date = date,
        )
        if (validationError != null) {
            error = validationError.message
            return
        }
        val cents = AmountParser.parseCents(amountText) ?: return
        if (existing != null) {
            store.updateTransaction(
                existing.copy(
                    amountCents = cents,
                    type = type,
                    description = description.trim(),
                    date = date,
                    notes = notes.trim().takeIf { it.isNotEmpty() },
                    categoryId = categoryId,
                )
            )
        } else {
            store.addTransaction(
                Transaction(
                    amountCents = cents,
                    type = type,
                    currencyCode = data.settings.currencyCode,
                    description = description.trim(),
                    date = date,
                    notes = notes.trim().takeIf { it.isNotEmpty() },
                    categoryId = categoryId,
                )
            )
        }
        onDone()
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(if (existing != null) "Edit Transaction" else "New Transaction") },
            )
        },
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            SingleChoiceSegmentedButtonRow {
                TransactionType.entries.forEachIndexed { index, option ->
                    SegmentedButton(
                        selected = type == option,
                        onClick = {
                            type = option
                            if (store.categoryById(categoryId)?.type != option) categoryId = null
                        },
                        shape = SegmentedButtonDefaults.itemShape(
                            index = index,
                            count = TransactionType.entries.size,
                        ),
                    ) { Text(option.title) }
                }
            }

            OutlinedTextField(
                value = amountText,
                onValueChange = { amountText = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Amount") },
                singleLine = true,
            )
            OutlinedTextField(
                value = description,
                onValueChange = { description = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Description") },
                singleLine = true,
            )

            OutlinedButton(onClick = { dateDialogOpen = true }) {
                Text("Date: ${DATE_FORMAT.format(date)}")
            }

            Text("Category", style = MaterialTheme.typography.titleSmall)
            if (categories.isEmpty()) {
                Text(
                    "No categories of this type. Create one from the Categories screen.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            } else {
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    categories.forEach { category ->
                        FilterChip(
                            selected = categoryId == category.id,
                            onClick = { categoryId = category.id },
                            label = { Text(category.name) },
                            leadingIcon = {
                                Icon(
                                    pixelpulse.spendly.ui.CategoryIcons.iconFor(category.iconName),
                                    contentDescription = null,
                                    tint = pixelpulse.spendly.ui.CategoryIcons.colorFromHex(category.colorHex),
                                    modifier = Modifier.size(18.dp),
                                )
                            },
                        )
                    }
                }
            }

            OutlinedTextField(
                value = notes,
                onValueChange = { notes = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Notes (optional)") },
                minLines = 3,
            )

            error?.let {
                Text(it, color = MaterialTheme.colorScheme.error)
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                OutlinedButton(
                    onClick = onDone,
                    modifier = Modifier.weight(1f),
                ) { Text("Cancel") }
                Button(
                    onClick = ::save,
                    modifier = Modifier.weight(1f),
                ) { Text(if (existing != null) "Save Changes" else "Add Transaction") }
            }
        }
    }

    if (dateDialogOpen) {
        val pickerState = rememberDatePickerState(
            initialSelectedDateMillis = date.atStartOfDay(ZoneId.systemDefault())
                .toInstant().toEpochMilli(),
        )
        DatePickerDialog(
            onDismissRequest = { dateDialogOpen = false },
            confirmButton = {
                TextButton(
                    onClick = {
                        pickerState.selectedDateMillis?.let { millis ->
                            date = Instant.ofEpochMilli(millis)
                                .atZone(ZoneId.systemDefault()).toLocalDate()
                        }
                        dateDialogOpen = false
                    },
                ) { Text("OK") }
            },
            dismissButton = {
                TextButton(onClick = { dateDialogOpen = false }) { Text("Cancel") }
            },
        ) {
            DatePicker(state = pickerState)
        }
    }
}

private val DATE_FORMAT = DateTimeFormatter.ofPattern("MMM d, yyyy")
