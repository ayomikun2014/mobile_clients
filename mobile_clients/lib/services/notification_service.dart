import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/notification_model.dart';
import '../routes/app_routes.dart';
import '../utils/app_navigator.dart';
import 'firestore_service.dart';

/// Background FCM handler — must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background FCM: ${message.messageId}');
}

/// Push notification orchestration: FCM, local notifications, and Firestore.
class NotificationService {
  /// Shared instance. The token-refresh listener and the id of the signed-in
  /// user live on this object, so every call site has to reach the same one —
  /// `NotificationService()` used to hand out a fresh instance each time,
  /// which put the listener and the user id on different objects.
  factory NotificationService() => _instance;

  static final NotificationService _instance = NotificationService.internal();

  /// Direct constructor, for tests that need to inject fakes.
  NotificationService.internal({
    FirebaseMessaging? messaging,
    FirestoreService? firestoreService,
    FlutterLocalNotificationsPlugin? localNotifications,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _firestore = firestoreService ?? FirestoreService(),
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  final FirebaseMessaging _messaging;
  final FirestoreService _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final _uuid = const Uuid();

  static const String _androidChannelId = 'artisan_hub_notifications';
  static const String _androidChannelName = 'ArtisanHub Notifications';
  static const String _androidChannelDescription =
      'Booking updates, reviews, and account alerts';

  bool _initialized = false;

  /// Initialise FCM and local notification channels.
  Future<void> init() async {
    if (_initialized) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _createAndroidNotificationChannel();

    // Android 13+ shows nothing at all until POST_NOTIFICATIONS is granted,
    // and the prompt only appears if something asks. This was never called,
    // so no permission dialog ever appeared and no push could be displayed.
    try {
      await requestPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // A token can be rotated by the OS at any time. Without this the row in
    // `users.fcm_token` goes stale and pushes silently stop arriving.
    _messaging.onTokenRefresh.listen((token) async {
      final userId = _currentUserId;
      if (userId == null || userId.isEmpty) return;
      await _persistToken(userId, token);
    });

    // The app can also be launched *by* a notification from a cold start, in
    // which case no stream ever fires.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _routeFromData(initialMessage.data);
    }

    _initialized = true;
  }

  /// The user whose token we are keeping current.
  String? _currentUserId;

  /// Request notification permission (FCM + local on iOS).
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// Retrieve the current FCM device token.
  Future<String?> getFcmToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('FCM token error: $e');
      return null;
    }
  }

  /// Persist the FCM token locally and on the user's Supabase record.
  Future<void> saveFcmTokenToUser(String userId) async {
    _currentUserId = userId;
    final token = await getFcmToken();
    if (token == null || token.isEmpty) return;
    await _persistToken(userId, token);
  }

  Future<void> _persistToken(String userId, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefFcmToken, token);

    await _firestore.updateDoc(
      AppConfig.usersCollection,
      userId,
      {
        'fcm_token': token,
        'updated_at': DateTime.now().toIso8601String(),
      },
    );

    // Also register the install in user_devices. ArtisanHub and ArtisanLink are
    // separate Android packages with separate tokens, so the single column on
    // `users` cannot hold both; whichever app signed in last would win.
    try {
      await _firestore.client.from('user_devices').upsert({
        'token': token,
        'user_id': userId,
        'app': 'artisanhub',
        'platform': defaultTargetPlatform.name,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Could not register device for push: $e');
    }
  }

  /// Remove the stored FCM token on sign-out.
  Future<void> clearFcmToken(String userId) async {
    _currentUserId = null;
    final token = await getFcmToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _firestore.client.from('user_devices').delete().eq('token', token);
      } catch (e) {
        debugPrint('Could not release device registration: $e');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefFcmToken);

    await _firestore.updateDoc(
      AppConfig.usersCollection,
      userId,
      {
        'fcm_token': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Display a local notification immediately.
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: payload,
    );
  }

  /// Create an in-app notification document in Firestore.
  Future<NotificationModel> createNotificationDocument({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? referenceId,
    Map<String, dynamic> data = const {},
  }) async {
    final id = _uuid.v4();
    final notification = NotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      referenceId: referenceId,
      data: data,
      createdAt: DateTime.now(),
    );

    // insertDoc, not setDoc: upserting here trips the UPDATE policy and the
    // row is rejected whenever it is addressed to the other party.
    await _firestore.insertDoc(
      AppConfig.notificationsCollection,
      id,
      notification.toMap(),
    );

    return notification;
  }

  /// Create a Firestore notification and show a local banner.
  Future<NotificationModel> sendInAppNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? referenceId,
    Map<String, dynamic> data = const {},
    bool showBanner = true,
  }) async {
    final notification = await createNotificationDocument(
      userId: userId,
      title: title,
      body: body,
      type: type,
      referenceId: referenceId,
      data: data,
    );

    if (showBanner) {
      await showLocalNotification(
        id: notification.id.hashCode,
        title: title,
        body: body,
        payload: jsonEncode({
          'type': type,
          'referenceId': referenceId,
          'notificationId': notification.id,
        }),
      );
    }

    return notification;
  }

  // ---------------------------------------------------------------------------
  // Booking notification helpers
  // ---------------------------------------------------------------------------

  Future<NotificationModel> notifyBookingRequested({
    required String artisanUserId,
    required String bookingId,
    required String clientName,
    required String serviceName,
  }) {
    return sendInAppNotification(
      userId: artisanUserId,
      title: 'New Booking Request',
      body: '$clientName requested $serviceName.',
      type: AppConstants.notifyBookingRequested,
      referenceId: bookingId,
      data: {
        'bookingId': bookingId,
        'clientName': clientName,
        'serviceName': serviceName,
      },
    );
  }

  Future<NotificationModel> notifyBookingAccepted({
    required String clientUserId,
    required String bookingId,
    required String artisanName,
  }) {
    return sendInAppNotification(
      userId: clientUserId,
      title: 'Booking Accepted',
      body: '$artisanName accepted your booking.',
      type: AppConstants.notifyBookingAccepted,
      referenceId: bookingId,
      data: {'bookingId': bookingId, 'artisanName': artisanName},
    );
  }

  Future<NotificationModel> notifyBookingRejected({
    required String clientUserId,
    required String bookingId,
    required String artisanName,
    String? reason,
  }) {
    return sendInAppNotification(
      userId: clientUserId,
      title: 'Booking Declined',
      body: reason != null && reason.isNotEmpty
          ? '$artisanName declined: $reason'
          : '$artisanName declined your booking request.',
      type: AppConstants.notifyBookingRejected,
      referenceId: bookingId,
      data: {
        'bookingId': bookingId,
        'artisanName': artisanName,
        if (reason != null) 'reason': reason,
      },
    );
  }

  Future<NotificationModel> notifyBookingCompleted({
    required String clientUserId,
    required String bookingId,
    required String artisanName,
  }) {
    return sendInAppNotification(
      userId: clientUserId,
      title: 'Booking Completed',
      body: '$artisanName marked your booking as completed.',
      type: AppConstants.notifyBookingCompleted,
      referenceId: bookingId,
      data: {'bookingId': bookingId, 'artisanName': artisanName},
    );
  }

  Future<NotificationModel> notifyBookingCancelled({
    required String recipientUserId,
    required String bookingId,
    required String cancelledByName,
  }) {
    return sendInAppNotification(
      userId: recipientUserId,
      title: 'Booking Cancelled',
      body: '$cancelledByName cancelled the booking.',
      type: AppConstants.notifyBookingCancelled,
      referenceId: bookingId,
      data: {'bookingId': bookingId, 'cancelledBy': cancelledByName},
    );
  }

  Future<NotificationModel> notifyBookingRescheduled({
    required String recipientUserId,
    required String bookingId,
    required String rescheduledByName,
    required String newDateTime,
  }) {
    return sendInAppNotification(
      userId: recipientUserId,
      title: 'Booking Rescheduled',
      body: '$rescheduledByName rescheduled to $newDateTime.',
      type: AppConstants.notifyBookingRescheduled,
      referenceId: bookingId,
      data: {
        'bookingId': bookingId,
        'rescheduledBy': rescheduledByName,
        'newDateTime': newDateTime,
      },
    );
  }

  Future<NotificationModel> notifyBookingReminder({
    required String userId,
    required String bookingId,
    required String reminderMessage,
  }) {
    return sendInAppNotification(
      userId: userId,
      title: 'Booking Reminder',
      body: reminderMessage,
      type: AppConstants.notifyBookingReminder,
      referenceId: bookingId,
      data: {'bookingId': bookingId},
    );
  }

  // ---------------------------------------------------------------------------
  // Review & profile approval helpers
  // ---------------------------------------------------------------------------

  Future<NotificationModel> notifyNewReview({
    required String artisanUserId,
    required String reviewId,
    required String clientName,
    required double rating,
  }) {
    return sendInAppNotification(
      userId: artisanUserId,
      title: 'New Review',
      body: '$clientName left a ${rating.toStringAsFixed(1)}-star review.',
      type: AppConstants.notifyNewReview,
      referenceId: reviewId,
      data: {
        'reviewId': reviewId,
        'clientName': clientName,
        'rating': rating,
      },
    );
  }

  Future<NotificationModel> notifyProfileApproved({
    required String artisanUserId,
  }) {
    return sendInAppNotification(
      userId: artisanUserId,
      title: 'Profile Approved',
      body: 'Your artisan profile has been approved. You can now receive bookings!',
      type: AppConstants.notifyProfileApproved,
      data: {'status': AppConstants.artisanApproved},
    );
  }

  Future<NotificationModel> notifyProfileSuspended({
    required String artisanUserId,
    String? reason,
  }) {
    return sendInAppNotification(
      userId: artisanUserId,
      title: 'Profile Suspended',
      body: reason != null && reason.isNotEmpty
          ? 'Your profile was suspended: $reason'
          : 'Your artisan profile has been suspended. Contact support.',
      type: AppConstants.notifyProfileSuspended,
      data: {
        'status': AppConstants.artisanSuspended,
        if (reason != null) 'reason': reason,
      },
    );
  }

  Future<NotificationModel> notifyNewMessage({
    required String recipientUserId,
    required String conversationId,
    required String senderName,
    required String messagePreview,
  }) {
    return sendInAppNotification(
      userId: recipientUserId,
      title: 'Message from $senderName',
      body: messagePreview,
      type: AppConstants.notifyNewMessage,
      referenceId: conversationId,
      data: {
        'conversationId': conversationId,
        'senderName': senderName,
      },
    );
  }

  Future<NotificationModel> notifyEmergencyRequest({
    required String artisanUserId,
    required String bookingId,
    required String clientName,
    required String serviceName,
  }) {
    return sendInAppNotification(
      userId: artisanUserId,
      title: 'Emergency Request',
      body: '$clientName needs urgent help with $serviceName.',
      type: AppConstants.notifyEmergency,
      referenceId: bookingId,
      data: {
        'bookingId': bookingId,
        'clientName': clientName,
        'serviceName': serviceName,
        'isEmergency': true,
      },
    );
  }

  Future<void> _createAndroidNotificationChannel() async {
    const channel = AndroidNotificationChannel(
      _androidChannelId,
      _androidChannelName,
      description: _androidChannelDescription,
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    showLocalNotification(
      id: message.hashCode,
      title: notification.title ?? AppConfig.appName,
      body: notification.body ?? '',
      payload: jsonEncode(message.data),
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    _routeFromData(message.data);
  }

  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      _routeFromData(data);
    } catch (e) {
      debugPrint('Could not read notification payload: $e');
    }
  }

  /// Sends the user to whatever the notification is about. Falls back to the
  /// notifications list when the payload does not say.
  void _routeFromData(Map<String, dynamic> data) {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;

    final type = (data['type'] ?? '').toString();
    final referenceId =
        (data['referenceId'] ?? data['reference_id'] ?? data['bookingId'])
            ?.toString();

    if (type.startsWith('booking') && referenceId != null && referenceId.isNotEmpty) {
      navigator.pushNamed(AppRoutes.bookingDetails, arguments: referenceId);
      return;
    }

    if (type.contains('message') || type.contains('chat')) {
      final otherUserId = (data['otherUserId'] ?? data['senderId'])?.toString();
      final otherUserName =
          (data['otherUserName'] ?? data['senderName'])?.toString();
      if (otherUserId != null && otherUserId.isNotEmpty) {
        navigator.pushNamed(AppRoutes.chat, arguments: {
          'otherUserId': otherUserId,
          'otherUserName': otherUserName ?? 'Chat',
        });
      } else {
        navigator.pushNamed(AppRoutes.messages);
      }
      return;
    }

    navigator.pushNamed(AppRoutes.notifications);
  }
}
