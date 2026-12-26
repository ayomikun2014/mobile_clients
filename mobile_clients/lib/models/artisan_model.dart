import 'package:equatable/equatable.dart';
import '../utils/helpers.dart';

/// Full artisan business profile stored in the `artisans` table.
class ArtisanModel extends Equatable {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final String businessName;
  final String trade;
  final String categoryId;
  final String serviceDescription;
  final List<String> skills;
  final List<String> serviceCategories;
  final List<String> certifications;
  final List<String> operatingAreas;
  final List<String> portfolioUrls;
  final int yearsOfExperience;
  final double? minPrice;
  final double? maxPrice;
  final String? address;
  final String? city;
  final String? state;
  final double? latitude;
  final double? longitude;
  final double averageRating;
  final int totalReviews;
  final int totalBookings;
  final int completedBookings;
  final double totalEarnings;
  final String status; // pending | approved | suspended | rejected
  final bool isAvailable;
  final bool acceptsEmergency;
  final Map<String, int> ratingBreakdown;

  /// Bank details shown to a client who pays by transfer.
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountName;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whether this artisan can accept a bank transfer.
  bool get hasBankDetails =>
      bankName.isNotEmpty && bankAccountNumber.isNotEmpty;

  const ArtisanModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    this.photoUrl,
    required this.businessName,
    required this.trade,
    required this.categoryId,
    this.serviceDescription = '',
    this.skills = const [],
    this.serviceCategories = const [],
    this.certifications = const [],
    this.operatingAreas = const [],
    this.portfolioUrls = const [],
    this.yearsOfExperience = 0,
    this.minPrice,
    this.maxPrice,
    this.address,
    this.city,
    this.state,
    this.latitude,
    this.longitude,
    this.averageRating = 0,
    this.totalReviews = 0,
    this.totalBookings = 0,
    this.completedBookings = 0,
    this.totalEarnings = 0,
    this.status = 'pending',
    this.isAvailable = true,
    this.acceptsEmergency = false,
    this.ratingBreakdown = const {'1': 0, '2': 0, '3': 0, '4': 0, '5': 0},
    this.bankName = '',
    this.bankAccountNumber = '',
    this.bankAccountName = '',
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isSuspended => status == 'suspended';

  String get priceRangeLabel {
    if (minPrice == null && maxPrice == null) return 'Price on request';
    // Grouped through the shared formatter — this used to print a bare
    // '₦15000' with no thousands separators.
    final min = Helpers.formatCurrency(minPrice ?? 0);
    if (maxPrice == null || maxPrice == minPrice) return 'From $min';
    return '$min – ${Helpers.formatCurrency(maxPrice!)}';
  }

  factory ArtisanModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();
    final breakdown =
        (map['rating_breakdown'] ?? map['ratingBreakdown'])
            as Map<String, dynamic>? ??
        {};

    return ArtisanModel(
      uid: docId,
      fullName: (map['full_name'] ?? map['fullName'] as String?) ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      photoUrl: (map['photo_url'] ?? map['photoUrl']) as String?,
      businessName:
          (map['business_name'] ?? map['businessName'] as String?) ?? '',
      trade: map['trade'] as String? ?? '',
      categoryId: (map['category_id'] ?? map['categoryId'] as String?) ?? '',
      serviceDescription:
          (map['service_description'] ??
              map['serviceDescription'] as String?) ??
          '',
      skills: List<String>.from(map['skills'] ?? []),
      serviceCategories: List<String>.from(
        map['service_categories'] ?? map['serviceCategories'] ?? [],
      ),
      certifications: List<String>.from(map['certifications'] ?? []),
      operatingAreas: List<String>.from(
        map['operating_areas'] ?? map['operatingAreas'] ?? [],
      ),
      portfolioUrls: List<String>.from(
        map['portfolio_urls'] ?? map['portfolioUrls'] ?? [],
      ),
      yearsOfExperience:
          (map['years_of_experience'] ?? map['yearsOfExperience']) as int? ?? 0,
      minPrice: (map['min_price'] ?? map['minPrice'] as num?)?.toDouble(),
      maxPrice: (map['max_price'] ?? map['maxPrice'] as num?)?.toDouble(),
      address: map['address'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      averageRating:
          (map['rating_avg'] ?? map['averageRating'] as num?)?.toDouble() ?? 0,
      totalReviews: (map['rating_count'] ?? map['totalReviews']) as int? ?? 0,
      totalBookings:
          (map['total_bookings'] ?? map['totalBookings']) as int? ?? 0,
      completedBookings:
          (map['completed_bookings'] ?? map['completedBookings']) as int? ?? 0,
      totalEarnings:
          (map['total_earnings'] ?? map['totalEarnings'] as num?)?.toDouble() ??
          0,
      status: map['status'] as String? ?? 'pending',
      isAvailable: (map['is_available'] ?? map['isAvailable']) as bool? ?? true,
      acceptsEmergency:
          (map['accepts_emergency'] ?? map['acceptsEmergency']) as bool? ??
          false,
      ratingBreakdown: {
        '1': breakdown['1'] as int? ?? 0,
        '2': breakdown['2'] as int? ?? 0,
        '3': breakdown['3'] as int? ?? 0,
        '4': breakdown['4'] as int? ?? 0,
        '5': breakdown['5'] as int? ?? 0,
      },
      bankName: (map['bank_name'] ?? map['bankName']) as String? ?? '',
      bankAccountNumber:
          (map['bank_account_number'] ?? map['bankAccountNumber']) as String? ??
          '',
      bankAccountName:
          (map['bank_account_name'] ?? map['bankAccountName']) as String? ?? '',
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
      'business_name': businessName,
      'trade': trade,
      'category_id': categoryId,
      'service_description': serviceDescription,
      'skills': skills,
      'operating_areas': operatingAreas,
      'years_of_experience': yearsOfExperience,
      'min_price': minPrice,
      'max_price': maxPrice,
      'address': address,
      'city': city,
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      'rating_avg': averageRating,
      'rating_count': totalReviews,
      'total_bookings': totalBookings,
      'completed_bookings': completedBookings,
      'status': status,
      'is_available': isAvailable,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'bank_account_name': bankAccountName,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ArtisanModel copyWith({
    String? fullName,
    String? phone,
    String? photoUrl,
    String? businessName,
    String? trade,
    String? categoryId,
    String? serviceDescription,
    List<String>? skills,
    List<String>? serviceCategories,
    List<String>? certifications,
    List<String>? operatingAreas,
    List<String>? portfolioUrls,
    int? yearsOfExperience,
    double? minPrice,
    double? maxPrice,
    String? address,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
    double? averageRating,
    int? totalReviews,
    int? totalBookings,
    int? completedBookings,
    double? totalEarnings,
    String? status,
    bool? isAvailable,
    bool? acceptsEmergency,
    Map<String, int>? ratingBreakdown,
    String? bankName,
    String? bankAccountNumber,
    String? bankAccountName,
    DateTime? updatedAt,
  }) {
    return ArtisanModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      businessName: businessName ?? this.businessName,
      trade: trade ?? this.trade,
      categoryId: categoryId ?? this.categoryId,
      serviceDescription: serviceDescription ?? this.serviceDescription,
      skills: skills ?? this.skills,
      serviceCategories: serviceCategories ?? this.serviceCategories,
      certifications: certifications ?? this.certifications,
      operatingAreas: operatingAreas ?? this.operatingAreas,
      portfolioUrls: portfolioUrls ?? this.portfolioUrls,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      averageRating: averageRating ?? this.averageRating,
      totalReviews: totalReviews ?? this.totalReviews,
      totalBookings: totalBookings ?? this.totalBookings,
      completedBookings: completedBookings ?? this.completedBookings,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      status: status ?? this.status,
      isAvailable: isAvailable ?? this.isAvailable,
      acceptsEmergency: acceptsEmergency ?? this.acceptsEmergency,
      ratingBreakdown: ratingBreakdown ?? this.ratingBreakdown,
      bankName: bankName ?? this.bankName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankAccountName: bankAccountName ?? this.bankAccountName,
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
  List<Object?> get props => [uid, businessName, trade, status, averageRating];
}
