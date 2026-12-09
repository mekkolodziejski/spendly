import 'package:uuid/uuid.dart';

import '../../domain/models/transaction_type.dart';

/// A transaction category. System categories ship with the app and cannot be
/// deleted; custom categories can be edited and deleted safely.
class Category {
  Category({
    String? id,
    required this.name,
    required this.iconName,
    required this.colorHex,
    required this.type,
    this.isSystem = false,
  }) : id = id ?? const Uuid().v4();

  final String id;
  final String name;
  final String iconName;
  final String colorHex;
  final TransactionType type;
  final bool isSystem;

  Category copyWith({
    String? name,
    String? iconName,
    String? colorHex,
    TransactionType? type,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      type: type ?? this.type,
      isSystem: isSystem,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'symbolName': iconName,
        'colorHex': colorHex,
        'type': type.name,
        'isSystem': isSystem,
      };

  static Category? fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final name = json['name'] as String?;
    final type = TransactionType.fromName(json['type'] as String?);
    if (id == null || name == null || type == null) return null;
    return Category(
      id: id,
      name: name,
      iconName: (json['symbolName'] ?? json['iconName'] ?? 'circle') as String,
      colorHex: (json['colorHex'] ?? '#0A84FF') as String,
      type: type,
      isSystem: json['isSystem'] == true,
    );
  }
}