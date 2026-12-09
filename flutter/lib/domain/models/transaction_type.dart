/// Transaction kind. Income counts positively, expenses negatively.
enum TransactionType {
  income('Income'),
  expense('Expense');

  const TransactionType(this.title);

  final String title;

  bool get isCredit => this == TransactionType.income;

  static TransactionType? fromName(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}