import 'package:equatable/equatable.dart';

/// Chat message record in the `messages` table.
class MessageModel extends Equatable {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String text;
  final String? imageUrl;
  final bool isRead;
  final DateTime createdAt;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.text,
    this.imageUrl,
    this.isRead = false,
    required this.createdAt,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    return MessageModel(
      id: docId,
      conversationId:
          (map['conversation_id'] ?? map['conversationId'] as String?) ?? '',
      senderId: (map['sender_id'] ?? map['senderId'] as String?) ?? '',
      senderName: (map['sender_name'] ?? map['senderName'] as String?) ?? '',
      receiverId: (map['recipient_id'] ?? map['receiverId'] as String?) ?? '',
      text: (map['content'] ?? map['text'] as String?) ?? '',
      imageUrl: (map['image_url'] ?? map['imageUrl']) as String?,
      isRead: (map['is_read'] ?? map['isRead']) as bool? ?? false,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'sender_name': senderName,
      'recipient_id': receiverId,
      'content': text,
      'image_url': imageUrl,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, conversationId, text, createdAt];
}

/// Conversation metadata record in the `conversations` table.
class ConversationModel extends Equatable {
  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final Map<String, String?> participantPhotos;
  final String lastMessage;
  final String lastSenderId;
  final DateTime lastMessageAt;
  final Map<String, int> unreadCounts;
  final String? bookingId;

  const ConversationModel({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.participantPhotos = const {},
    this.lastMessage = '',
    this.lastSenderId = '',
    required this.lastMessageAt,
    this.unreadCounts = const {},
    this.bookingId,
  });

  factory ConversationModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? '').toString();

    final clientId = (map['client_id'] ?? map['clientId'] as String?) ?? '';
    final artisanId = (map['artisan_id'] ?? map['artisanId'] as String?) ?? '';

    final participantIds = List<String>.from(
      map['participantIds'] ??
          (clientId.isNotEmpty && artisanId.isNotEmpty
              ? [clientId, artisanId]
              : []),
    );

    final clientName =
        (map['client_name'] ?? map['clientName'] as String?) ?? '';
    final artisanName =
        (map['artisan_name'] ?? map['artisanName'] as String?) ?? '';
    final participantNames = <String, String>{
      if (clientId.isNotEmpty) clientId: clientName,
      if (artisanId.isNotEmpty) artisanId: artisanName,
      ...Map<String, String>.from(map['participantNames'] ?? {}),
    };

    final clientPhoto =
        (map['client_photo_url'] ?? map['clientPhotoUrl']) as String?;
    final artisanPhoto =
        (map['artisan_photo_url'] ?? map['artisanPhotoUrl']) as String?;
    final participantPhotos = <String, String?>{
      if (clientId.isNotEmpty) clientId: clientPhoto,
      if (artisanId.isNotEmpty) artisanId: artisanPhoto,
      ...Map<String, String?>.from(
        (map['participantPhotos'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, v as String?),
        ),
      ),
    };

    final unreadClient =
        (map['unread_count_client'] ?? map['unreadCountClient'] as num?)
            ?.toInt() ??
        0;
    final unreadArtisan =
        (map['unread_count_artisan'] ?? map['unreadCountArtisan'] as num?)
            ?.toInt() ??
        0;
    final unreadCounts = <String, int>{
      if (clientId.isNotEmpty) clientId: unreadClient,
      if (artisanId.isNotEmpty) artisanId: unreadArtisan,
      ...Map<String, int>.from(
        (map['unreadCounts'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num).toInt()),
        ),
      ),
    };

    return ConversationModel(
      id: docId,
      participantIds: participantIds,
      participantNames: participantNames,
      participantPhotos: participantPhotos,
      lastMessage: (map['last_message'] ?? map['lastMessage'] as String?) ?? '',
      lastSenderId:
          (map['last_message_sender_id'] ?? map['lastSenderId'] as String?) ??
          '',
      lastMessageAt: _parseDate(
        map['last_message_time'] ?? map['lastMessageAt'],
      ),
      unreadCounts: unreadCounts,
      bookingId: (map['booking_id'] ?? map['bookingId']) as String?,
    );
  }

  Map<String, dynamic> toMap() {
    final clientId = participantIds.isNotEmpty ? participantIds.first : '';
    final artisanId = participantIds.length > 1 ? participantIds[1] : '';
    return {
      'id': id,
      'client_id': clientId,
      'artisan_id': artisanId,
      'client_name': participantNames[clientId] ?? '',
      'artisan_name': participantNames[artisanId] ?? '',
      'client_photo_url': participantPhotos[clientId],
      'artisan_photo_url': participantPhotos[artisanId],
      'last_message': lastMessage,
      'last_message_sender_id': lastSenderId.isEmpty ? null : lastSenderId,
      'last_message_time': lastMessageAt.toIso8601String(),
      'booking_id': bookingId,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  String otherParticipantName(String currentUserId) {
    final otherId = participantIds.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
    return participantNames[otherId] ?? 'User';
  }

  String? otherParticipantPhoto(String currentUserId) {
    final otherId = participantIds.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
    return participantPhotos[otherId];
  }

  String otherParticipantId(String currentUserId) {
    return participantIds.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
  }

  int unreadFor(String userId) => unreadCounts[userId] ?? 0;

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, lastMessage, lastMessageAt];
}
