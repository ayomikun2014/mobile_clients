import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/message_model.dart';
import '../repositories/message_repository.dart';
import '../utils/error_messages.dart';

/// In-app messaging: conversations and active chat thread.
class MessageProvider extends ChangeNotifier {
  MessageProvider({MessageRepository? repository})
    : _repository = repository ?? MessageRepository();

  final MessageRepository _repository;
  StreamSubscription<List<ConversationModel>>? _conversationsSub;
  StreamSubscription<List<MessageModel>>? _messagesSub;

  List<ConversationModel> _conversations = [];
  List<MessageModel> _activeMessages = [];
  ConversationModel? _activeConversation;
  bool _isLoading = false;
  String? _errorMessage;

  List<ConversationModel> get conversations => _conversations;
  List<MessageModel> get activeMessages => _activeMessages;
  ConversationModel? get activeConversation => _activeConversation;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listenConversations(String userId) {
    _conversationsSub?.cancel();
    _conversationsSub = _repository
        .streamConversationsForUser(userId)
        .listen(
          (list) {
            _conversations = list;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  void listenMessages(String conversationId) {
    _messagesSub?.cancel();
    _messagesSub = _repository
        .streamMessages(conversationId)
        .listen(
          (messages) {
            _activeMessages = messages;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  Future<ConversationModel?> openConversation({
    required String currentUserId,
    required String otherUserId,
    required String currentUserName,
    required String otherUserName,
    String? currentUserPhoto,
    String? otherUserPhoto,
    String? bookingId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _activeConversation = await _repository.getOrCreateConversation(
        currentUserId: currentUserId,
        otherUserId: otherUserId,
        currentUserName: currentUserName,
        otherUserName: otherUserName,
        currentUserPhoto: currentUserPhoto,
        otherUserPhoto: otherUserPhoto,
        bookingId: bookingId,
      );
      // Show a brand-new conversation in the inbox immediately rather than
      // waiting on the realtime stream.
      if (!_conversations.any((c) => c.id == _activeConversation!.id)) {
        _conversations = [_activeConversation!, ..._conversations];
      }
      listenMessages(_activeConversation!.id);
      return _activeConversation;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String receiverId,
    required String text,
    String? imageUrl,
  }) async {
    try {
      final sent = await _repository.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        senderName: senderName,
        receiverId: receiverId,
        text: text,
        imageUrl: imageUrl,
      );
      // Show it immediately rather than waiting on the realtime stream.
      if (_activeConversation?.id == conversationId) {
        _activeMessages = [..._activeMessages, sent];
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _repository.markRead(
        conversationId: conversationId,
        userId: userId,
      );
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
    }
  }

  void clearActiveChat() {
    _messagesSub?.cancel();
    _activeConversation = null;
    _activeMessages = [];
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _conversationsSub?.cancel();
    _messagesSub?.cancel();
    super.dispose();
  }
}
