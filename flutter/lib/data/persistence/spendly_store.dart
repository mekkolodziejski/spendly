import 'package:flutter/foundation.dart' hide Category;

import '../../core/month_period.dart';
import '../../domain/models/transaction_type.dart';
import '../import_export/csv_exporter.dart';
import '../import_export/json_backup_service.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../sample_data_service.dart';
import 'store_persistence.dart';

enum AppAppearance {
  system,
  light,
  dark;

  static AppAppearance? fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

class AppSettings {
  String currencyCode;
  AppAppearance appearance;
  int monthStartDay;

  AppSettings({
    this.currencyCode = 'USD',
    this.appearance = AppAppearance.system,
    this.monthStartDay = 1,
  }) {
    monthStartDay = monthStartDay.clamp(
      MonthPeriod.minimumStartDay,
      MonthPeriod.maximumStartDay,
    );
  }

  Map<String, dynamic> toJson() => {
        'currencyCode': currencyCode,
        'appearance': appearance.name,
        'monthStartDay': monthStartDay,
      };

  static AppSettings fromJson(Map<String, dynamic>? json) {
    if (json == null) return AppSettings();
    return AppSettings(
      currencyCode: json['currencyCode'] as String? ?? 'USD',
      appearance: AppAppearance.fromName(json['appearance'] as String?) ??
          AppAppearance.system,
      monthStartDay: json['monthStartDay'] as int? ?? 1,
    );
  }
}

enum CategoryDeletionResult { deleted, systemProtected, inUse }

/// Single source of truth for app data. Holds categories, transactions,
/// budgets and settings; persists to JSON after every mutation.
class SpendlyStore extends ChangeNotifier {
  SpendlyStore._(this._persistence);

  final StorePersistence _persistence;

  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  List<Budget> _budgets = [];
  AppSettings _settings = AppSettings();
  bool _sampleDataSeeded = false;

  /// Loads the store from persistence and seeds demonstration data on first
  /// launch when the database is empty.
  static Future<SpendlyStore> load({StorePersistence? persistence}) async {
    final store = SpendlyStore._(
      persistence ?? await FileStorePersistence.create(),
    );
    await store._load();
    return store;
  }

  /// Synchronous store backed by memory, for unit tests.
  @visibleForTesting
  static SpendlyStore forTest() =>
      SpendlyStore._(MemoryStorePersistence());

  Future<void> _load() async {
    final data = await _persistence.read();
    if (data != null) {
      _settings = AppSettings.fromJson(data['settings'] as Map<String, dynamic>?);
      _sampleDataSeeded = data['sampleDataSeeded'] == true;
      _categories = _decodeList(data['categories'], Category.fromJson);
      _transactions = _decodeList(data['transactions'], Transaction.fromJson);
      _budgets = _decodeList(data['budgets'], Budget.fromJson);
    }
    if (!_sampleDataSeeded && _categories.isEmpty && _transactions.isEmpty) {
      SampleDataService.seed(
        categories: _categories,
        transactions: _transactions,
        budgets: _budgets,
        currencyCode: _settings.currencyCode,
      );
      _sampleDataSeeded = true;
      await _persist();
    }
    notifyListeners();
  }

  List<T> _decodeList<T>(
    dynamic raw,
    T? Function(Map<String, dynamic>) decode,
  ) {
    if (raw is! List) return [];
    return [
      for (final element in raw)
        if (element is Map<String, dynamic>) ?decode(element),
    ];
  }

  Future<void> _persist() => _persistence.write({
        'version': 1,
        'sampleDataSeeded': _sampleDataSeeded,
        'settings': _settings.toJson(),
        'categories': _categories.map((c) => c.toJson()).toList(),
        'transactions': _transactions.map((t) => t.toJson()).toList(),
        'budgets': _budgets.map((b) => b.toJson()).toList(),
      });

  void _changed() {
    notifyListeners();
    _persist();
  }

  // MARK: - Reads

  List<Transaction> get transactions => List.unmodifiable(_transactions);
  List<Category> get categories => List.unmodifiable(_categories);
  List<Budget> get budgets => List.unmodifiable(_budgets);
  AppSettings get settings => _settings;

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  Category? findCategory(String name, TransactionType type) {
    final lowered = name.toLowerCase();
    for (final category in _categories) {
      if (category.type == type && category.name.toLowerCase() == lowered) {
        return category;
      }
    }
    return null;
  }

  List<Transaction> transactionsInPeriod(MonthPeriod period) =>
      _transactions.where((t) => period.contains(t.date)).toList();

  Budget? get overallBudget {
    for (final budget in _budgets) {
      if (budget.isOverall) return budget;
    }
    return null;
  }

  List<Budget> get categoryBudgets =>
      _budgets.where((b) => !b.isOverall).toList();

  bool transactionIdExists(String id) =>
      _transactions.any((t) => t.id == id);

  bool categoryIdExists(String id) => _categories.any((c) => c.id == id);

  bool budgetIdExists(String id) => _budgets.any((b) => b.id == id);

  // MARK: - Transactions

  void addTransaction(Transaction transaction) {
    _transactions.add(transaction);
    _changed();
  }

  void updateTransaction(Transaction updated) {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index >= 0) {
      _transactions[index] = updated;
      _changed();
    }
  }

  void deleteTransaction(String id) {
    _transactions.removeWhere((t) => t.id == id);
    _changed();
  }

  // MARK: - Categories

  void addCategory(Category category) {
    _categories.add(category);
    _changed();
  }

  void updateCategory(Category updated) {
    final index = _categories.indexWhere((c) => c.id == updated.id);
    if (index >= 0) {
      _categories[index] = updated;
      _changed();
    }
  }

  /// Deletes a custom category that is not referenced by transactions.
  /// Attached budgets are removed as well.
  CategoryDeletionResult deleteCategory(String id) {
    final category = categoryById(id);
    if (category == null) return CategoryDeletionResult.deleted;
    if (category.isSystem) return CategoryDeletionResult.systemProtected;
    if (_transactions.any((t) => t.categoryId == id)) {
      return CategoryDeletionResult.inUse;
    }
    _budgets.removeWhere((b) => b.categoryId == id);
    _categories.removeWhere((c) => c.id == id);
    _changed();
    return CategoryDeletionResult.deleted;
  }

  // MARK: - Budgets

  void addBudget(Budget budget) {
    _budgets.add(budget);
    _changed();
  }

  void updateBudget(Budget updated) {
    final index = _budgets.indexWhere((b) => b.id == updated.id);
    if (index >= 0) {
      _budgets[index] = updated;
      _changed();
    }
  }

  void deleteBudget(String id) {
    _budgets.removeWhere((b) => b.id == id);
    _changed();
  }

  // MARK: - Settings

  void setCurrencyCode(String code) {
    if (_settings.currencyCode == code) return;
    _settings.currencyCode = code;
    _changed();
  }

  void setAppearance(AppAppearance appearance) {
    if (_settings.appearance == appearance) return;
    _settings.appearance = appearance;
    _changed();
  }

  void setMonthStartDay(int day) {
    final clamped = day.clamp(
      MonthPeriod.minimumStartDay,
      MonthPeriod.maximumStartDay,
    );
    if (_settings.monthStartDay == clamped) return;
    _settings.monthStartDay = clamped;
    _changed();
  }

  // MARK: - Import / export / reset

  String exportCsv() => CSVExporter.export(_transactions, this);

  Map<String, dynamic> exportBackup() =>
      JSONBackupService.exportFrom(transactions: _transactions, categories: _categories, budgets: _budgets);

  /// Applies internal mutations used by the backup importer.
  void insertImportedCategory(Category category) => _categories.add(category);

  void insertImportedTransaction(Transaction transaction) =>
      _transactions.add(transaction);

  void insertImportedBudget(Budget budget) => _budgets.add(budget);

  void finishImport() => _changed();

  /// Removes transactions, budgets and custom categories, then reseeds.
  void resetDemoData() {
    _transactions.clear();
    _budgets.clear();
    _categories.removeWhere((c) => !c.isSystem);
    SampleDataService.seed(
      categories: _categories,
      transactions: _transactions,
      budgets: _budgets,
      currencyCode: _settings.currencyCode,
    );
    _sampleDataSeeded = true;
    _changed();
  }
}