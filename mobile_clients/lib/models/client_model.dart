import 'package:equatable/equatable.dart';

/// Extended client profile stored in the `clients` table.
class ClientModel extends Equatable {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final String? address;
  final String? city;
  final String? state;
  final double? latitude;
  final double? longitude;
  final int totalBookings;
  final List<String> favoriteArtisanIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClientModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.address,
    this.city,
    this.state,
    this.latitude,
    this.longitude,
    this.totalBookings = 0,
    this.favoriteArtisanIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClientModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    return ClientModel(
      uid: docId,
      fullName: (map['full_name'] ?? map['fullName'] as String?) ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      photoUrl: (map['photo_url'] ?? map['photoUrl']) as String?,
      address: map['address'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      totalBookings:
          (map['total_bookings'] ?? map['totalBookings']) as int? ?? 0,
      favoriteArtisanIds: List<String>.from(
        map['favorite_artisan_ids'] ?? map['favoriteArtisanIds'] ?? [],
      ),
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'photo_url': photoUrl,
      'address': address,
      'city': city,
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      'total_bookings': totalBookings,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ClientModel copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    String? address,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
    int? totalBookings,
    List<String>? favoriteArtisanIds,
    DateTime? updatedAt,
  }) {
    return ClientModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      totalBookings: totalBookings ?? this.totalBookings,
      favoriteArtisanIds: favoriteArtisanIds ?? this.favoriteArtisanIds,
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
  List<Object?> get props => [uid, email, fullName, phone];
}
