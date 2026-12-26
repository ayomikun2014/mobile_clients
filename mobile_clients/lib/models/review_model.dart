import 'package:equatable/equatable.dart';

/// Client review of an artisan stored in the `reviews` table.
class ReviewModel extends Equatable {
  final String id;
  final String bookingId;
  final String clientId;
  final String clientName;
  final String? clientPhotoUrl;
  final String artisanId;
  final double rating;
  final String comment;
  final List<String> photoUrls;
  final bool isReported;
  final String? reportReason;
  final bool isHidden;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ReviewModel({
    required this.id,
    required this.bookingId,
    required this.clientId,
    required this.clientName,
    this.clientPhotoUrl,
    required this.artisanId,
    required this.rating,
    required this.comment,
    this.photoUrls = const [],
    this.isReported = false,
    this.reportReason,
    this.isHidden = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    return ReviewModel(
      id: docId,
      bookingId: (map['booking_id'] ?? map['bookingId'] as String?) ?? '',
      clientId: (map['client_id'] ?? map['clientId'] as String?) ?? '',
      clientName: (map['client_name'] ?? map['clientName'] as String?) ?? '',
      clientPhotoUrl:
          (map['client_photo_url'] ?? map['clientPhotoUrl']) as String?,
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      comment: map['comment'] as String? ?? '',
      photoUrls: List<String>.from(map['photo_urls'] ?? map['photoUrls'] ?? []),
      isReported: (map['is_reported'] ?? map['isReported']) as bool? ?? false,
      reportReason: (map['report_reason'] ?? map['reportReason']) as String?,
      isHidden: (map['is_hidden'] ?? map['isHidden']) as bool? ?? false,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'booking_id': bookingId,
      'client_id': clientId,
      'client_name': clientName,
      'client_photo_url': clientPhotoUrl,
      'artisan_id': artisanId,
      'rating': rating,
      'comment': comment,
      'photo_urls': photoUrls,
      'is_reported': isReported,
      'report_reason': reportReason,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ReviewModel copyWith({
    double? rating,
    String? comment,
    List<String>? photoUrls,
    bool? isReported,
    String? reportReason,
    bool? isHidden,
    DateTime? updatedAt,
  }) {
    return ReviewModel(
      id: id,
      bookingId: bookingId,
      clientId: clientId,
      clientName: clientName,
      clientPhotoUrl: clientPhotoUrl,
      artisanId: artisanId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      photoUrls: photoUrls ?? this.photoUrls,
      isReported: isReported ?? this.isReported,
      reportReason: reportReason ?? this.reportReason,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, rating, comment, artisanId];
}
