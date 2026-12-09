package pixelpulse.spendly.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.dp
import pixelpulse.spendly.domain.CategorySpending
import pixelpulse.spendly.domain.DailySpending
import pixelpulse.spendly.domain.MonthlyTotals
import kotlin.math.max

/** Pie chart of spending by category. */
@Composable
fun PieSpendChart(
    spending: List<CategorySpending>,
    colors: List<Color>,
    modifier: Modifier = Modifier,
) {
    val total = spending.sumOf { it.amountCents }
    Canvas(modifier = modifier.height(180.dp)) {
        if (total <= 0) return@Canvas
        var startAngle = -90f
        spending.forEachIndexed { index, item ->
            val sweep = item.amountCents.toFloat() / total * 360f
            drawArc(
                color = colors.getOrElse(index) { SpendlyColors.Accent },
                startAngle = startAngle,
                sweepAngle = sweep,
                useCenter = true,
                topLeft = Offset.Zero,
                size = Size(size.width, size.height),
            )
            startAngle += sweep
        }
    }
}

/** Simple vertical bar chart with optional labels under bars. */
@Composable
fun BarChart(
    values: List<Double>,
    labels: List<String>,
    colors: List<Color>,
    modifier: Modifier = Modifier,
) {
    val maxValue = (values.maxOrNull() ?: 0.0).coerceAtLeast(1.0)
    val baselineColor = MaterialTheme.colorScheme.outlineVariant
    Canvas(modifier = modifier.fillMaxWidth().height(200.dp)) {
        val count = values.size
        if (count == 0) return@Canvas
        val gap = size.width * 0.02f
        val barWidth = (size.width - gap * (count - 1)) / count
        // Baseline.
        drawLine(
            color = baselineColor,
            start = Offset(0f, size.height),
            end = Offset(size.width, size.height),
            strokeWidth = 1f,
        )
        values.forEachIndexed { index, value ->
            val height = (value / maxValue * size.height * 0.9f).toFloat()
            val left = index * (barWidth + gap)
            drawRoundRect(
                color = colors.getOrElse(index) { SpendlyColors.Accent },
                topLeft = Offset(left, size.height - height),
                size = Size(barWidth, height),
                cornerRadius = androidx.compose.ui.geometry.CornerRadius(3f, 3f),
            )
        }
    }
    if (labels.isNotEmpty()) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            labels.forEach { label ->
                Text(
                    label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

/** Grouped bars: two values per group (e.g. income vs expenses). */
@Composable
fun GroupedBarChart(
    groups: List<Pair<Double, Double>>,
    labels: List<String>,
    firstColor: Color,
    secondColor: Color,
    modifier: Modifier = Modifier,
) {
    val maxValue = groups.maxOfOrNull { max(it.first, it.second) } ?: 0.0
    val baselineColor = MaterialTheme.colorScheme.outlineVariant
    Canvas(modifier = modifier.fillMaxWidth().height(200.dp)) {
        val count = groups.size
        if (count == 0) return@Canvas
        val groupWidth = size.width / count
        val barWidth = groupWidth * 0.3f
        drawLine(
            color = baselineColor,
            start = Offset(0f, size.height),
            end = Offset(size.width, size.height),
            strokeWidth = 1f,
        )
        groups.forEachIndexed { index, (first, second) ->
            val groupLeft = index * groupWidth + groupWidth * 0.2f
            val firstHeight = (first / maxValue.coerceAtLeast(1.0) * size.height * 0.9f).toFloat()
            val secondHeight = (second / maxValue.coerceAtLeast(1.0) * size.height * 0.9f).toFloat()
            drawRoundRect(
                color = firstColor,
                topLeft = Offset(groupLeft, size.height - firstHeight),
                size = Size(barWidth, firstHeight),
                cornerRadius = androidx.compose.ui.geometry.CornerRadius(3f, 3f),
            )
            drawRoundRect(
                color = secondColor,
                topLeft = Offset(groupLeft + barWidth + groupWidth * 0.1f, size.height - secondHeight),
                size = Size(barWidth, secondHeight),
                cornerRadius = androidx.compose.ui.geometry.CornerRadius(3f, 3f),
            )
        }
    }
    if (labels.isNotEmpty()) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
        ) {
            labels.forEach { label ->
                Text(
                    label,
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

/** Line chart with a filled area under the line. */
@Composable
fun LineChart(
    values: List<Double>,
    lineColor: Color,
    modifier: Modifier = Modifier,
) {
    val minValue = values.minOrNull() ?: 0.0
    val maxValue = values.maxOrNull() ?: 1.0
    val range = (maxValue - minValue).coerceAtLeast(1.0)
    Canvas(modifier = modifier.fillMaxWidth().height(200.dp)) {
        if (values.size < 2) return@Canvas
        val stepX = size.width / (values.size - 1)
        val path = Path()
        values.forEachIndexed { index, value ->
            val x = index * stepX
            val y = size.height - ((value - minValue) / range * size.height * 0.85f).toFloat() - size.height * 0.05f
            if (index == 0) path.moveTo(x, y) else path.lineTo(x, y)
        }
        drawPath(
            path = path,
            color = lineColor,
            style = Stroke(width = 3f.dp.toPx(), cap = StrokeCap.Round),
        )
    }
}

/** Legend row: color dot + label + value. */
@Composable
fun LegendRow(
    color: Color,
    label: String,
    value: String,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .padding(vertical = 3.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Canvas(Modifier.height(10.dp).padding(top = 3.dp)) {
            drawCircle(color)
        }
        Text(label, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
        Text(
            value,
            style = MaterialTheme.typography.labelMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/** Horizontal progress rows for top categories. */
@Composable
fun TopCategoryRows(
    spending: List<CategorySpending>,
    formatter: (Long) -> String,
    color: Color,
) {
    val maxCents = spending.maxOfOrNull { it.amountCents } ?: 0
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        spending.forEach { item ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Text(
                    item.categoryName,
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.weight(1f),
                )
                Text(
                    formatter(item.amountCents),
                    style = MaterialTheme.typography.labelMedium,
                )
            }
            androidx.compose.material3.LinearProgressIndicator(
                progress = {
                    if (maxCents > 0) item.amountCents.toFloat() / maxCents else 0f
                },
                modifier = Modifier.fillMaxWidth(),
                color = color,
            )
        }
    }
}
