import 'package:flutter/material.dart';

import '../models/artisan_model.dart';
import '../models/booking_model.dart';
import '../models/review_model.dart';
import '../screens/admin/admin_analytics_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_notifications_screen.dart';
import '../screens/admin/manage_artisans_screen.dart';
import '../screens/admin/manage_categories_screen.dart';
import '../screens/admin/manage_reviews_screen.dart';
import '../screens/admin/manage_users_screen.dart';
import '../screens/artisan/artisan_home_screen.dart';
import '../screens/artisan/artisan_services_screen.dart';
import '../screens/artisan/availability_screen.dart';
import '../screens/artisan/earnings_screen.dart';
import '../screens/artisan/edit_artisan_profile_screen.dart';
import '../screens/artisan/portfolio_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_artisan_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/client/artisan_details_screen.dart';
import '../screens/client/booking_history_screen.dart';
import '../screens/client/client_home_screen.dart';
import '../screens/client/create_booking_screen.dart';
import '../screens/client/edit_profile_screen.dart';
import '../screens/client/favorites_screen.dart';
import '../screens/client/map_view_screen.dart';
import '../screens/client/messages_screen.dart';
import '../screens/client/notifications_screen.dart';
import '../screens/client/profile_screen.dart';
import '../screens/client/reviews_screen.dart';
import '../screens/client/search_screen.dart';
import '../screens/client/settings_screen.dart';
import '../screens/client/write_review_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/shared/booking_details_screen.dart';
import '../screens/shared/chat_screen.dart';
import '../screens/splash/splash_screen.dart';
import 'app_routes.dart';

/// Central route generator mapping [AppRoutes] to screen widgets.
class AppRouter {
  AppRouter._();

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      // Auth
      case AppRoutes.splash:
        return _page(const SplashScreen(), settings);
      case AppRoutes.onboarding:
        return _page(const OnboardingScreen(), settings);
      case AppRoutes.login:
        return _page(const LoginScreen(), settings);
      case AppRoutes.register:
        return _page(const RegisterScreen(), settings);
      case AppRoutes.registerArtisan:
        return _page(const RegisterArtisanScreen(), settings);
      case AppRoutes.forgotPassword:
        return _page(const ForgotPasswordScreen(), settings);

      // Role home
      case AppRoutes.clientHome:
        return _page(const ClientHomeScreen(), settings);
      case AppRoutes.artisanHome:
        return _page(const ArtisanHomeScreen(), settings);
      case AppRoutes.adminHome:
        return _page(const AdminDashboardScreen(), settings);

      // Client discovery & booking
      case AppRoutes.search:
        return _page(const SearchScreen(), settings);
      case AppRoutes.mapView:
        return _page(const MapViewScreen(), settings);
      case AppRoutes.artisanDetails:
        final artisanId = _stringArg(settings.arguments);
        if (artisanId == null) {
          return _page(const _RouteError('Missing artisan ID'), settings);
        }
        return _page(ArtisanDetailsScreen(artisanId: artisanId), settings);
      case AppRoutes.createBooking:
        final artisan = settings.arguments as ArtisanModel?;
        if (artisan == null) {
          return _page(
            const _RouteError('Missing artisan for booking'),
            settings,
          );
        }
        return _page(CreateBookingScreen(artisan: artisan), settings);
      case AppRoutes.bookingDetails:
        final bookingId = _stringArg(settings.arguments);
        if (bookingId == null) {
          return _page(const _RouteError('Missing booking ID'), settings);
        }
        return _page(BookingDetailsScreen(bookingId: bookingId), settings);
      case AppRoutes.bookingHistory:
        return _page(const BookingHistoryScreen(), settings);
      case AppRoutes.favorites:
        return _page(const FavoritesScreen(), settings);

      // Communication
      case AppRoutes.notifications:
        return _page(const NotificationsScreen(), settings);
      case AppRoutes.messages:
        return _page(const MessagesScreen(), settings);
      case AppRoutes.chat:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null) {
          return _page(const _RouteError('Missing chat arguments'), settings);
        }
        return _page(
          ChatScreen(
            otherUserId: args['otherUserId'] as String,
            otherUserName: args['otherUserName'] as String,
            otherUserPhoto: args['otherUserPhoto'] as String?,
            bookingId: args['bookingId'] as String?,
          ),
          settings,
        );

      // Reviews
      case AppRoutes.reviews:
        final artisanId = _stringArg(settings.arguments);
        if (artisanId == null) {
          return _page(
            const _RouteError('Missing artisan ID for reviews'),
            settings,
          );
        }
        return _page(ReviewsScreen(artisanId: artisanId), settings);
      case AppRoutes.writeReview:
        final args = settings.arguments;
        if (args is Map<String, dynamic>) {
          return _page(
            WriteReviewScreen(
              booking: args['booking'] as BookingModel?,
              existingReview: args['review'] as ReviewModel?,
            ),
            settings,
          );
        }
        if (args is BookingModel) {
          return _page(WriteReviewScreen(booking: args), settings);
        }
        return _page(const _RouteError('Missing booking for review'), settings);

      // Profile
      case AppRoutes.profile:
        return _page(const ProfileScreen(), settings);
      case AppRoutes.editProfile:
        return _page(const EditProfileScreen(), settings);
      case AppRoutes.editArtisanProfile:
        return _page(const EditArtisanProfileScreen(), settings);
      case AppRoutes.portfolio:
        return _page(const PortfolioScreen(), settings);
      case AppRoutes.settings:
        return _page(const SettingsScreen(), settings);

      // Artisan tools
      case AppRoutes.artisanAvailability:
        return _page(const AvailabilityScreen(), settings);
      case AppRoutes.artisanEarnings:
        return _page(const EarningsScreen(), settings);
      case AppRoutes.artisanServices:
        return _page(const ArtisanServicesScreen(), settings);

      // Admin
      case AppRoutes.adminUsers:
        return _page(const ManageUsersScreen(), settings);
      case AppRoutes.adminArtisans:
        return _page(const ManageArtisansScreen(), settings);
      case AppRoutes.adminCategories:
        return _page(const ManageCategoriesScreen(), settings);
      case AppRoutes.adminReviews:
        return _page(const ManageReviewsScreen(), settings);
      case AppRoutes.adminAnalytics:
        return _page(const AdminAnalyticsScreen(), settings);
      case AppRoutes.adminNotifications:
        return _page(const AdminNotificationsScreen(), settings);

      default:
        return _page(
          _RouteError('Route not found: ${settings.name}'),
          settings,
        );
    }
  }

  static String? _stringArg(Object? arguments) {
    if (arguments is String) return arguments;
    if (arguments is Map<String, dynamic>) {
      return arguments['id'] as String? ??
          arguments['artisanId'] as String? ??
          arguments['bookingId'] as String?;
    }
    return null;
  }

  static MaterialPageRoute<dynamic> _page(
    Widget child,
    RouteSettings settings,
  ) {
    return MaterialPageRoute(settings: settings, builder: (_) => child);
  }
}

class _RouteError extends StatelessWidget {
  const _RouteError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Navigation Error')),
      body: Center(child: Text(message)),
    );
  }
}
