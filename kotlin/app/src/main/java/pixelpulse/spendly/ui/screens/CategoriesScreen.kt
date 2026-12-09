package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.Edit
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.Checkbox
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch
import pixelpulse.spendly.LocalStore
import pixelpulse.spendly.data.Category
import pixelpulse.spendly.data.CategoryDeletionResult
import pixelpulse.spendly.domain.TransactionType
import pixelpulse.spendly.ui.CategoryBadge
import pixelpulse.spendly.ui.CategoryIcons

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CategoriesScreen() {
    val store = LocalStore.current
    val data by store.data.collectAsState()
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    var editing by remember { mutableStateOf<Category?>(null) }
    var sheetOpen by remember { mutableStateOf(false) }
    var pendingDelete by remember { mutableStateOf<Category?>(null) }

    val expenses = data.categories.filter { it.type == TransactionType.EXPENSE }
    val income = data.categories.filter { it.type == TransactionType.INCOME }

    Scaffold(
        topBar = { TopAppBar(title = { Text("Categories") }) },
        snackbarHost = { SnackbarHost(snackbarHostState) },
        floatingActionButton = {
            FloatingActionButton(
                onClick = {
                    editing = null
                    sheetOpen = true
                },
            ) { Icon(Icons.Rounded.Add, contentDescription = "Add category") }
        },
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .padding(padding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            item {
                Text(
                    "Expense categories",
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(top = 12.dp, bottom = 4.dp),
                )
            }
            items(expenses, key = { it.id }) { category ->
                CategoryCard(
                    category = category,
                    onEdit = {
                        editing = category
                        sheetOpen = true
                    },
                    onDelete = { pendingDelete = category },
                )
            }
            item {
                Text(
                    "Income categories",
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.padding(top = 16.dp, bottom = 4.dp),
                )
            }
            items(income, key = { it.id }) { category ->
                CategoryCard(
                    category = category,
                    onEdit = {
                        editing = category
                        sheetOpen = true
                    },
                    onDelete = { pendingDelete = category },
                )
            }
            item {
                Box(Modifier.padding(bottom = 88.dp))
            }
        }
    }

    if (sheetOpen) {
        CategoryEditorSheet(
            category = editing,
            onDismiss = { sheetOpen = false },
            onSave = { category, isNew ->
                if (isNew) store.addCategory(category) else store.updateCategory(category)
                sheetOpen = false
            },
        )
    }

    pendingDelete?.let { category ->
        AlertDialog(
            onDismissRequest = { pendingDelete = null },
            title = { Text("Delete \"${category.name}\"?") },
            text = { Text("This action cannot be undone.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        val result = store.deleteCategory(category.id)
                        pendingDelete = null
                        scope.launch {
                            snackbarHostState.showSnackbar(
                                when (result) {
                                    CategoryDeletionResult.DELETED -> "Category deleted."
                                    CategoryDeletionResult.SYSTEM_PROTECTED ->
                                        "System categories cannot be deleted."
                                    CategoryDeletionResult.IN_USE ->
                                        "Category is used by transactions and cannot be deleted."
                                }
                            )
                        }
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
private fun CategoryCard(
    category: Category,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
) {
    Card {
        ListItem(
            leadingContent = { CategoryBadge(category) },
            headlineContent = { Text(category.name) },
            trailingContent = {
                Row {
                    if (category.isSystem) {
                        Icon(
                            Icons.Rounded.Lock,
                            contentDescription = "System category",
                            modifier = Modifier
                                .size(16.dp)
                                .padding(4.dp),
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    }
                    IconButton(onClick = onEdit) {
                        Icon(Icons.Rounded.Edit, contentDescription = "Edit")
                    }
                    if (!category.isSystem) {
                        IconButton(onClick = onDelete) {
                            Icon(Icons.Rounded.Delete, contentDescription = "Delete")
                        }
                    }
                }
            },
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
private fun CategoryEditorSheet(
    category: Category?,
    onDismiss: () -> Unit,
    onSave: (Category, Boolean) -> Unit,
) {
    val sheetState = rememberModalBottomSheetState()
    var name by remember { mutableStateOf(category?.name ?: "") }
    var type by remember { mutableStateOf(category?.type ?: TransactionType.EXPENSE) }
    var iconName by remember { mutableStateOf(category?.iconName ?: "circle") }
    var colorHex by remember { mutableStateOf(category?.colorHex ?: "#34C759") }

    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = sheetState) {
        Column(
            modifier = Modifier.padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text(
                if (category == null) "New Category" else "Edit Category",
                style = MaterialTheme.typography.titleLarge,
            )
            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("Name") },
                singleLine = true,
            )
            SingleChoiceSegmentedButtonRow {
                TransactionType.entries.forEachIndexed { index, option ->
                    SegmentedButton(
                        selected = type == option,
                        onClick = { type = option },
                        shape = SegmentedButtonDefaults.itemShape(
                            index = index,
                            count = TransactionType.entries.size,
                        ),
                    ) { Text(option.title) }
                }
            }
            Text("Icon", style = MaterialTheme.typography.titleSmall)
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(CategoryIcons.availableNames) { icon ->
                    FilterChipLike(
                        selected = iconName == icon,
                        onClick = { iconName = icon },
                        label = icon,
                    )
                }
            }
            Text("Color", style = MaterialTheme.typography.titleSmall)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                PALETTE.forEach { color ->
                    val hex = CategoryIcons.hexFromColor(color)
                    Box(
                        modifier = Modifier
                            .size(34.dp)
                            .background(color, CircleShape)
                            .border(
                                width = if (colorHex == hex) 2.5.dp else 0.dp,
                                color = if (colorHex == hex)
                                    MaterialTheme.colorScheme.onSurface
                                else Color.Transparent,
                                shape = CircleShape,
                            )
                            .clickable { colorHex = hex },
                        contentAlignment = androidx.compose.ui.Alignment.Center,
                    ) {
                        if (colorHex == hex) {
                            Checkbox(
                                checked = true,
                                onCheckedChange = null,
                                colors = androidx.compose.material3.CheckboxDefaults.colors(
                                    checkedColor = Color.White,
                                ),
                                modifier = Modifier.size(24.dp),
                            )
                        }
                    }
                }
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                OutlinedButton(onClick = onDismiss, modifier = Modifier.weight(1f)) {
                    Text("Cancel")
                }
                FilledTonalButton(
                    onClick = {
                        if (name.trim().isEmpty()) return@FilledTonalButton
                        onSave(
                            if (category == null) {
                                Category(
                                    name = name.trim(),
                                    iconName = iconName,
                                    colorHex = colorHex,
                                    type = type,
                                )
                            } else {
                                category.copy(
                                    name = name.trim(),
                                    iconName = iconName,
                                    colorHex = colorHex,
                                    type = type,
                                )
                            },
                            category == null,
                        )
                    },
                    modifier = Modifier.weight(1f),
                ) { Text(if (category == null) "Add" else "Save") }
            }
        }
    }
}

@Composable
private fun FilterChipLike(selected: Boolean, onClick: () -> Unit, label: String) {
    androidx.compose.material3.FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label) },
    )
}

private val PALETTE = listOf(
    Color(0xFF34C759),
    Color(0xFFFF9500),
    Color(0xFF0A84FF),
    Color(0xFFBF5AF2),
    Color(0xFFFFD60A),
    Color(0xFFFF375F),
    Color(0xFFFF453A),
    Color(0xFF5E5CE6),
    Color(0xFF30D158),
    Color(0xFF64D2FF),
    Color(0xFF98989D),
)
