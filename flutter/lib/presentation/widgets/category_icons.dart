import 'package:flutter/material.dart';

/// Maps the stored icon names to Material icons (Flutter equivalents of the
/// SF Symbols used by the iOS build).
class CategoryIcons {
  const CategoryIcons._();

  static const Map<String, IconData> _icons = {
    'groceries': Icons.shopping_cart_outlined,
    'restaurant': Icons.restaurant_outlined,
    'transport': Icons.directions_bus_outlined,
    'housing': Icons.home_outlined,
    'utilities': Icons.bolt_outlined,
    'entertainment': Icons.movie_outlined,
    'health': Icons.favorite_outline,
    'shopping': Icons.shopping_bag_outlined,
    'other': Icons.more_horiz,
    'salary': Icons.payments_outlined,
    'freelance': Icons.laptop_mac_outlined,
    'investments': Icons.trending_up,
    'otherIncome': Icons.savings_outlined,
    'circle': Icons.circle_outlined,
  };

  static IconData iconFor(String name) => _icons[name] ?? Icons.circle_outlined;

  /// All selectable icon names, for the category editor.
  static const List<String> availableNames = [
    'groceries',
    'restaurant',
    'transport',
    'housing',
    'utilities',
    'entertainment',
    'health',
    'shopping',
    'salary',
    'freelance',
    'investments',
    'other',
    'otherIncome',
    'circle',
  ];

  static Color colorFromHex(String hex) {
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? const Color(0xFF0A84FF) : Color(parsed);
  }

  static String hexFromColor(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
