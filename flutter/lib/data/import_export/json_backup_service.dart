import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';

class BackupImportResult {
  final int importedTransactions;
  final int importedCategories;
  final int importedBudgets;
  final List<String> warnings;

  const BackupImportResult({
    this.importedTransactions = 0,
    this.importedCategories = 0,
    this.importedBudgets = 0,
    this.warnings = const [],
  });
}

/// Builds and validates the JSON backup format used by export/import.
class JSONBackupService {
  const JSONBackupService._();

  static const int formatVersion = 1;

  static Map<String, dynamic> exportFrom({
    required List<Transaction> transactions,
    required List<Category> categories,
    required List<Budget> budgets,
  }) {
    return {
      'format': 'spendly.backup',
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'transactions': transactions.map((t) => t.toJson()).toList(),
      'budgets': budgets.map((b) => b.toJson()).toList(),
    };
  }

  /// Validates a decoded backup document. Returns null when the document is
  /// not a Spendly backup, otherwise the parsed collections plus warnings
  /// for skipped invalid entries.
  static ParsedBackup? parse(Map<String, dynamic> document) {
    if (document['format'] != 'spendly.backup') return null;
    final version = document['version'];
    if (version is! int || version > formatVersion) return null;

    final warnings = <String>[];
    final categories = <Category>[];
    final transactions = <Transaction>[];
    final budgets = <Budget>[];

    final rawCategories = document['categories'];
    if (rawCategories is List) {
      for (final element in rawCategories) {
        if (element is Map<String, dynamic>) {
          final category = Category.fromJson(element);
          if (category != null) {
            categories.add(category);
          } else {
            warnings.add('Skipped an invalid category entry.');
          }
        }
      }
    }

    final rawTransactions = document['transactions'];
    if (rawTransactions is List) {
      for (final element in rawTransactions) {
        if (element is Map<String, dynamic>) {
          final transaction = Transaction.fromJson(element);
          if (transaction != null) {
            transactions.add(transaction);
          } else {
            warnings.add('Skipped an invalid transaction entry.');
          }
        }
      }
    }

    final rawBudgets = document['budgets'];
    if (rawBudgets is List) {
      for (final element in rawBudgets) {
        if (element is Map<String, dynamic>) {
          final budget = Budget.fromJson(element);
          if (budget != null) {
            budgets.add(budget);
          } else {
            warnings.add('Skipped an invalid budget entry.');
          }
        }
      }
    }

    return ParsedBackup(
      categories: categories,
      transactions: transactions,
      budgets: budgets,
      warnings: warnings,
    );
  }
}

class ParsedBackup {
  final List<Category> categories;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<String> warnings;

  const ParsedBackup({
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.warnings,
  });
}
