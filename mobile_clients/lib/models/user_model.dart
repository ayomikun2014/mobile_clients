import 'package:equatable/equatable.dart';

/// Base authenticated user record stored in the `users` table.
class UserModel extends Equatable {
  final String uid;
  final String email;
  final String fullName;
  final String phone;
  final String role;
  final String? photoUrl;
  final String? fcmToken;
  final bool isActive;
  final bool isSuspended;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    this.photoUrl,
    this.fcmToken,
    this.isActive = true,
    this.isSuspended = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isClient => role == 'client';
  bool get isArtisan => role == 'artisan';
  bool get isAdmin => role == 'admin';

  factory UserModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    return UserModel(
      uid: docId,
      email: map['email'] as String? ?? '',
      fullName: (map['full_name'] ?? map['fullName'] as String?) ?? '',
      phone: map['phone'] as String? ?? '',
      role: map['role'] as String? ?? 'client',
      photoUrl: (map['photo_url'] ?? map['photoUrl']) as String?,
      fcmToken: (map['fcm_token'] ?? map['fcmToken']) as String?,
      isActive: (map['is_active'] ?? map['isActive']) as bool? ?? true,
      isSuspended: (map['is_suspended'] ?? map['isSuspended']) as bool? ?? false,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'role': role,
      'photo_url': photoUrl,
      'fcm_token': fcmToken,
      'is_active': isActive,
      'is_suspended': isSuspended,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    String? phone,
    String? role,
    String? photoUrl,
    String? fcmToken,
    bool? isActive,
    bool? isSuspended,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      fcmToken: fcmToken ?? this.fcmToken,
      isActive: isActive ?? this.isActive,
      isSuspended: isSuspended ?? this.isSuspended,
      createdAt: createdAt ?? this.createdAt,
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
  List<Object?> get props => [
        uid,
        email,
        fullName,
        phone,
        role,
        photoUrl,
        isActive,
        isSuspended,
      ];
}
