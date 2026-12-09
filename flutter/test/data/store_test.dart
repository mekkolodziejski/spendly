import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/data/import_export/csv_exporter.dart';
import 'package:spendly/data/import_export/json_backup_service.dart';
import 'package:spendly/data/models/budget.dart';
import 'package:spendly/data/models/category.dart';
import 'package:spendly/data/models/transaction.dart';
import 'package:spendly/data/persistence/spendly_store.dart';
import 'package:spendly/data/persistence/store_persistence.dart';
import 'package:spendly/domain/models/transaction_type.dart';

Future<SpendlyStore> makeStore() async {
  final store = await SpendlyStore.load(persistence: MemoryStorePersistence());
  return store;
}

Category makeCategory(String name) => Category(
      name: name,
      iconName: 'circle',
      colorHex: '#0A84FF',
      type: TransactionType.expense,
    );

Transaction makeTransaction({
  String description = 'Test',
  int cents = 1000,
  String? categoryId,
  DateTime? date,
}) {
  return Transaction(
    amountCents: cents,
    type: TransactionType.expense,
    currencyCode: 'USD',
    description: description,
    date: date ?? DateTime(2026, 12, 1),
    categoryId: categoryId,
  );
}

void main() {
  group('SpendlyStore seeding', () {
    test('seeds sample data on first launch', () async {
      final store = await makeStore();
      expect(store.categories, isNotEmpty);
      expect(store.transactions, isNotEmpty);
      expect(store.budgets, isNotEmpty);
      expect(store.overallBudget, isNotNull);
      expect(
        store.categories.where((c) => c.isSystem).length,
        store.categories.length,
      );
    });

    test('does not reseed when data already exists', () async {
      final persistence = MemoryStorePersistence();
      final store = await SpendlyStore.load(persistence: persistence);
      final count = store.transactions.length;
      final reloaded = await SpendlyStore.load(persistence: persistence);
      expect(reloaded.transactions.length, count);
    });
  });

  group('SpendlyStore transactions', () {
    test('add, update and delete', () async {
      final store = await makeStore();
      final transaction = makeTransaction();
      store.addTransaction(transaction);
      expect(store.transactionIdExists(transaction.id), isTrue);

      store.updateTransaction(
        transaction.copyWith(description: 'Updated'),
      );
      final updated =
          store.transactions.firstWhere((t) => t.id == transaction.id);
      expect(updated.description, 'Updated');

      store.deleteTransaction(transaction.id);
      expect(store.transactionIdExists(transaction.id), isFalse);
    });
  });

  group('SpendlyStore categories', () {
    test('custom categories can be deleted', () async {
      final store = await makeStore();
      final category = makeCategory('Custom');
      store.addCategory(category);
      final result = store.deleteCategory(category.id);
      expect(result, CategoryDeletionResult.deleted);
      expect(store.categoryIdExists(category.id), isFalse);
    });

    test('system categories are protected', () async {
      final store = await makeStore();
      final system = store.categories.firstWhere((c) => c.isSystem);
      final result = store.deleteCategory(system.id);
      expect(result, CategoryDeletionResult.systemProtected);
      expect(store.categoryIdExists(system.id), isTrue);
    });

    test('categories in use cannot be deleted', () async {
      final store = await makeStore();
      final category = makeCategory('In Use');
      store.addCategory(category);
      store.addTransaction(makeTransaction(categoryId: category.id));
      final result = store.deleteCategory(category.id);
      expect(result, CategoryDeletionResult.inUse);
      expect(store.categoryIdExists(category.id), isTrue);
    });

    test('deleting a category removes its budgets', () async {
      final store = await makeStore();
      final category = makeCategory('Budgeted');
      store.addCategory(category);
      store.addBudget(Budget(monthlyLimitCents: 10000, categoryId: category.id));
      store.deleteCategory(category.id);
      expect(
        store.budgets.where((b) => b.categoryId == category.id),
        isEmpty,
      );
    });
  });

  group('SpendlyStore settings', () {
    test('month start day is clamped to 1...28', () async {
      final store = await makeStore();
      store.setMonthStartDay(0);
      expect(store.settings.monthStartDay, 1);
      store.setMonthStartDay(99);
      expect(store.settings.monthStartDay, 28);
      store.setMonthStartDay(15);
      expect(store.settings.monthStartDay, 15);
    });
  });

  group('SpendlyStore reset', () {
    test('reset removes custom data and reseeds', () async {
      final store = await makeStore();
      final custom = makeCategory('Temp');
      store.addCategory(custom);
      store.addTransaction(makeTransaction());
      store.resetDemoData();
      expect(store.categoryIdExists(custom.id), isFalse);
      expect(store.transactions, isNotEmpty);
      expect(store.categories.any((c) => c.name == 'Groceries'), isTrue);
    });
  });

  group('CSV export', () {
    test('writes header and rows with escaping', () {
      final store = SpendlyStore.forTest();
      final category = makeCategory('Groceries, bulk');
      store.insertImportedCategory(category);
      store.insertImportedTransaction(makeTransaction(
        description: 'Weekly "shop"',
        categoryId: category.id,
      ));
      final csv = store.exportCsv();
      final lines = csv.split('\n');
      expect(lines.first, CSVExporter.header);
      expect(lines.length, 2);
      expect(lines[1], contains('"Weekly ""shop"""'));
      expect(lines[1], contains('"Groceries, bulk"'));
    });
  });

  group('JSON backup', () {
    test('round-trips through export and parse', () {
      final store = SpendlyStore.forTest();
      final category = makeCategory('Round Trip');
      store.insertImportedCategory(category);
      store.insertImportedTransaction(makeTransaction(categoryId: category.id));
      store.insertImportedBudget(
        Budget(monthlyLimitCents: 5000, categoryId: category.id),
      );

      final document = store.exportBackup();
      final parsed = JSONBackupService.parse(document);
      expect(parsed, isNotNull);
      expect(parsed!.categories.length, 1);
      expect(parsed.transactions.length, 1);
      expect(parsed.budgets.length, 1);
      expect(parsed.transactions.first.amountCents, 1000);
      expect(parsed.warnings, isEmpty);
    });

    test('rejects foreign documents', () {
      expect(JSONBackupService.parse({'format': 'other'}), isNull);
      expect(JSONBackupService.parse({'format': 'spendly.backup', 'version': 99}),
          isNull);
    });

    test('collects warnings for invalid entries', () {
      final document = {
        'format': 'spendly.backup',
        'version': 1,
        'categories': [
          {'id': 'c1', 'name': 'Valid', 'type': 'expense'},
          {'id': 'c2'}, // missing name/type
        ],
        'transactions': <dynamic>[],
        'budgets': <dynamic>[],
      };
      final parsed = JSONBackupService.parse(document);
      expect(parsed, isNotNull);
      expect(parsed!.categories.length, 1);
      expect(parsed.warnings, isNotEmpty);
    });
  });
}
