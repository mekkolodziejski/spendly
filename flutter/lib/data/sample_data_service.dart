import 'models/budget.dart';
import 'models/category.dart';
import 'models/transaction.dart';
import '../../domain/models/transaction_type.dart';

/// Small deterministic pseudo-random generator (LCG) for reproducible
/// sample data.
class SeededRandom {
  SeededRandom(this.seed);

  final int seed;
  int _state = 0;

  int next() {
    _state = (_state * 6364136223846793005 + 1442695040888963407) & 0x7FFFFFFFFFFFFFFF;
    return _state;
  }

  int intInRange(int lower, int upper) {
    if (lower >= upper) return lower;
    final span = upper - lower + 1;
    return lower + next() % span;
  }
}

/// Provides default categories and demonstration data.
class SampleDataService {
  const SampleDataService._();

  static List<Category> defaultCategories() => [
        Category(name: 'Groceries', iconName: 'groceries', colorHex: '#34C759', type: TransactionType.expense, isSystem: true),
        Category(name: 'Restaurants', iconName: 'restaurant', colorHex: '#FF9500', type: TransactionType.expense, isSystem: true),
        Category(name: 'Transport', iconName: 'transport', colorHex: '#0A84FF', type: TransactionType.expense, isSystem: true),
        Category(name: 'Housing', iconName: 'housing', colorHex: '#BF5AF2', type: TransactionType.expense, isSystem: true),
        Category(name: 'Utilities', iconName: 'utilities', colorHex: '#FFD60A', type: TransactionType.expense, isSystem: true),
        Category(name: 'Entertainment', iconName: 'entertainment', colorHex: '#FF375F', type: TransactionType.expense, isSystem: true),
        Category(name: 'Health', iconName: 'health', colorHex: '#FF453A', type: TransactionType.expense, isSystem: true),
        Category(name: 'Shopping', iconName: 'shopping', colorHex: '#5E5CE6', type: TransactionType.expense, isSystem: true),
        Category(name: 'Other', iconName: 'other', colorHex: '#98989D', type: TransactionType.expense, isSystem: true),
        Category(name: 'Salary', iconName: 'salary', colorHex: '#30D158', type: TransactionType.income, isSystem: true),
        Category(name: 'Freelance', iconName: 'freelance', colorHex: '#64D2FF', type: TransactionType.income, isSystem: true),
        Category(name: 'Investments', iconName: 'investments', colorHex: '#0A84FF', type: TransactionType.income, isSystem: true),
        Category(name: 'Other Income', iconName: 'otherIncome', colorHex: '#98989D', type: TransactionType.income, isSystem: true),
      ];

  /// Seeds four months of deterministic demonstration activity.
  /// Mutates the provided lists in place.
  static void seed({
    required List<Category> categories,
    required List<Transaction> transactions,
    required List<Budget> budgets,
    required String currencyCode,
    DateTime? today,
  }) {
    categories.addAll(defaultCategories());
    final byName = <String, Category>{
      for (final category in categories) category.name: category,
    };

    transactions.addAll(
      sampleTransactions(
        byName: byName,
        currencyCode: currencyCode,
        today: today ?? DateTime.now(),
      ),
    );

    if (byName['Groceries'] case final groceries?) {
      budgets.add(Budget(monthlyLimitCents: 60000, categoryId: groceries.id));
    }
    if (byName['Restaurants'] case final restaurants?) {
      budgets.add(Budget(monthlyLimitCents: 30000, categoryId: restaurants.id));
    }
    if (byName['Transport'] case final transport?) {
      budgets.add(Budget(monthlyLimitCents: 25000, categoryId: transport.id));
    }
    budgets.add(Budget(monthlyLimitCents: 300000));
  }

  static List<Transaction> sampleTransactions({
    required Map<String, Category> byName,
    required String currencyCode,
    required DateTime today,
  }) {
    final result = <Transaction>[];
    final random = SeededRandom(42);

    void add(
      String name,
      TransactionType type,
      int day,
      int monthOffset,
      int amountLower,
      int amountUpper,
      String description, {
      String? notes,
    }) {
      final category = byName[name];
      if (category == null) return;
      final date = _dateInMonth(today, day, monthOffset);
      if (date == null || date.isAfter(today)) return;
      final cents = random.intInRange(amountLower, amountUpper) * 100;
      result.add(Transaction(
        amountCents: cents,
        type: type,
        currencyCode: currencyCode,
        description: description,
        date: date,
        notes: notes,
        categoryId: category.id,
      ));
    }

    for (var monthOffset = 0; monthOffset <= 3; monthOffset++) {
      add('Salary', TransactionType.income, 1, monthOffset, 5100, 5300, 'Monthly salary');
      if (monthOffset.isEven) {
        add('Freelance', TransactionType.income, 14, monthOffset, 600, 1100, 'Freelance project');
      }
      if (monthOffset == 1) {
        add('Investments', TransactionType.income, 20, monthOffset, 120, 340, 'Dividend payout');
      }

      add('Housing', TransactionType.expense, 1, monthOffset, 1200, 1200, 'Rent');
      add('Utilities', TransactionType.expense, 5, monthOffset, 120, 190, 'Electricity & water');

      for (final day in [3, 9, 16, 23, 28]) {
        add('Groceries', TransactionType.expense, day, monthOffset, 35, 130, 'Grocery run');
      }
      for (final day in [5, 12, 19, 26]) {
        add('Restaurants', TransactionType.expense, day, monthOffset, 15, 80, 'Eating out');
      }
      for (final day in [2, 8, 15, 21, 27]) {
        add('Transport', TransactionType.expense, day, monthOffset, 4, 38, 'Transit & fuel');
      }
      for (final day in [7, 20]) {
        add('Entertainment', TransactionType.expense, day, monthOffset, 12, 48, 'Movies & games');
      }
      for (final day in [11, 24]) {
        add('Shopping', TransactionType.expense, day, monthOffset, 25, 160, 'Shopping');
      }
      if (monthOffset.isOdd) {
        add('Health', TransactionType.expense, 17, monthOffset, 40, 95, 'Pharmacy', notes: 'Repeat prescription');
      }
    }

    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  static DateTime? _dateInMonth(DateTime today, int day, int monthOffset) {
    final anchor = DateTime(today.year, today.month - monthOffset, 1);
    final daysInMonth = DateTime(anchor.year, anchor.month + 1, 0).day;
    return DateTime(anchor.year, anchor.month, day.clamp(1, daysInMonth), 12);
  }
}