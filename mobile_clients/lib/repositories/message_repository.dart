import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/message_model.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';

/// Chat conversations and messages stored in Supabase.
class MessageRepository {
  MessageRepository({
    SupabaseService? supabase,
    NotificationService? notifications,
  }) : _supabase = supabase ?? SupabaseService(),
       _notifications = notifications ?? NotificationService();

  final SupabaseService _supabase;
  final NotificationService _notifications;
  final _uuid = const Uuid();

  /// Get an existing conversation or create a new one between two users.
  Future<ConversationModel> getOrCreateConversation({
    required String currentUserId,
    required String otherUserId,
    required String currentUserName,
    required String otherUserName,
    String? currentUserPhoto,
    String? otherUserPhoto,
    String? bookingId,
  }) async {
    final participants = [currentUserId, otherUserId]..sort();
    final conversationId = participants.join('_');

    final doc = await _supabase.getDoc(
      AppConfig.conversationsCollection,
      conversationId,
    );
    if (doc != null) {
      return ConversationModel.fromMap(doc, conversationId);
    }

    final now = DateTime.now();
    final conversation = ConversationModel(
      id: conversationId,
      participantIds: participants,
      participantNames: {
        currentUserId: currentUserName,
        otherUserId: otherUserName,
      },
      participantPhotos: {
        currentUserId: currentUserPhoto,
        otherUserId: otherUserPhoto,
      },
      lastMessageAt: now,
      unreadCounts: {currentUserId: 0, otherUserId: 0},
      bookingId: bookingId,
    );

    await _supabase.setDoc(
      AppConfig.conversationsCollection,
      conversationId,
      conversation.toMap(),
    );
    return conversation;
  }

  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String receiverId,
    required String text,
    String? imageUrl,
  }) async {
    final now = DateTime.now();
    final messageId = _uuid.v4();

    final message = MessageModel(
      id: messageId,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      receiverId: receiverId,
      text: text,
      imageUrl: imageUrl,
      createdAt: now,
    );

    await _supabase.setDoc(
      AppConfig.messagesCollection,
      messageId,
      message.toMap(),
    );

    final convDoc = await _supabase.getDoc(
      AppConfig.conversationsCollection,
      conversationId,
    );
    if (convDoc != null) {
      final conv = ConversationModel.fromMap(convDoc, conversationId);
      final unread = Map<String, int>.from(conv.unreadCounts);
      unread[receiverId] = (unread[receiverId] ?? 0) + 1;

      final isClient =
          conv.participantIds.isNotEmpty &&
          conv.participantIds.first == receiverId;

      await _supabase
          .updateDoc(AppConfig.conversationsCollection, conversationId, {
            'last_message': text.isNotEmpty ? text : '[Image]',
            'last_message_sender_id': senderId,
            'last_message_time': now.toIso8601String(),
            if (isClient)
              'unread_count_client': unread[receiverId]
            else
              'unread_count_artisan': unread[receiverId],
            'updated_at': now.toIso8601String(),
          });
    }

    // Sending a message raised no notification at all, so the recipient got
    // no push. Best-effort: never lose the message over a failed notice.
    try {
      await _notifications.sendInAppNotification(
        userId: receiverId,
        title: senderName,
        body: text.isNotEmpty ? text : 'Sent a photo',
        type: AppConstants.notifyNewMessage,
        referenceId: conversationId,
        data: {
          'chatId': conversationId,
          'otherUserId': senderId,
          'otherUserName': senderName,
        },
      );
    } catch (_) {
      // Ignored on purpose.
    }

    return message;
  }

  Stream<List<ConversationModel>> streamConversationsForUser(String userId) {
    return _supabase.collectionStream(AppConfig.conversationsCollection).map((
      list,
    ) {
      return list
          .map(ConversationModel.fromMap)
          .where((c) => c.participantIds.contains(userId))
          .toList()
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    });
  }

  Stream<List<MessageModel>> streamMessages(String conversationId) {
    return _supabase.collectionStream(AppConfig.messagesCollection).map((list) {
      return list
          .map(MessageModel.fromMap)
          .where((m) => m.conversationId == conversationId)
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    });
  }

  Future<void> markRead({
    required String conversationId,
    required String userId,
  }) async {
    final unread = await _supabase.queryCollection(
      AppConfig.messagesCollection,
      filters: [
        QueryFilter(field: 'conversation_id', isEqualTo: conversationId),
        QueryFilter(field: 'recipient_id', isEqualTo: userId),
        const QueryFilter(field: 'is_read', isEqualTo: false),
      ],
    );

    for (final doc in unread) {
      final msgId = (doc['id'] ?? doc['uid']).toString();
      await _supabase.updateDoc(AppConfig.messagesCollection, msgId, {
        'is_read': true,
      });
    }

    final convDoc = await _supabase.getDoc(
      AppConfig.conversationsCollection,
      conversationId,
    );
    if (convDoc != null) {
      final conv = ConversationModel.fromMap(convDoc, conversationId);
      final isClient =
          conv.participantIds.isNotEmpty && conv.participantIds.first == userId;

      await _supabase.updateDoc(
        AppConfig.conversationsCollection,
        conversationId,
        {if (isClient) 'unread_count_client': 0 else 'unread_count_artisan': 0},
      );
    }
  }

  Future<ConversationModel?> getConversation(String conversationId) async {
    final doc = await _supabase.getDoc(
      AppConfig.conversationsCollection,
      conversationId,
    );
    if (doc == null) return null;
    return ConversationModel.fromMap(doc, conversationId);
  }
}
