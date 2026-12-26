import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/artisan_model.dart';
import '../models/client_model.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/notification_service.dart';
import '../utils/error_messages.dart';

/// Authentication state and profile management for the app shell.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository, NotificationService? notifications})
    : _repository = repository ?? AuthRepository(),
      _notifications = notifications ?? NotificationService() {
    _init();
  }

  final AuthRepository _repository;
  final NotificationService _notifications;

  /// Completes once the auth stream has reported for the first time.
  ///
  /// The splash screen used to read [isAuthenticated] the instant it created
  /// this provider, before the restored session had come through, so a signed
  /// in user was sent back to the login screen on every relaunch.
  final Completer<void> _firstResolution = Completer<void>();
  Future<void> get ready => _firstResolution.future;

  void _markResolved() {
    if (!_firstResolution.isCompleted) _firstResolution.complete();
  }

  StreamSubscription<UserModel?>? _userSubscription;
  StreamSubscription<UserModel?>? _liveUserSub;
  StreamSubscription<ArtisanModel?>? _liveArtisanSub;

  UserModel? _user;
  ClientModel? _clientProfile;
  ArtisanModel? _artisanProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get user => _user;
  ClientModel? get clientProfile => _clientProfile;
  ArtisanModel? get artisanProfile => _artisanProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  bool get isClient => _user?.isClient ?? false;
  bool get isArtisan => _user?.isArtisan ?? false;
  bool get isAdmin => _user?.isAdmin ?? false;

  bool get isSuspended {
    if (_user == null || isAdmin) return false;
    if (_user!.isSuspended || !_user!.isActive) return true;
    if (_artisanProfile != null && _artisanProfile!.isSuspended) return true;
    return false;
  }

  void _init() {
    _userSubscription = _repository.currentUserStream().listen(
      (user) async {
        _user = user;
        _errorMessage = null;
        if (user == null) {
          _clientProfile = null;
          _artisanProfile = null;
          _liveUserSub?.cancel();
        } else {
          await _loadRoleProfile(user);
          _listenUserLive(user.uid);
          // Register this device for push against the signed-in account.
          unawaited(_registerForPush(user.uid));
        }
        _markResolved();
        notifyListeners();
      },
      onError: (Object e) {
        // Supabase refreshes the access token on a background timer, so with
        // the device offline this fires repeatedly. Parking "No internet
        // connection" in the auth error slot would leave a stale banner on
        // screens the user is still able to use — the session is intact and
        // the next refresh recovers it.
        if (!AppError.isTransient(e)) _errorMessage = _mapAuthError(e);
        _markResolved();
        notifyListeners();
      },
    );
  }

  void _listenUserLive(String uid) {
    _liveUserSub?.cancel();
    _liveUserSub = _repository
        .streamUser(uid)
        .listen(
          (updatedUser) async {
            if (updatedUser != null) {
              final changedStatus =
                  _user?.isSuspended != updatedUser.isSuspended ||
                  _user?.isActive != updatedUser.isActive;
              _user = updatedUser;
              if (changedStatus) {
                await _loadRoleProfile(updatedUser);
              }
              notifyListeners();
            }
          },
          onError: (Object e) {
            debugPrint('Live user stream error: $e');
          },
        );
  }

  Future<void> _loadRoleProfile(UserModel user) async {
    if (user.isClient) {
      _clientProfile = await _repository.getClientProfile(user.uid);
      _artisanProfile = null;
      _liveArtisanSub?.cancel();
    } else if (user.isArtisan) {
      _artisanProfile = await _repository.getArtisanProfile(user.uid);
      _clientProfile = null;
      _listenArtisanLive(user.uid);
    } else {
      _clientProfile = null;
      _artisanProfile = null;
      _liveArtisanSub?.cancel();
    }
  }

  void _listenArtisanLive(String uid) {
    _liveArtisanSub?.cancel();
    _liveArtisanSub = _repository
        .streamArtisanProfile(uid)
        .listen(
          (updatedArtisan) {
            if (updatedArtisan != null) {
              _artisanProfile = updatedArtisan;
              notifyListeners();
            }
          },
          onError: (Object e) {
            debugPrint('Live artisan stream error: $e');
          },
        );
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    try {
      _user = await _repository.login(email: email, password: password);
      await _loadRoleProfile(_user!);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _mapAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> registerClient({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String? photoUrl,
    String? address,
    String? city,
    String? state,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.registerClient(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        photoUrl: photoUrl,
        address: address,
        city: city,
        state: state,
      );
      _clientProfile = await _repository.getClientProfile(_user!.uid);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _mapAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> registerArtisan({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String businessName,
    required String trade,
    required String categoryId,
    String? photoUrl,
    String serviceDescription = '',
    List<String> skills = const [],
    int yearsOfExperience = 0,
    double? minPrice,
    double? maxPrice,
    String? address,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.registerArtisan(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        businessName: businessName,
        trade: trade,
        categoryId: categoryId,
        photoUrl: photoUrl,
        serviceDescription: serviceDescription,
        skills: skills,
        yearsOfExperience: yearsOfExperience,
        minPrice: minPrice,
        maxPrice: maxPrice,
        address: address,
        city: city,
        state: state,
        latitude: latitude,
        longitude: longitude,
      );
      _artisanProfile = await _repository.getArtisanProfile(_user!.uid);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _mapAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    try {
      await _repository.resetPassword(email);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _mapAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _registerForPush(String userId) async {
    try {
      await _notifications.saveFcmTokenToUser(userId);
    } catch (e) {
      // Push is optional: never block sign-in on it.
      debugPrint('Could not register for push: $e');
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      // Drop the token first, so this device stops receiving pushes meant for
      // the account that is signing out.
      final signingOut = _user?.uid;
      if (signingOut != null) {
        try {
          await _notifications.clearFcmToken(signingOut);
        } catch (e) {
          debugPrint('Could not clear FCM token: $e');
        }
      }
      _liveUserSub?.cancel();
      _liveArtisanSub?.cancel();
      await _repository.logout();
      _user = null;
      _clientProfile = null;
      _artisanProfile = null;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = _mapAuthError(e);
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    if (_user == null) return;
    try {
      _user = await _repository.getUserById(_user!.uid);
      await _loadRoleProfile(_user!);
      notifyListeners();
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
    }
  }

  Future<bool> updateClientProfile({
    required String fullName,
    required String phone,
    String? photoUrl,
    String? address,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
  }) async {
    if (_user == null || !_user!.isClient) return false;
    _setLoading(true);
    try {
      await _repository.updateClientProfile(
        uid: _user!.uid,
        fullName: fullName,
        phone: phone,
        photoUrl: photoUrl,
        address: address,
        city: city,
        state: state,
        latitude: latitude,
        longitude: longitude,
      );
      await refreshProfile();
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  String _mapAuthError(Object e) => AppError.message(e);

  @override
  void dispose() {
    _userSubscription?.cancel();
    _liveUserSub?.cancel();
    _liveArtisanSub?.cancel();
    super.dispose();
  }
}
