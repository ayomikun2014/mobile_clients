import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/review_model.dart';
import '../repositories/review_repository.dart';
import '../utils/error_messages.dart';

/// Review submission, editing, deletion, and reporting.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({ReviewRepository? repository})
    : _repository = repository ?? ReviewRepository();

  final ReviewRepository _repository;
  StreamSubscription<List<ReviewModel>>? _reviewsSubscription;

  List<ReviewModel> _artisanReviews = [];
  ReviewModel? _selectedReview;
  bool _isLoading = false;
  String? _errorMessage;

  List<ReviewModel> get artisanReviews => _artisanReviews;
  ReviewModel? get selectedReview => _selectedReview;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listenArtisanReviews(String artisanId) {
    _reviewsSubscription?.cancel();
    _reviewsSubscription = _repository
        .streamArtisanReviews(artisanId)
        .listen(
          (reviews) {
            _artisanReviews = reviews;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  Future<ReviewModel?> submitReview(ReviewModel review) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.create(review);
      _artisanReviews = [created, ..._artisanReviews];
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateReview(ReviewModel review) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.update(review);
      final idx = _artisanReviews.indexWhere((r) => r.id == review.id);
      if (idx != -1) {
        _artisanReviews = List<ReviewModel>.from(_artisanReviews)
          ..[idx] = review;
      }
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteReview(String reviewId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.delete(reviewId);
      _artisanReviews = _artisanReviews.where((r) => r.id != reviewId).toList();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> hideReview(String reviewId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.hideReview(reviewId);
      _artisanReviews = _artisanReviews.where((r) => r.id != reviewId).toList();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> reportReview({
    required String reviewId,
    required String reason,
    required String reporterId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.reportReview(
        reviewId: reviewId,
        reason: reason,
        reporterId: reporterId,
      );
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadReviewByBooking(String bookingId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _selectedReview = await _repository.getByBookingId(bookingId);
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _reviewsSubscription?.cancel();
    super.dispose();
  }
}
