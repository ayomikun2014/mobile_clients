import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/artisan_model.dart';
import '../models/client_model.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';

/// Handles Supabase Authentication and user profile document creation.
class AuthRepository {
  AuthRepository({SupabaseClient? client, SupabaseService? supabaseService})
    : _client = client ?? Supabase.instance.client,
      _supabase = supabaseService ?? SupabaseService();

  final SupabaseClient _client;
  final SupabaseService _supabase;

  /// Stream of auth state changes.
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Current user synchronously.
  User? get currentFirebaseUser => _client.auth.currentUser;

  /// Register a new client account with profile documents.
  Future<UserModel> registerClient({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String? photoUrl,
    String? address,
    String? city,
    String? state,
  }) async {
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'display_name': fullName.trim(),
        'phone': phone.trim(),
        'role': AppConstants.roleClient,
      },
    );

    final uid = res.user?.id;
    if (uid == null) {
      throw const AuthException('Sign up failed to return user id.');
    }
    final now = DateTime.now();

    final user = UserModel(
      uid: uid,
      email: email.trim(),
      fullName: fullName.trim(),
      phone: phone.trim(),
      role: AppConstants.roleClient,
      photoUrl: photoUrl,
      createdAt: now,
      updatedAt: now,
    );

    final client = ClientModel(
      uid: uid,
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      photoUrl: photoUrl,
      address: address,
      city: city,
      state: state,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _supabase.setDoc(AppConfig.usersCollection, uid, user.toMap());
      await _supabase.setDoc(AppConfig.clientsCollection, uid, client.toMap());
    } catch (e) {
      debugPrint('Client profile write: $e');
    }

    return user;
  }

  /// Register a new artisan account with a pending approval status.
  Future<UserModel> registerArtisan({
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
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'display_name': fullName.trim(),
        'phone': phone.trim(),
        'role': AppConstants.roleArtisan,
      },
    );

    final uid = res.user?.id;
    if (uid == null) {
      throw const AuthException('Sign up failed to return user id.');
    }
    final now = DateTime.now();

    final user = UserModel(
      uid: uid,
      email: email.trim(),
      fullName: fullName.trim(),
      phone: phone.trim(),
      role: AppConstants.roleArtisan,
      photoUrl: photoUrl,
      createdAt: now,
      updatedAt: now,
    );

    final artisan = ArtisanModel(
      uid: uid,
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      photoUrl: photoUrl,
      businessName: businessName.trim(),
      trade: trade.trim(),
      categoryId: categoryId,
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
      status: AppConstants.artisanPending,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _supabase.setDoc(AppConfig.usersCollection, uid, user.toMap());
      await _supabase.setDoc(
        AppConfig.artisansCollection,
        uid,
        artisan.toMap(),
      );
    } catch (e) {
      debugPrint('Artisan profile write: $e');
    }

    return user;
  }

  /// Sign in with email and password.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final res = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final uid = res.user?.id;
    if (uid == null) {
      throw const AuthException('Invalid email or password.');
    }

    var data = await _supabase.getDoc(AppConfig.usersCollection, uid);
    final meta = res.user?.userMetadata ?? {};
    final now = DateTime.now();

    if (data == null) {
      final metaName = meta['full_name'] as String? ?? '';
      final metaRole =
          (meta['role'] as String?) ??
          (email.trim().toLowerCase().contains('admin')
              ? AppConstants.roleAdmin
              : AppConstants.roleClient);

      final newUser = UserModel(
        uid: uid,
        email: res.user?.email ?? email.trim(),
        fullName: metaName.isNotEmpty
            ? metaName
            : (res.user?.email?.split('@').first ?? 'User'),
        phone: meta['phone'] as String? ?? '',
        role: metaRole,
        createdAt: now,
        updatedAt: now,
      );
      try {
        await _supabase.setDoc(AppConfig.usersCollection, uid, newUser.toMap());
        data = newUser.toMap();
      } catch (e) {
        debugPrint('Profile auto-creation on login failed: $e');
      }
    } else {
      final existingName = (data['full_name'] as String? ?? '').trim();
      if (existingName.isEmpty) {
        final metaName = meta['full_name'] as String? ?? '';
        final fallbackName = metaName.isNotEmpty
            ? metaName
            : (res.user?.email?.split('@').first ?? 'User');
        data['full_name'] = fallbackName;
        data['updated_at'] = now.toIso8601String();
        try {
          await _supabase.updateDoc(AppConfig.usersCollection, uid, {
            'full_name': fallbackName,
            'updated_at': now.toIso8601String(),
          });
        } catch (e) {
          debugPrint('Filling missing full_name failed: $e');
        }
      }
    }

    if (data == null) {
      throw const AuthException('User profile not found.');
    }
    return UserModel.fromMap(data, uid);
  }

  /// Sign out the current user.
  Future<void> logout() => _client.auth.signOut();

  /// Send a password reset email.
  Future<void> resetPassword(String email) =>
      _client.auth.resetPasswordForEmail(email.trim());

  /// Stream the current user's profile record.
  Stream<UserModel?> currentUserStream() {
    return authStateChanges.asyncExpand((state) async* {
      final user = state.session?.user;
      if (user == null) {
        yield null;
      } else {
        final data = await _supabase.getDoc(AppConfig.usersCollection, user.id);
        if (data == null) {
          yield null;
        } else {
          yield UserModel.fromMap(data, user.id);
        }
      }
    });
  }

  /// Stream a user document by ID in real-time for live suspension/activation updates.
  Stream<UserModel?> streamUser(String uid) {
    return _supabase.docStream(AppConfig.usersCollection, uid).map((data) {
      if (data == null) return null;
      return UserModel.fromMap(data, uid);
    });
  }

  /// Fetch user profile once by uid.
  Future<UserModel?> getUserById(String uid) async {
    final data = await _supabase.getDoc(AppConfig.usersCollection, uid);
    if (data == null) return null;
    return UserModel.fromMap(data, uid);
  }

  /// Fetch client profile by uid.
  Future<ClientModel?> getClientProfile(String uid) async {
    final data = await _supabase.getDoc(AppConfig.clientsCollection, uid);
    if (data == null) return null;
    return ClientModel.fromMap(data, uid);
  }

  /// Fetch artisan profile by uid.
  Future<ArtisanModel?> getArtisanProfile(String uid) async {
    final data = await _supabase.getDoc(AppConfig.artisansCollection, uid);
    if (data == null) return null;
    return ArtisanModel.fromMap(data, uid);
  }

  /// Stream an artisan profile document by ID in real-time.
  Stream<ArtisanModel?> streamArtisanProfile(String uid) {
    return _supabase.docStream(AppConfig.artisansCollection, uid).map((data) {
      if (data == null) return null;
      return ArtisanModel.fromMap(data, uid);
    });
  }

  /// Update FCM token on the user document.
  Future<void> updateFcmToken(String uid, String? token) async {
    await _supabase.updateDoc(AppConfig.usersCollection, uid, {
      'fcm_token': token,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  /// Update client profile fields in both users and clients tables.
  Future<void> updateClientProfile({
    required String uid,
    required String fullName,
    required String phone,
    String? photoUrl,
    String? address,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
  }) async {
    final now = DateTime.now().toIso8601String();
    final clientData = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'updated_at': now,
    };
    final userData = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'updated_at': now,
    };

    if (photoUrl != null) {
      clientData['photo_url'] = photoUrl;
      userData['photo_url'] = photoUrl;
    }
    if (address != null) clientData['address'] = address;
    if (city != null) clientData['city'] = city;
    if (state != null) clientData['state'] = state;
    if (latitude != null) clientData['latitude'] = latitude;
    if (longitude != null) clientData['longitude'] = longitude;

    final batch = _supabase.batch();
    batch.update(AppConfig.clientsCollection, uid, clientData);
    batch.update(AppConfig.usersCollection, uid, userData);
    await batch.commit();
  }
}
