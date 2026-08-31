import 'package:equatable/equatable.dart';

/// Service category record in the `categories` table.
class CategoryModel extends Equatable {
  final String id;
  final String name;
  final String icon;
  final String? description;
  final bool isActive;
  final int artisanCount;
  final int sortOrder;
  final DateTime createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    this.description,
    this.isActive = true,
    this.artisanCount = 0,
    this.sortOrder = 0,
    required this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? '').toString();

    return CategoryModel(
      id: docId,
      name: map['name'] as String? ?? '',
      icon: (map['icon_name'] ?? map['icon'] as String?) ?? 'handyman',
      description: map['description'] as String?,
      isActive: (map['is_active'] ?? map['isActive']) as bool? ?? true,
      artisanCount: (map['artisan_count'] ?? map['artisanCount']) as int? ?? 0,
      sortOrder: (map['sort_order'] ?? map['sortOrder']) as int? ?? 0,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon_name': icon,
      'description': description,
      'is_active': isActive,
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, name, isActive];
}
