import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/review_model.dart';
import '../services/supabase_service.dart';

/// Review CRUD with artisan rating recalculation using Supabase.
class ReviewRepository {
  ReviewRepository({SupabaseService? supabase})
      : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;
  final _uuid = const Uuid();

  Future<ReviewModel> create(ReviewModel review) async {
    final id = review.id.isEmpty ? _uuid.v4() : review.id;
    final now = DateTime.now();
    final model = ReviewModel(
      id: id,
      bookingId: review.bookingId,
      clientId: review.clientId,
      clientName: review.clientName,
      clientPhotoUrl: review.clientPhotoUrl,
      artisanId: review.artisanId,
      rating: review.rating,
      comment: review.comment,
      photoUrls: review.photoUrls,
      createdAt: now,
      updatedAt: now,
    );

    await _supabase.setDoc(AppConfig.reviewsCollection, id, model.toMap());
    await _recalculateArtisanRating(review.artisanId);
    await _supabase.updateDoc(AppConfig.bookingsCollection, review.bookingId, {
      'has_review': true,
      'updated_at': now.toIso8601String(),
    });

    return model;
  }

  Future<void> update(ReviewModel review) async {
    final now = DateTime.now();
    await _supabase.updateDoc(AppConfig.reviewsCollection, review.id, {
      'rating': review.rating,
      'comment': review.comment,
      'photo_urls': review.photoUrls,
      'updated_at': now.toIso8601String(),
    });
    await _recalculateArtisanRating(review.artisanId);
  }

  Future<void> delete(String reviewId) async {
    final doc = await _supabase.getDoc(AppConfig.reviewsCollection, reviewId);
    if (doc == null) return;

    final review = ReviewModel.fromMap(doc, reviewId);
    await _supabase.deleteDoc(AppConfig.reviewsCollection, reviewId);
    await _recalculateArtisanRating(review.artisanId);
  }

  Future<void> reportReview({
    required String reviewId,
    required String reason,
    required String reporterId,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _supabase.updateDoc(AppConfig.reviewsCollection, reviewId, {
      'is_reported': true,
      'report_reason': reason,
      'updated_at': now,
    });

    final reportId = _uuid.v4();
    await _supabase.setDoc(AppConfig.reportsCollection, reportId, {
      'id': reportId,
      'reporter_id': reporterId,
      'review_id': reviewId,
      'reason': reason,
      'status': 'pending',
      'created_at': now,
    });
  }

  Stream<List<ReviewModel>> streamArtisanReviews(String artisanId) {
    return _supabase.collectionStream(AppConfig.reviewsCollection).map((list) {
      return list
          .map(ReviewModel.fromMap)
          .where((r) => r.artisanId == artisanId && !r.isHidden)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<ReviewModel?> getById(String id) async {
    final doc = await _supabase.getDoc(AppConfig.reviewsCollection, id);
    if (doc == null) return null;
    return ReviewModel.fromMap(doc, id);
  }

  Future<ReviewModel?> getByBookingId(String bookingId) async {
    final list = await _supabase.queryCollection(
      AppConfig.reviewsCollection,
      filters: [QueryFilter(field: 'booking_id', isEqualTo: bookingId)],
      limit: 1,
    );
    if (list.isEmpty) return null;
    return ReviewModel.fromMap(list.first);
  }

  Stream<List<ReviewModel>> streamReportedReviews() {
    return _supabase.collectionStream(AppConfig.reviewsCollection).map((list) {
      return list
          .map(ReviewModel.fromMap)
          .where((r) => r.isReported)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
  }

  Future<void> hideReview(String reviewId) async {
    final doc = await _supabase.getDoc(AppConfig.reviewsCollection, reviewId);
    if (doc == null) return;

    final review = ReviewModel.fromMap(doc, reviewId);
    await _supabase.updateDoc(AppConfig.reviewsCollection, reviewId, {
      'is_hidden': true,
      'updated_at': DateTime.now().toIso8601String(),
    });

    await _recalculateArtisanRating(review.artisanId);
  }

  Future<void> _recalculateArtisanRating(String artisanId) async {
    final list = await _supabase.queryCollection(
      AppConfig.reviewsCollection,
      filters: [QueryFilter(field: 'artisan_id', isEqualTo: artisanId)],
    );

    final validReviews = list.map(ReviewModel.fromMap).where((r) => !r.isHidden).toList();
    final count = validReviews.length;
    double avg = 0.0;

    if (count > 0) {
      final sum = validReviews.fold<double>(0.0, (prev, r) => prev + r.rating);
      avg = double.parse((sum / count).toStringAsFixed(2));
    }

    await _supabase.updateDoc(AppConfig.artisansCollection, artisanId, {
      'rating_count': count,
      'rating_avg': avg,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}
