import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "square.grid.2x2.fill") }

            TransactionListView()
                .tabItem { Label("Transactions", systemImage: "list.bullet.rectangle.portrait.fill") }

            BudgetsView()
                .tabItem { Label("Budgets", systemImage: "chart.pie.fill") }

            AnalyticsView()
                .tabItem { Label("Analytics", systemImage: "chart.bar.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}