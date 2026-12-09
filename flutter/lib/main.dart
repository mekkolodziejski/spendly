import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/persistence/spendly_store.dart';
import 'presentation/app_state.dart';
import 'presentation/features/analytics/analytics_screen.dart';
import 'presentation/features/budgets/budgets_screen.dart';
import 'presentation/features/dashboard/dashboard_screen.dart';
import 'presentation/features/settings/settings_screen.dart';
import 'presentation/features/transactions/transactions_screen.dart';
import 'presentation/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SpendlyStore.load();
  runApp(SpendlyApp(store: store));
}

class SpendlyApp extends StatelessWidget {
  const SpendlyApp({super.key, required this.store});

  final SpendlyStore store;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SpendlyStore>.value(
      value: store,
      child: ChangeNotifierProvider<AppState>(
        create: (_) => AppState(store),
        child: Consumer<SpendlyStore>(
          builder: (context, store, _) {
            final themeMode = switch (store.settings.appearance) {
              AppAppearance.system => ThemeMode.system,
              AppAppearance.light => ThemeMode.light,
              AppAppearance.dark => ThemeMode.dark,
            };
            return MaterialApp(
              title: 'Spendly',
              debugShowCheckedModeBanner: false,
              theme: SpendlyTheme.light(),
              darkTheme: SpendlyTheme.dark(),
              themeMode: themeMode,
              home: const RootShell(),
            );
          },
        ),
      ),
    );
  }
}

/// Bottom navigation shell with the five main tabs.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const List<Widget> _screens = [
    DashboardScreen(),
    TransactionsScreen(),
    BudgetsScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Budgets',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
