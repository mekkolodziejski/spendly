package pixelpulse.spendly.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.DirectionsBus
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Laptop
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.Payments
import androidx.compose.material.icons.rounded.Restaurant
import androidx.compose.material.icons.rounded.Savings
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material.icons.rounded.ShoppingCart
import androidx.compose.material.icons.rounded.TrendingUp
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.core.CurrencyFormatter
import pixelpulse.spendly.data.Category
import pixelpulse.spendly.data.Transaction
import pixelpulse.spendly.domain.TransactionType
import java.time.format.DateTimeFormatter

/** Maps stored icon names to Material icons. */
object CategoryIcons {
    private val icons: Map<String, ImageVector> = mapOf(
        "groceries" to Icons.Rounded.ShoppingCart,
        "restaurant" to Icons.Rounded.Restaurant,
        "transport" to Icons.Rounded.DirectionsBus,
        "housing" to Icons.Rounded.Home,
        "utilities" to Icons.Rounded.Bolt,
        "entertainment" to Icons.Rounded.Movie,
        "health" to Icons.Rounded.Favorite,
        "shopping" to Icons.Rounded.ShoppingBag,
        "other" to Icons.Rounded.MoreHoriz,
        "salary" to Icons.Rounded.Payments,
        "freelance" to Icons.Rounded.Laptop,
        "investments" to Icons.Rounded.TrendingUp,
        "otherIncome" to Icons.Rounded.Savings,
        "circle" to Icons.Rounded.TrendingUp,
    )

    val availableNames: List<String> = icons.keys.toList()

    fun iconFor(name: String): ImageVector = icons[name] ?: Icons.Rounded.TrendingUp

    fun colorFromHex(hex: String): Color {
        var value = hex.removePrefix("#")
        if (value.length == 6) value = "FF$value"
        val parsed = value.toLongOrNull(16) ?: return SpendlyColors.Accent
        return Color(parsed)
    }

    fun hexFromColor(color: Color): String {
        val rgb = color.toArgb() and 0xFFFFFF
        return "#%06X".format(rgb)
    }
}

@Composable
fun CategoryBadge(category: Category?, modifier: Modifier = Modifier) {
    val color = category?.let { CategoryIcons.colorFromHex(it.colorHex) }
        ?: MaterialTheme.colorScheme.secondary
    Box(
        modifier = modifier
            .size(42.dp)
            .background(color.copy(alpha = 0.15f), CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        Icon(
            imageVector = category?.let { CategoryIcons.iconFor(it.iconName) }
                ?: Icons.Rounded.MoreHoriz,
            contentDescription = null,
            tint = color,
            modifier = Modifier.size(22.dp),
        )
    }
}

private val ROW_DATE_FORMAT = DateTimeFormatter.ofPattern("MMM d")

private fun Modifier.clickableRow(onClick: () -> Unit): Modifier =
    this.clickable(onClick = onClick)

@Composable
fun TransactionRow(
    transaction: Transaction,
    category: Category?,
    formatter: CurrencyFormatter,
    onClick: () -> Unit,
) {
    val isIncome = transaction.type == TransactionType.INCOME
    ListItem(
        modifier = Modifier.clickableRow(onClick),
        headlineContent = {
            Text(
                transaction.description,
                maxLines = 1,
                style = MaterialTheme.typography.bodyLarge,
            )
        },
        supportingContent = {
            Text(
                ROW_DATE_FORMAT.format(transaction.date),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        },
        leadingContent = { CategoryBadge(category) },
        trailingContent = {
            Text(
                "${if (isIncome) "+" else "-"}${formatter.format(transaction.amountCents)}",
                style = MaterialTheme.typography.titleMedium,
                color = if (isIncome) SpendlyColors.Income
                else MaterialTheme.colorScheme.onSurface,
            )
        },
    )
}

/** Small pill showing a category name with its icon and color. */
@Composable
fun CategoryChip(category: Category) {
    val color = CategoryIcons.colorFromHex(category.colorHex)
    Row(
        modifier = Modifier
            .background(color.copy(alpha = 0.15f), MaterialTheme.shapes.small)
            .padding(horizontal = 10.dp, vertical = 5.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp),
    ) {
        Icon(
            CategoryIcons.iconFor(category.iconName),
            contentDescription = null,
            tint = color,
            modifier = Modifier.size(14.dp),
        )
        Text(
            category.name,
            style = MaterialTheme.typography.labelMedium,
            color = color,
        )
    }
}

