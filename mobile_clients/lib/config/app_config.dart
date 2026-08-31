/// Global application configuration constants.
///
/// See README.md and docs/FIREBASE_SETUP.md for setup instructions.
class AppConfig {
  AppConfig._();

  static const String appName = 'ArtisanHub';
  static const String appTagline = 'Connect with trusted local artisans';
  static const String appVersion = '1.0.0';

  /// Supabase credentials — see README.md and docs/SUPABASE_SETUP.md.
  static const String supabaseUrl = 'https://your-project-ref.supabase.co';
  static const String supabaseAnonKey = 'your-supabase-publishable-key';

  /// Default search radius in kilometres for nearby artisans.
  static const double defaultSearchRadiusKm = 15.0;

  /// Maximum image upload size in bytes (5 MB).
  static const int maxImageBytes = 5 * 1024 * 1024;

  /// Supported image extensions for portfolio / booking uploads.
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  /// Firestore collection names — keep in sync with security rules.
  static const String usersCollection = 'users';
  static const String clientsCollection = 'clients';
  static const String artisansCollection = 'artisans';
  static const String categoriesCollection = 'categories';
  static const String bookingsCollection = 'bookings';
  static const String reviewsCollection = 'reviews';
  static const String notificationsCollection = 'notifications';
  static const String messagesCollection = 'messages';
  static const String conversationsCollection = 'conversations';
  static const String favoritesCollection = 'favorites';
  static const String availabilityCollection = 'availability';
  static const String portfolioCollection = 'portfolio';
  static const String activityLogsCollection = 'activity_logs';
  static const String reportsCollection = 'reports';
  static const String paymentsCollection = 'payments';

  /// Default admin seed email (create manually in Supabase Console).
  static const String defaultAdminEmail = 'admin@artisanhub.com';

  /// Currency symbol used for earnings display (no online payments).
  static const String currencySymbol = '₦';

  /// Pagination page size for list queries.
  static const int pageSize = 20;
}
