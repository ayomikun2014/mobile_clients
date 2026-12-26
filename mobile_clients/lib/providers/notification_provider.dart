import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';
import '../utils/error_messages.dart';

/// In-app notification list and unread badge count.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationRepository? repository})
    : _repository = repository ?? NotificationRepository();

  final NotificationRepository _repository;
  StreamSubscription<List<NotificationModel>>? _notificationsSub;
  StreamSubscription<int>? _unreadSub;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listen(String userId) {
    _notificationsSub?.cancel();
    _unreadSub?.cancel();

    _notificationsSub = _repository
        .streamUserNotifications(userId)
        .listen(
          (list) {
            _notifications = list;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );

    _unreadSub = _repository
        .streamUnreadCount(userId)
        .listen(
          (count) {
            _unreadCount = count;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('Unread count stream error: $e');
          },
        );
  }

  Future<bool> markRead(String notificationId) async {
    try {
      await _repository.markRead(notificationId);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAllRead(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.markAllRead(userId);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteNotification(String notificationId) async {
    try {
      await _repository.delete(notificationId);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _notificationsSub?.cancel();
    _unreadSub?.cancel();
    super.dispose();
  }
}
