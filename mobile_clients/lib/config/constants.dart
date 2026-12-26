/// Domain constants shared across the ArtisanHub application.
class AppConstants {
  AppConstants._();

  /// Supported user roles for role-based access control.
  static const String roleClient = 'client';
  static const String roleArtisan = 'artisan';
  static const String roleAdmin = 'admin';

  /// Booking lifecycle statuses.
  static const String bookingPending = 'pending';
  static const String bookingAccepted = 'accepted';
  static const String bookingRejected = 'rejected';
  static const String bookingInProgress = 'in_progress';
  static const String bookingCompleted = 'completed';
  static const String bookingCancelled = 'cancelled';
  static const String bookingRescheduled = 'rescheduled';

  static const List<String> bookingStatuses = [
    bookingPending,
    bookingAccepted,
    bookingRejected,
    bookingInProgress,
    bookingCompleted,
    bookingCancelled,
    bookingRescheduled,
  ];

  /// Artisan account moderation statuses.
  static const String artisanPending = 'pending';
  static const String artisanApproved = 'approved';
  static const String artisanSuspended = 'suspended';
  static const String artisanRejected = 'rejected';

  /// Default service categories shipped with the app.
  static const List<Map<String, String>> defaultCategories = [
    {'id': 'plumber', 'name': 'Plumber', 'icon': 'plumbing'},
    {'id': 'electrician', 'name': 'Electrician', 'icon': 'electrical_services'},
    {'id': 'carpenter', 'name': 'Carpenter', 'icon': 'carpenter'},
    {'id': 'painter', 'name': 'Painter', 'icon': 'format_paint'},
    {'id': 'welder', 'name': 'Welder', 'icon': 'build'},
    {'id': 'mechanic', 'name': 'Mechanic', 'icon': 'car_repair'},
    {'id': 'pop_installer', 'name': 'POP Installer', 'icon': 'roofing'},
    {'id': 'tiler', 'name': 'Tiler', 'icon': 'grid_on'},
    {'id': 'bricklayer', 'name': 'Bricklayer', 'icon': 'foundation'},
    {
      'id': 'generator_technician',
      'name': 'Generator Technician',
      'icon': 'power',
    },
    {'id': 'ac_technician', 'name': 'AC Technician', 'icon': 'ac_unit'},
    {'id': 'solar_installer', 'name': 'Solar Installer', 'icon': 'solar_power'},
    {'id': 'cleaner', 'name': 'Cleaner', 'icon': 'cleaning_services'},
    {'id': 'furniture_maker', 'name': 'Furniture Maker', 'icon': 'chair'},
    {
      'id': 'borehole_technician',
      'name': 'Borehole Technician',
      'icon': 'water_drop',
    },
    {'id': 'tailor', 'name': 'Tailor', 'icon': 'checkroom'},
    {'id': 'fashion_designer', 'name': 'Fashion Designer', 'icon': 'style'},
    {'id': 'hair_stylist', 'name': 'Hair Stylist', 'icon': 'face'},
    {'id': 'makeup_artist', 'name': 'Makeup Artist', 'icon': 'brush'},
    {
      'id': 'phone_repair',
      'name': 'Phone Repair Technician',
      'icon': 'phone_android',
    },
    {
      'id': 'computer_technician',
      'name': 'Computer Technician',
      'icon': 'computer',
    },
    {'id': 'photographer', 'name': 'Photographer', 'icon': 'camera_alt'},
    {'id': 'event_decorator', 'name': 'Event Decorator', 'icon': 'celebration'},
  ];

  /// Notification type keys used by FCM + in-app notifications.
  static const String notifyBookingRequested = 'booking_requested';
  static const String notifyBookingAccepted = 'booking_accepted';
  static const String notifyBookingRejected = 'booking_rejected';
  static const String notifyBookingCompleted = 'booking_completed';
  static const String notifyBookingCancelled = 'booking_cancelled';
  static const String notifyBookingRescheduled = 'booking_rescheduled';
  static const String notifyNewReview = 'new_review';
  static const String notifyProfileApproved = 'profile_approved';
  static const String notifyProfileSuspended = 'profile_suspended';
  static const String notifyNewMessage = 'new_message';
  static const String notifyBookingReminder = 'booking_reminder';
  static const String notifyEmergency = 'emergency_request';

  /// SharedPreferences keys.
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefThemeMode = 'theme_mode';
  static const String prefRecentArtisans = 'recent_artisans';
  static const String prefFcmToken = 'fcm_token';

  static const List<String> timeSlots = [
    '08:00 AM',
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '01:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
    '05:00 PM',
    '06:00 PM',
  ];
}
