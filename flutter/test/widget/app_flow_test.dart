import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/data/persistence/spendly_store.dart';
import 'package:spendly/data/persistence/store_persistence.dart';
import 'package:spendly/main.dart';

Future<SpendlyStore> seededStore() =>
    SpendlyStore.load(persistence: MemoryStorePersistence());

Future<void> pumpApp(WidgetTester tester, SpendlyStore store) async {
  // Tall viewport so the transaction editor form fits without scrolling.
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(SpendlyApp(store: store));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dashboard shows balance and sample data', (tester) async {
    final store = await seededStore();
    await pumpApp(tester, store);

    expect(find.text('Total balance'), findsOneWidget);
    expect(find.text('Recent transactions'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expenses'), findsOneWidget);
    // Sample data is seeded, so the recent list is not empty.
    expect(find.byType(ListTile), findsWidgets);
  });

  testWidgets('bottom navigation switches tabs', (tester) async {
    final store = await seededStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Search description, notes, category…'), findsOneWidget);

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Category budgets'), findsOneWidget);

    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('Spending by category'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Currency'), findsOneWidget);
  });

  testWidgets('adding a transaction through the editor updates the list',
      (tester) async {
    final store = await seededStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();

    final initialCount = store.transactions.length;

    // Open the editor.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('New Transaction'), findsOneWidget);

    // Fill in the form.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '42.50',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Description'),
      'Widget test purchase',
    );
    // Pick the first expense category chip.
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Transaction'));
    await tester.pumpAndSettle();

    expect(store.transactions.length, initialCount + 1);
    final added =
        store.transactions.firstWhere((t) => t.description == 'Widget test purchase');
    expect(added.amountCents, 4250);

    // The snackbar confirms the save.
    expect(find.text('Transaction added.'), findsOneWidget);
  });

  testWidgets('editor validation blocks empty input', (tester) async {
    final store = await seededStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    final initialCount = store.transactions.length;
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Transaction'));
    await tester.pumpAndSettle();

    expect(find.text('Enter an amount.'), findsWidgets);
    expect(store.transactions.length, initialCount);
  });

  testWidgets('transactions list responds to search', (tester) async {
    final store = await seededStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'Monthly salary',
    );
    await tester.pumpAndSettle();

    expect(find.text('Monthly salary'), findsWidgets);
    // Unrelated descriptions are filtered out.
    expect(find.text('Rent'), findsNothing);
  });
}
