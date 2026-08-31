import 'package:flutter/material.dart';

import '../config/constants.dart';
import '../providers/auth_provider.dart';

/// Named route path constants for ArtisanHub navigation.
class AppRoutes {
  AppRoutes._();

  // ── Auth ──────────────────────────────────────────────────────────────
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  /// Legacy artisan registration path used by login screen.
  static const String registerArtisan = '/register/artisan';
  static const String registerClient = '/register/client';

  // ── Role home ─────────────────────────────────────────────────────────
  static const String clientHome = '/client-home';
  static const String artisanHome = '/artisan/home';
  static const String adminHome = '/admin/home';

  // ── Client discovery & booking ─────────────────────────────────────────
  static const String search = '/search';
  static const String mapView = '/map-view';
  static const String artisanDetails = '/artisan-details';
  static const String createBooking = '/create-booking';
  static const String bookingDetails = '/booking/details';
  static const String bookingHistory = '/booking-history';
  static const String favorites = '/favorites';

  // ── Communication ─────────────────────────────────────────────────────
  static const String notifications = '/notifications';
  static const String messages = '/messages';
  static const String chat = '/chat';

  // ── Reviews ───────────────────────────────────────────────────────────
  static const String reviews = '/reviews';
  static const String writeReview = '/write-review';

  // ── Profile ───────────────────────────────────────────────────────────
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String portfolio = '/artisan/portfolio';
  static const String settings = '/settings';

  // ── Artisan tools ───────────────────────────────────────────────────────
  static const String artisanAvailability = '/artisan/availability';
  static const String artisanEarnings = '/artisan/earnings';
  static const String artisanServices = '/artisan/services';
  static const String editArtisanProfile = '/artisan/profile/edit';

  /// Legacy aliases used across artisan screens.
  static const String availability = artisanAvailability;
  static const String earnings = artisanEarnings;

  // ── Admin ─────────────────────────────────────────────────────────────
  static const String adminUsers = '/admin/users';
  static const String adminArtisans = '/admin/artisans';
  static const String adminCategories = '/admin/categories';
  static const String adminReviews = '/admin/reviews';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminNotifications = '/admin/notifications';

  /// Legacy aliases used by admin drawer and dashboard.
  static const String manageUsers = adminUsers;
  static const String manageArtisans = adminArtisans;
  static const String manageCategories = adminCategories;
  static const String manageReviews = adminReviews;

  /// Routes authenticated users to the correct role home screen.
  static void navigateToRoleHome(BuildContext context, AuthProvider auth) {
    final route = switch (auth.user?.role) {
      AppConstants.roleAdmin => adminHome,
      AppConstants.roleArtisan => artisanHome,
      AppConstants.roleClient => clientHome,
      _ => login,
    };
    Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);
  }
}
