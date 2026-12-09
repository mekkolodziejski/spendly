package pixelpulse.spendly.ui.screens

import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Dashboard
import androidx.compose.material.icons.rounded.Insights
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.Savings
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument

object Routes {
    const val DASHBOARD = "dashboard"
    const val TRANSACTIONS = "transactions"
    const val BUDGETS = "budgets"
    const val ANALYTICS = "analytics"
    const val SETTINGS = "settings"
    const val CATEGORIES = "categories"
    const val EDITOR = "editor?transactionId={transactionId}"
    const val DETAILS = "details/{transactionId}"

    fun editor(transactionId: String? = null): String =
        if (transactionId == null) "editor" else "editor?transactionId=$transactionId"

    fun details(transactionId: String): String = "details/$transactionId"
}

private data class Tab(
    val route: String,
    val label: String,
    val icon: ImageVector,
)

private val TABS = listOf(
    Tab(Routes.DASHBOARD, "Dashboard", Icons.Rounded.Dashboard),
    Tab(Routes.TRANSACTIONS, "Transactions", Icons.Rounded.ReceiptLong),
    Tab(Routes.BUDGETS, "Budgets", Icons.Rounded.Savings),
    Tab(Routes.ANALYTICS, "Analytics", Icons.Rounded.Insights),
    Tab(Routes.SETTINGS, "Settings", Icons.Rounded.Settings),
)

@Composable
fun RootScreen(navController: NavHostController = rememberNavController()) {
    val backStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = backStackEntry?.destination?.route
    val showBottomBar = TABS.any { it.route == currentRoute }

    Scaffold(
        // The inner screens own their top bars and consume the status bar
        // inset themselves; the outer shell must not add it twice.
        contentWindowInsets = WindowInsets(0),
        bottomBar = {
            if (showBottomBar) {
                NavigationBar {
                    TABS.forEach { tab ->
                        NavigationBarItem(
                            selected = currentRoute == tab.route,
                            onClick = {
                                navController.navigate(tab.route) {
                                    popUpTo(Routes.DASHBOARD) { saveState = true }
                                    launchSingleTop = true
                                    restoreState = true
                                }
                            },
                            icon = { Icon(tab.icon, contentDescription = tab.label) },
                            label = { Text(tab.label, maxLines = 1) },
                        )
                    }
                }
            }
        },
    ) { padding ->
        NavHost(
            navController = navController,
            startDestination = Routes.DASHBOARD,
            modifier = Modifier.padding(padding),
        ) {
            composable(Routes.DASHBOARD) {
                DashboardScreen(
                    onOpenTransaction = { navController.navigate(Routes.details(it)) },
                )
            }
            composable(Routes.TRANSACTIONS) {
                TransactionsScreen(
                    onOpenCategories = { navController.navigate(Routes.CATEGORIES) },
                    onOpenEditor = { navController.navigate(Routes.editor()) },
                    onOpenDetails = { navController.navigate(Routes.details(it)) },
                )
            }
            composable(Routes.BUDGETS) { BudgetsScreen() }
            composable(Routes.ANALYTICS) { AnalyticsScreen() }
            composable(Routes.SETTINGS) { SettingsScreen() }
            composable(Routes.CATEGORIES) { CategoriesScreen() }
            composable(
                Routes.EDITOR,
                arguments = listOf(
                    navArgument("transactionId") {
                        type = NavType.StringType
                        nullable = true
                        defaultValue = null
                    }
                ),
            ) { entry ->
                TransactionEditorScreen(
                    transactionId = entry.arguments?.getString("transactionId"),
                    onDone = { navController.popBackStack() },
                )
            }
            composable(
                Routes.DETAILS,
                arguments = listOf(navArgument("transactionId") { type = NavType.StringType }),
            ) { entry ->
                TransactionDetailsScreen(
                    transactionId = entry.arguments?.getString("transactionId").orEmpty(),
                    onBack = { navController.popBackStack() },
                    onEdit = {
                        navController.navigate(
                            Routes.editor(entry.arguments?.getString("transactionId"))
                        )
                    },
                )
            }
        }
    }
}
