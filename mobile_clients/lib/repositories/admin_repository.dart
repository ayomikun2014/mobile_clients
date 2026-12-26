import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/artisan_model.dart';
import '../models/portfolio_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';
import 'category_repository.dart';

/// Dashboard metrics returned to the admin panel.
class DashboardStats {
  const DashboardStats({
    required this.totalUsers,
    required this.totalClients,
    required this.totalArtisans,
    required this.pendingArtisans,
    required this.totalBookings,
    required this.totalReviews,
    required this.reportedReviews,
  });

  final int totalUsers;
  final int totalClients;
  final int totalArtisans;
  final int pendingArtisans;
  final int totalBookings;
  final int totalReviews;
  final int reportedReviews;
}

/// Admin operations: stats, user moderation, reports, activity logs.
class AdminRepository {
  AdminRepository({
    SupabaseService? supabase,
    CategoryRepository? categoryRepository,
  }) : _supabase = supabase ?? SupabaseService(),
       _categoryRepository = categoryRepository ?? CategoryRepository();

  final SupabaseService _supabase;
  final CategoryRepository _categoryRepository;
  final _uuid = const Uuid();

  SupabaseClient get _client => _supabase.client;

  Future<DashboardStats> getDashboardStats() async {
    final usersRes = await _client.from(AppConfig.usersCollection).select('id');
    final clientsRes = await _client
        .from(AppConfig.clientsCollection)
        .select('id');
    final artisansRes = await _client
        .from(AppConfig.artisansCollection)
        .select('id');
    final pendingRes = await _client
        .from(AppConfig.artisansCollection)
        .select('id')
        .eq('status', AppConstants.artisanPending);
    final bookingsRes = await _client
        .from(AppConfig.bookingsCollection)
        .select('id');
    final reviewsRes = await _client
        .from(AppConfig.reviewsCollection)
        .select('id');
    final reportedRes = await _client
        .from(AppConfig.reviewsCollection)
        .select('id')
        .eq('is_reported', true);

    return DashboardStats(
      totalUsers: (usersRes as List).length,
      totalClients: (clientsRes as List).length,
      totalArtisans: (artisansRes as List).length,
      pendingArtisans: (pendingRes as List).length,
      totalBookings: (bookingsRes as List).length,
      totalReviews: (reviewsRes as List).length,
      reportedReviews: (reportedRes as List).length,
    );
  }

  Future<List<UserModel>> getAllUsers({int limit = 50}) async {
    final list = await _supabase.queryCollection(
      AppConfig.usersCollection,
      orderByField: 'created_at',
      descending: true,
      limit: limit,
    );
    return list.map(UserModel.fromMap).toList();
  }

  /// Real-time stream of all registered users for Admin panel.
  Stream<List<UserModel>> streamAllUsers() {
    return _supabase
        .collectionStream(
          AppConfig.usersCollection,
          orderByField: 'created_at',
          descending: true,
        )
        .map((list) => list.map(UserModel.fromMap).toList());
  }

  /// Real-time stream of all artisans for Admin panel.
  Stream<List<ArtisanModel>> streamAllArtisans() {
    return _supabase
        .collectionStream(
          AppConfig.artisansCollection,
          orderByField: 'created_at',
          descending: true,
        )
        .map((list) => list.map(ArtisanModel.fromMap).toList());
  }

  Future<void> suspendUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.usersCollection, uid, {
      'is_suspended': true,
      'is_active': false,
      'updated_at': now,
    });

    final userDoc = await _supabase.getDoc(AppConfig.usersCollection, uid);
    if (userDoc != null) {
      final user = UserModel.fromMap(userDoc, uid);
      if (user.isArtisan) {
        await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
          'status': AppConstants.artisanSuspended,
          'is_available': false,
          'updated_at': now,
        });
      }
    }

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'suspend_user',
        targetType: 'user',
        targetId: uid,
        description: 'Suspended user $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> activateUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.usersCollection, uid, {
      'is_suspended': false,
      'is_active': true,
      'updated_at': now,
    });

    final userDoc = await _supabase.getDoc(AppConfig.usersCollection, uid);
    if (userDoc != null) {
      final user = UserModel.fromMap(userDoc, uid);
      if (user.isArtisan) {
        await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
          'status': AppConstants.artisanApproved,
          'is_available': true,
          'updated_at': now,
        });
      }
    }

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'activate_user',
        targetType: 'user',
        targetId: uid,
        description: 'Activated user $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    await _supabase.deleteDoc(AppConfig.usersCollection, uid);
    await _supabase.deleteDoc(AppConfig.clientsCollection, uid);
    await _supabase.deleteDoc(AppConfig.artisansCollection, uid);

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'delete_user',
        targetType: 'user',
        targetId: uid,
        description: 'Deleted user $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> approveArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanApproved,
      'updated_at': now,
    });

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'approve_artisan',
        targetType: 'artisan',
        targetId: uid,
        description: 'Approved artisan $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Stream<List<ReviewModel>> streamReportedReviews() {
    return _supabase
        .collectionStream(AppConfig.reviewsCollection)
        .map(
          (list) =>
              list.map(ReviewModel.fromMap).where((r) => r.isReported).toList(),
        );
  }

  Future<void> dismissReport(
    String reviewId, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.reviewsCollection, reviewId, {
      'is_reported': false,
      'report_reason': null,
      'updated_at': now,
    });

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'dismiss_review_report',
        targetType: 'review',
        targetId: reviewId,
        description: 'Dismissed report on review $reviewId',
        createdAt: DateTime.now(),
      ),
    );
  }

  Stream<List<ActivityLogModel>> streamActivityLogs({int limit = 50}) {
    return _supabase
        .collectionStream(
          AppConfig.activityLogsCollection,
          orderByField: 'created_at',
          descending: true,
        )
        .map((list) => list.map(ActivityLogModel.fromMap).toList());
  }

  Future<void> logActivity(ActivityLogModel log) async {
    await _supabase.setDoc(
      AppConfig.activityLogsCollection,
      log.id,
      log.toMap(),
    );
  }

  Future<bool> seedCategories() => _categoryRepository.seedDefaults();

  Future<List<ArtisanModel>> getAllArtisans({int limit = 100}) async {
    final list = await _supabase.queryCollection(
      AppConfig.artisansCollection,
      orderByField: 'created_at',
      descending: true,
      limit: limit,
    );
    return list.map(ArtisanModel.fromMap).toList();
  }

  Future<List<ArtisanModel>> getPendingArtisans() async {
    final list = await _supabase.queryCollection(
      AppConfig.artisansCollection,
      filters: [
        const QueryFilter(
          field: 'status',
          isEqualTo: AppConstants.artisanPending,
        ),
      ],
      orderByField: 'created_at',
      descending: true,
    );
    return list.map(ArtisanModel.fromMap).toList();
  }

  Future<void> rejectArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanRejected,
      'updated_at': now,
    });

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'reject_artisan',
        targetType: 'artisan',
        targetId: uid,
        description: 'Rejected artisan $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> suspendArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.artisansCollection, uid, {
      'status': AppConstants.artisanSuspended,
      'is_available': false,
      'updated_at': now,
    });
    await _supabase.updateDoc(AppConfig.usersCollection, uid, {
      'is_suspended': true,
      'is_active': false,
      'updated_at': now,
    });

    await logActivity(
      ActivityLogModel(
        id: _uuid.v4(),
        actorId: adminId,
        actorName: adminName,
        action: 'suspend_artisan',
        targetType: 'artisan',
        targetId: uid,
        description: 'Suspended artisan $uid',
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<Map<String, int>> getBookingsByStatus() async {
    final result = <String, int>{};
    for (final status in AppConstants.bookingStatuses) {
      final res = await _client
          .from(AppConfig.bookingsCollection)
          .select('id')
          .eq('status', status);
      result[status] = (res as List).length;
    }
    return result;
  }

  Future<Map<String, int>> getTopCategories({int limit = 8}) async {
    final list = await _supabase.queryCollection(
      AppConfig.bookingsCollection,
      limit: 500,
    );
    final counts = <String, int>{};
    for (final doc in list) {
      final categoryId =
          (doc['category_id'] ?? doc['categoryId'] as String?) ?? 'unknown';
      counts[categoryId] = (counts[categoryId] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(limit));
  }
}
