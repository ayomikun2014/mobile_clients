import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/artisan_model.dart';
import '../services/supabase_service.dart';
import '../utils/helpers.dart';

/// Filter criteria for artisan search queries.
class ArtisanSearchFilter {
  const ArtisanSearchFilter({
    this.trade,
    this.categoryId,
    this.city,
    this.minRating,
    this.minExperience,
    this.minPrice,
    this.maxPrice,
    this.keyword,
    this.onlyApproved = true,
    this.onlyAvailable,
  });

  final String? trade;
  final String? categoryId;
  final String? city;
  final double? minRating;
  final int? minExperience;
  final double? minPrice;
  final double? maxPrice;
  final String? keyword;
  final bool onlyApproved;
  final bool? onlyAvailable;

  ArtisanSearchFilter copyWith({
    String? trade,
    String? categoryId,
    String? city,
    double? minRating,
    int? minExperience,
    double? minPrice,
    double? maxPrice,
    String? keyword,
    bool? onlyApproved,
    bool? onlyAvailable,
  }) {
    return ArtisanSearchFilter(
      trade: trade ?? this.trade,
      categoryId: categoryId ?? this.categoryId,
      city: city ?? this.city,
      minRating: minRating ?? this.minRating,
      minExperience: minExperience ?? this.minExperience,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      keyword: keyword ?? this.keyword,
      onlyApproved: onlyApproved ?? this.onlyApproved,
      onlyAvailable: onlyAvailable ?? this.onlyAvailable,
    );
  }
}

/// CRUD and search operations for artisan profiles using Supabase.
class ArtisanRepository {
  ArtisanRepository({SupabaseService? supabase})
    : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;

  Future<ArtisanModel?> getById(String uid) async {
    final doc = await _supabase.getDoc(AppConfig.artisansCollection, uid);
    if (doc == null) return null;
    return ArtisanModel.fromMap(doc, uid);
  }

  Stream<ArtisanModel?> streamById(String uid) {
    return _supabase.docStream(AppConfig.artisansCollection, uid).map((doc) {
      if (doc == null) return null;
      return ArtisanModel.fromMap(doc, uid);
    });
  }

  Future<void> create(ArtisanModel artisan) async {
    await _supabase.setDoc(
      AppConfig.artisansCollection,
      artisan.uid,
      artisan.toMap(),
    );
  }

  Future<void> update(String uid, Map<String, dynamic> data) async {
    data['updated_at'] = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, data);
  }

  Future<void> updateArtisan(ArtisanModel artisan) async {
    await _supabase.setDoc(
      AppConfig.artisansCollection,
      artisan.uid,
      artisan.copyWith(updatedAt: DateTime.now()).toMap(),
    );
  }

  Future<void> delete(String uid) async {
    await _supabase.deleteDoc(AppConfig.artisansCollection, uid);
  }

  /// Search and filter artisans with Supabase queries + client-side refinement.
  Future<List<ArtisanModel>> search(ArtisanSearchFilter filter) async {
    final filters = <QueryFilter>[];

    if (filter.onlyApproved) {
      filters.add(
        const QueryFilter(
          field: 'status',
          isEqualTo: AppConstants.artisanApproved,
        ),
      );
    }
    if (filter.trade != null && filter.trade!.isNotEmpty) {
      filters.add(QueryFilter(field: 'trade', isEqualTo: filter.trade));
    }
    if (filter.categoryId != null && filter.categoryId!.isNotEmpty) {
      filters.add(
        QueryFilter(field: 'category_id', isEqualTo: filter.categoryId),
      );
    }
    if (filter.city != null && filter.city!.isNotEmpty) {
      filters.add(QueryFilter(field: 'city', isEqualTo: filter.city));
    }
    if (filter.onlyAvailable == true) {
      filters.add(const QueryFilter(field: 'is_available', isEqualTo: true));
    }

    final rawList = await _supabase.queryCollection(
      AppConfig.artisansCollection,
      filters: filters,
      limit: AppConfig.pageSize * 3,
    );

    var results = rawList.map(ArtisanModel.fromMap).toList();

    if (filter.keyword != null && filter.keyword!.trim().isNotEmpty) {
      final kw = filter.keyword!.trim().toLowerCase();
      results = results.where((a) {
        return a.fullName.toLowerCase().contains(kw) ||
            a.businessName.toLowerCase().contains(kw) ||
            a.trade.toLowerCase().contains(kw) ||
            a.serviceDescription.toLowerCase().contains(kw) ||
            a.skills.any((s) => s.toLowerCase().contains(kw));
      }).toList();
    }

    if (filter.minRating != null) {
      results = results
          .where((a) => a.averageRating >= filter.minRating!)
          .toList();
    }
    if (filter.minExperience != null) {
      results = results
          .where((a) => a.yearsOfExperience >= filter.minExperience!)
          .toList();
    }
    if (filter.minPrice != null) {
      results = results.where((a) {
        if (a.minPrice == null) return true;
        return a.minPrice! >= filter.minPrice! ||
            (a.maxPrice != null && a.maxPrice! >= filter.minPrice!);
      }).toList();
    }
    if (filter.maxPrice != null) {
      results = results.where((a) {
        if (a.maxPrice == null) return true;
        return a.maxPrice! <= filter.maxPrice!;
      }).toList();
    }

    results.sort((a, b) => b.averageRating.compareTo(a.averageRating));
    return results.take(AppConfig.pageSize).toList();
  }

  /// Find approved artisans within [radiusKm] of the given coordinates.
  Future<List<ArtisanModel>> getNearby({
    required double latitude,
    required double longitude,
    double radiusKm = AppConfig.defaultSearchRadiusKm,
    ArtisanSearchFilter filter = const ArtisanSearchFilter(),
  }) async {
    final all = await search(filter);
    final nearby = <ArtisanModel>[];

    for (final artisan in all) {
      if (artisan.latitude == null || artisan.longitude == null) continue;
      final distance = Helpers.distanceKm(
        latitude,
        longitude,
        artisan.latitude!,
        artisan.longitude!,
      );
      if (distance <= radiusKm) nearby.add(artisan);
    }

    nearby.sort((a, b) {
      final distA = Helpers.distanceKm(
        latitude,
        longitude,
        a.latitude!,
        a.longitude!,
      );
      final distB = Helpers.distanceKm(
        latitude,
        longitude,
        b.latitude!,
        b.longitude!,
      );
      return distA.compareTo(distB);
    });

    return nearby;
  }

  Future<List<ArtisanModel>> getTopRated({int limit = 10}) async {
    final list = await _supabase.queryCollection(
      AppConfig.artisansCollection,
      filters: [
        const QueryFilter(
          field: 'status',
          isEqualTo: AppConstants.artisanApproved,
        ),
      ],
      orderByField: 'rating_avg',
      descending: true,
      limit: limit,
    );
    return list.map(ArtisanModel.fromMap).toList();
  }

  Future<List<ArtisanModel>> getPopular({int limit = 10}) async {
    final list = await _supabase.queryCollection(
      AppConfig.artisansCollection,
      filters: [
        const QueryFilter(
          field: 'status',
          isEqualTo: AppConstants.artisanApproved,
        ),
      ],
      orderByField: 'completed_bookings',
      descending: true,
      limit: limit,
    );
    return list.map(ArtisanModel.fromMap).toList();
  }

  Future<void> approve(String uid) async {
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanApproved,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> suspend(String uid) async {
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanSuspended,
      'is_available': false,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> reject(String uid) async {
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanRejected,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<ArtisanModel>> streamPendingArtisans() {
    return _supabase
        .collectionStream(AppConfig.artisansCollection)
        .map(
          (list) => list
              .map(ArtisanModel.fromMap)
              .where((a) => a.status == AppConstants.artisanPending)
              .toList(),
        );
  }
}
