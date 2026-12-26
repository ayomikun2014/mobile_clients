import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/notification_model.dart';
import '../services/supabase_service.dart';

/// In-app notification persistence and read-state management using Supabase.
class NotificationRepository {
  NotificationRepository({SupabaseService? supabase})
    : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;
  final _uuid = const Uuid();

  Stream<List<NotificationModel>> streamUserNotifications(String userId) {
    return _supabase.collectionStream(AppConfig.notificationsCollection).map((
      list,
    ) {
      return list
          .map(NotificationModel.fromMap)
          .where((n) => n.userId == userId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Stream<int> streamUnreadCount(String userId) {
    return streamUserNotifications(
      userId,
    ).map((list) => list.where((n) => !n.isRead).length);
  }

  Future<NotificationModel> create(NotificationModel notification) async {
    final id = notification.id.isEmpty ? _uuid.v4() : notification.id;
    final model = NotificationModel(
      id: id,
      userId: notification.userId,
      title: notification.title,
      body: notification.body,
      type: notification.type,
      referenceId: notification.referenceId,
      data: notification.data,
      createdAt: notification.createdAt,
    );
    await _supabase.setDoc(
      AppConfig.notificationsCollection,
      id,
      model.toMap(),
    );
    return model;
  }

  Future<void> markRead(String notificationId) async {
    await _supabase.updateDoc(
      AppConfig.notificationsCollection,
      notificationId,
      {'is_read': true},
    );
  }

  Future<void> markAllRead(String userId) async {
    final unread = await _supabase.queryCollection(
      AppConfig.notificationsCollection,
      filters: [
        QueryFilter(field: 'user_id', isEqualTo: userId),
        const QueryFilter(field: 'is_read', isEqualTo: false),
      ],
    );

    for (final doc in unread) {
      final id = (doc['id'] ?? doc['uid']).toString();
      await _supabase.updateDoc(AppConfig.notificationsCollection, id, {
        'is_read': true,
      });
    }
  }

  Future<void> delete(String notificationId) async {
    await _supabase.deleteDoc(
      AppConfig.notificationsCollection,
      notificationId,
    );
  }

  Future<void> deleteAllForUser(String userId) async {
    final all = await _supabase.queryCollection(
      AppConfig.notificationsCollection,
      filters: [QueryFilter(field: 'user_id', isEqualTo: userId)],
    );
    for (final doc in all) {
      final id = (doc['id'] ?? doc['uid']).toString();
      await _supabase.deleteDoc(AppConfig.notificationsCollection, id);
    }
  }
}
