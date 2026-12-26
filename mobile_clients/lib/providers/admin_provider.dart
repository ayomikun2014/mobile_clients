import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/artisan_model.dart';
import '../models/category_model.dart';
import '../models/portfolio_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../repositories/admin_repository.dart';
import '../repositories/category_repository.dart';
import '../utils/helpers.dart';
import '../utils/error_messages.dart';

/// Admin dashboard metrics, user moderation, and category management.
class AdminProvider extends ChangeNotifier {
  AdminProvider({
    AdminRepository? adminRepository,
    CategoryRepository? categoryRepository,
  }) : _adminRepository = adminRepository ?? AdminRepository(),
       _categoryRepository = categoryRepository ?? CategoryRepository();

  final AdminRepository _adminRepository;
  final CategoryRepository _categoryRepository;
  StreamSubscription<List<ActivityLogModel>>? _logsSub;
  StreamSubscription<List<ReviewModel>>? _reportedSub;
  StreamSubscription<List<UserModel>>? _usersSub;
  StreamSubscription<List<ArtisanModel>>? _artisansSub;

  DashboardStats? _stats;
  List<UserModel> _users = [];
  List<ArtisanModel> _artisans = [];
  List<ArtisanModel> _pendingArtisans = [];
  Map<String, int> _bookingsByStatus = {};
  Map<String, int> _topCategories = {};
  List<ReviewModel> _reportedReviews = [];
  List<ActivityLogModel> _activityLogs = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  String? _errorMessage;

  DashboardStats? get stats => _stats;
  List<UserModel> get users => _users;
  List<ArtisanModel> get artisans => _artisans;
  List<ArtisanModel> get pendingArtisans => _pendingArtisans;
  Map<String, int> get bookingsByStatus => _bookingsByStatus;
  Map<String, int> get topCategories => _topCategories;
  List<ReviewModel> get reportedReviews => _reportedReviews;
  List<ActivityLogModel> get activityLogs => _activityLogs;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _stats = await _adminRepository.getDashboardStats();
      _pendingArtisans = await _adminRepository.getPendingArtisans();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadArtisans() async {
    _isLoading = true;
    notifyListeners();
    try {
      _artisans = await _adminRepository.getAllArtisans();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAnalytics() async {
    _isLoading = true;
    notifyListeners();
    try {
      _bookingsByStatus = await _adminRepository.getBookingsByStatus();
      _topCategories = await _adminRepository.getTopCategories();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUsers() async {
    _isLoading = true;
    notifyListeners();
    try {
      _users = await _adminRepository.getAllUsers();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void listenUsers() {
    _usersSub?.cancel();
    _usersSub = _adminRepository.streamAllUsers().listen(
      (list) {
        _users = list;
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = AppError.message(e);
        notifyListeners();
      },
    );
  }

  void listenArtisans() {
    _artisansSub?.cancel();
    _artisansSub = _adminRepository.streamAllArtisans().listen(
      (list) {
        _artisans = list;
        _pendingArtisans = list.where((a) => a.isPending).toList();
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = AppError.message(e);
        notifyListeners();
      },
    );
  }

  void listenActivityLogs() {
    _logsSub?.cancel();
    _logsSub = _adminRepository.streamActivityLogs().listen(
      (logs) {
        _activityLogs = logs;
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = AppError.message(e);
        notifyListeners();
      },
    );
  }

  void listenReportedReviews() {
    _reportedSub?.cancel();
    _reportedSub = _adminRepository.streamReportedReviews().listen(
      (reviews) {
        _reportedReviews = reviews;
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = AppError.message(e);
        notifyListeners();
      },
    );
  }

  Future<bool> suspendUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.suspendUser(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _users = _users
          .map(
            (u) => u.uid == uid
                ? u.copyWith(isSuspended: true, isActive: false)
                : u,
          )
          .toList();
      _artisans = _artisans
          .map(
            (a) => a.uid == uid
                ? a.copyWith(status: 'suspended', isAvailable: false)
                : a,
          )
          .toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> activateUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.activateUser(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _users = _users
          .map(
            (u) => u.uid == uid
                ? u.copyWith(isSuspended: false, isActive: true)
                : u,
          )
          .toList();
      _artisans = _artisans
          .map(
            (a) => a.uid == uid
                ? a.copyWith(status: 'approved', isAvailable: true)
                : a,
          )
          .toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> deleteUser(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.deleteUser(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _users = _users.where((u) => u.uid != uid).toList();
      _artisans = _artisans.where((a) => a.uid != uid).toList();
      _pendingArtisans = _pendingArtisans.where((a) => a.uid != uid).toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> approveArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.approveArtisan(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _artisans = _artisans
          .map(
            (a) => a.uid == uid
                ? a.copyWith(status: 'approved', isAvailable: true)
                : a,
          )
          .toList();
      _pendingArtisans = _pendingArtisans.where((a) => a.uid != uid).toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> rejectArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.rejectArtisan(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _artisans = _artisans
          .map(
            (a) => a.uid == uid
                ? a.copyWith(status: 'rejected', isAvailable: false)
                : a,
          )
          .toList();
      _pendingArtisans = _pendingArtisans.where((a) => a.uid != uid).toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> suspendArtisan(
    String uid, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.suspendArtisan(
        uid,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) {
      _artisans = _artisans
          .map(
            (a) => a.uid == uid
                ? a.copyWith(status: 'suspended', isAvailable: false)
                : a,
          )
          .toList();
      _users = _users
          .map(
            (u) => u.uid == uid
                ? u.copyWith(isSuspended: true, isActive: false)
                : u,
          )
          .toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> dismissReviewReport(
    String reviewId, {
    required String adminId,
    required String adminName,
  }) async {
    final ok = await _runAction(
      () => _adminRepository.dismissReport(
        reviewId,
        adminId: adminId,
        adminName: adminName,
      ),
    );
    if (ok) removeReportedReviewLocally(reviewId);
    return ok;
  }

  /// Drops a review from the reported-reviews list immediately after it's
  /// dismissed, hidden, or deleted, rather than waiting for the next
  /// `listenReportedReviews` update.
  void removeReportedReviewLocally(String reviewId) {
    _reportedReviews = _reportedReviews.where((r) => r.id != reviewId).toList();
    notifyListeners();
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _categoryRepository.getAll(activeOnly: false);
      notifyListeners();
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
    }
  }

  Future<bool> seedCategories() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _adminRepository.seedCategories();
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = Helpers.cleanErrorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCategory(CategoryModel category) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _categoryRepository.create(category);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateCategory(String id, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _categoryRepository.update(id, data);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteCategory(String id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _categoryRepository.delete(id);
      await loadCategories();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      await loadDashboard();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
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
    _logsSub?.cancel();
    _reportedSub?.cancel();
    _usersSub?.cancel();
    _artisansSub?.cancel();
    super.dispose();
  }
}
