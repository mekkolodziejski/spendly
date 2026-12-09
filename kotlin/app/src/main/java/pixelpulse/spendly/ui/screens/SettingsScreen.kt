package pixelpulse.spendly.ui.screens

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenu
import androidx.compose.material3.ExposedDropdownMenuAnchorType
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.data.AppSettings
import pixelpulse.spendly.data.ImportExport
import pixelpulse.spendly.ui.SpendlyColors

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen() {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val context = LocalContext.current
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    var currencyMenuOpen by remember { mutableStateOf(false) }
    var resetDialogOpen by remember { mutableStateOf(false) }

    val exportLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json"),
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            withContext(Dispatchers.IO) {
                runCatching {
                    context.contentResolver.openOutputStream(uri)?.use { stream ->
                        stream.write(
                            store.exportBackup().toString(2).toByteArray()
                        )
                    }
                }
            }
            snackbarHostState.showSnackbar("Backup exported.")
        }
    }

    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument(),
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            val summary = withContext(Dispatchers.IO) {
                val text = runCatching {
                    context.contentResolver.openInputStream(uri)
                        ?.bufferedReader()?.use { it.readText() }
                }.getOrNull() ?: return@withContext null
                val parsed = ImportExport.parse(JSONObject(text)) ?: return@withContext null
                store.importBackup(parsed)
            }
            snackbarHostState.showSnackbar(
                if (summary == null) "That file is not a Spendly backup."
                else "Imported ${summary.transactions} transactions, " +
                    "${summary.categories} categories and ${summary.budgets} budgets." +
                    if (summary.skipped > 0) " (${summary.skipped} skipped.)" else "",
            )
        }
    }

    Scaffold(
        topBar = { TopAppBar(title = { Text("Settings") }) },
        snackbarHost = { SnackbarHost(snackbarHostState) },
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text("General", style = MaterialTheme.typography.titleSmall)
            Card {
                Column(Modifier.padding(16.dp)) {
                    ExposedDropdownMenuBox(
                        expanded = currencyMenuOpen,
                        onExpandedChange = { currencyMenuOpen = it },
                    ) {
                        OutlinedTextField(
                            value = data.settings.currencyCode,
                            onValueChange = {},
                            readOnly = true,
                            label = { Text("Currency") },
                            trailingIcon = {
                                ExposedDropdownMenuDefaults.TrailingIcon(currencyMenuOpen)
                            },
                            modifier = Modifier
                                .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                                .fillMaxWidth(),
                        )
                        ExposedDropdownMenu(
                            expanded = currencyMenuOpen,
                            onDismissRequest = { currencyMenuOpen = false },
                        ) {
                            pixelpulse.spendly.core.CurrencyFormatter.SYMBOLS.keys.forEach { code ->
                                DropdownMenuItem(
                                    text = { Text(code) },
                                    onClick = {
                                        store.setCurrencyCode(code)
                                        currencyMenuOpen = false
                                    },
                                )
                            }
                        }
                    }

                    Text(
                        "Appearance",
                        style = MaterialTheme.typography.titleSmall,
                        modifier = Modifier.padding(top = 16.dp, bottom = 8.dp),
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        AppSettings.Appearance.entries.forEach { appearance ->
                            TextButton(
                                onClick = { store.setAppearance(appearance) },
                            ) {
                                Text(
                                    appearance.name.lowercase().replaceFirstChar { it.uppercase() },
                                    color = if (data.settings.appearance == appearance)
                                        MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                            }
                        }
                    }

                    Text(
                        "Month starts on day",
                        style = MaterialTheme.typography.titleSmall,
                        modifier = Modifier.padding(top = 16.dp, bottom = 8.dp),
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        (1..28).forEach { day ->
                            TextButton(
                                onClick = { store.setMonthStartDay(day) },
                                contentPadding = androidx.compose.foundation.layout.PaddingValues(
                                    horizontal = 6.dp,
                                    vertical = 4.dp,
                                ),
                            ) {
                                Text(
                                    "$day",
                                    color = if (data.settings.monthStartDay == day)
                                        MaterialTheme.colorScheme.primary
                                    else MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                            }
                        }
                    }
                }
            }

            Text("Data", style = MaterialTheme.typography.titleSmall)
            Card {
                Column {
                    SettingsRow(
                        title = "Export JSON backup",
                        subtitle = "Full backup of categories, budgets and transactions.",
                        onClick = {
                            exportLauncher.launch(
                                "spendly-backup-${java.time.LocalDate.now()}.json"
                            )
                        },
                    )
                    SettingsRow(
                        title = "Import JSON backup",
                        subtitle = "Merges a backup into the current data.",
                        onClick = { importLauncher.launch(arrayOf("application/json", "text/plain", "*/*")) },
                    )
                    SettingsRow(
                        title = "Reset demo data",
                        subtitle = "Removes all data and restores the sample dataset.",
                        titleColor = SpendlyColors.Expense,
                        onClick = { resetDialogOpen = true },
                    )
                }
            }

            Text(
                "Spendly · all amounts stored as exact integer cents",
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }

    if (resetDialogOpen) {
        AlertDialog(
            onDismissRequest = { resetDialogOpen = false },
            title = { Text("Reset demo data?") },
            text = {
                Text(
                    "All transactions, budgets and custom categories will be " +
                        "removed and the sample dataset restored."
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        store.resetDemoData()
                        resetDialogOpen = false
                        scope.launch { snackbarHostState.showSnackbar("Demo data restored.") }
                    },
                ) { Text("Reset", color = SpendlyColors.Expense) }
            },
            dismissButton = {
                TextButton(onClick = { resetDialogOpen = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun SettingsRow(
    title: String,
    subtitle: String,
    onClick: () -> Unit,
    titleColor: androidx.compose.ui.graphics.Color = MaterialTheme.colorScheme.onSurface,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Text(title, style = MaterialTheme.typography.bodyLarge, color = titleColor)
        Text(
            subtitle,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
