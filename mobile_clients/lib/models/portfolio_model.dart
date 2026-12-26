import 'package:equatable/equatable.dart';

/// Portfolio item showcasing completed artisan work stored in `portfolio` table.
class PortfolioModel extends Equatable {
  final String id;
  final String artisanId;
  final String title;
  final String description;

  /// First image. Kept for the `image_url` column, which is NOT NULL and is
  /// what older rows (and the companion app) read.
  final String imageUrl;

  /// Every image on this item, first one included.
  final List<String> imageUrls;

  final String? categoryId;
  final DateTime createdAt;

  const PortfolioModel({
    required this.id,
    required this.artisanId,
    required this.title,
    this.description = '',
    required this.imageUrl,
    this.imageUrls = const [],
    this.categoryId,
    required this.createdAt,
  });

  /// All images, falling back to the single [imageUrl] for rows saved before
  /// multi-image support existed.
  List<String> get allImages => imageUrls.isNotEmpty
      ? imageUrls
      : (imageUrl.isEmpty ? const [] : [imageUrl]);

  bool get hasMultipleImages => allImages.length > 1;

  factory PortfolioModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    final single = (map['image_url'] ?? map['imageUrl'] as String?) ?? '';
    final many = List<String>.from(
      map['image_urls'] ?? map['imageUrls'] ?? const [],
    ).where((u) => u.isNotEmpty).toList();

    return PortfolioModel(
      id: docId,
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: single,
      // Older rows only have the single column — treat it as a one-image set.
      imageUrls: many.isNotEmpty
          ? many
          : (single.isEmpty ? const [] : [single]),
      categoryId: (map['category_id'] ?? map['categoryId']) as String?,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'artisan_id': artisanId,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'image_urls': imageUrls.isNotEmpty ? imageUrls : [imageUrl],
      'category_id': categoryId,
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
  List<Object?> get props => [id, artisanId, imageUrl];
}

/// Favourite artisan relationship for a client stored in `favorites` table.
class FavoriteModel extends Equatable {
  final String id;
  final String clientId;
  final String artisanId;
  final DateTime createdAt;

  const FavoriteModel({
    required this.id,
    required this.clientId,
    required this.artisanId,
    required this.createdAt,
  });

  factory FavoriteModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? '').toString();

    return FavoriteModel(
      id: docId,
      clientId: (map['client_id'] ?? map['clientId'] as String?) ?? '',
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? '',
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'client_id': clientId,
      'artisan_id': artisanId,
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
  List<Object?> get props => [id, clientId, artisanId];
}

/// Admin / system activity log entry stored in `activity_logs` table.
class ActivityLogModel extends Equatable {
  final String id;
  final String actorId;
  final String actorName;
  final String action;
  final String targetType;
  final String? targetId;
  final String description;
  final DateTime createdAt;

  const ActivityLogModel({
    required this.id,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.targetType,
    this.targetId,
    required this.description,
    required this.createdAt,
  });

  factory ActivityLogModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? '').toString();

    final details =
        (map['details'] as Map?)?.cast<String, dynamic>() ?? const {};

    return ActivityLogModel(
      id: docId,
      actorId: (map['user_id'] ?? map['actorId'] as String?) ?? '',
      actorName: (details['actorName'] ?? map['actor_name'] as String?) ?? '',
      action: map['action'] as String? ?? '',
      targetType:
          (details['targetType'] ?? map['target_type'] as String?) ?? '',
      targetId: (details['targetId'] ?? map['target_id']) as String?,
      description:
          (details['description'] ?? map['description'] as String?) ?? '',
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': actorId,
      'action': action,
      'details': {
        'actorName': actorName,
        'targetType': targetType,
        'targetId': targetId,
        'description': description,
      },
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
  List<Object?> get props => [id, action, createdAt];
}
