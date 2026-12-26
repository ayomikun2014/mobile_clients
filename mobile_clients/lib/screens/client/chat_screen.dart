import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/profile_avatar.dart';

/// Real-time chat thread with another user.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.conversationId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserPhoto,
    this.bookingId,
  });

  final String? conversationId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserPhoto;
  final String? bookingId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  String? _conversationId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initChat());
  }

  Future<void> _initChat() async {
    final auth = context.read<AuthProvider>();
    final messageProvider = context.read<MessageProvider>();

    if (auth.user == null) return;

    if (widget.conversationId != null) {
      _conversationId = widget.conversationId;
      messageProvider.listenMessages(widget.conversationId!);
      await messageProvider.markConversationRead(
        conversationId: widget.conversationId!,
        userId: auth.user!.uid,
      );
    } else {
      final conv = await messageProvider.openConversation(
        currentUserId: auth.user!.uid,
        otherUserId: widget.otherUserId,
        currentUserName: auth.clientProfile?.fullName ?? auth.user!.fullName,
        otherUserName: widget.otherUserName,
        currentUserPhoto: auth.clientProfile?.photoUrl ?? auth.user!.photoUrl,
        otherUserPhoto: widget.otherUserPhoto,
        bookingId: widget.bookingId,
      );
      if (conv != null) {
        setState(() => _conversationId = conv.id);
        // Opening the thread must clear the unread badge on this path too,
        // not just when we were handed a conversationId.
        await messageProvider.markConversationRead(
          conversationId: conv.id,
          userId: auth.user!.uid,
        );
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<MessageProvider>().clearActiveChat();
      }
    });
    super.deactivate();
  }

  Future<void> _send() async {
    // The send button and the keyboard's send action can both fire for a
    // single user gesture. The field used to be cleared only *after* the
    // await, so the second call still saw the same text and sent it twice.
    if (_sending) return;

    final text = _messageController.text.trim();
    if (text.isEmpty || _conversationId == null) return;

    final auth = context.read<AuthProvider>();
    if (auth.user == null) return;

    setState(() => _sending = true);
    _messageController.clear();

    try {
      final ok = await context.read<MessageProvider>().sendMessage(
        conversationId: _conversationId!,
        senderId: auth.user!.uid,
        senderName: auth.clientProfile?.fullName ?? auth.user!.fullName,
        receiverId: widget.otherUserId,
        text: text,
      );

      if (ok) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      } else if (mounted) {
        // Put the text back so the user doesn't lose it.
        _messageController.text = text;
        Helpers.showSnack(context, 'Failed to send message', isError: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ProfileAvatar(
              imageUrl: widget.otherUserPhoto,
              name: widget.otherUserName,
              radius: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.otherUserName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Consumer<MessageProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.activeMessages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = provider.activeMessages;

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('No messages yet. Say hello!'),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final msg = messages[messages.length - 1 - i];
                    final isMe = msg.senderId == userId;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: context.screenSize.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? AppColors.primary
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                          ),
                          border: isMe
                              ? null
                              : Border.all(color: AppColors.lightBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.text,
                              style: TextStyle(
                                color: isMe ? Colors.white : null,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeago.format(msg.createdAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: isMe
                                    ? Colors.white70
                                    : Theme.of(
                                        context,
                                      ).textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message…',
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
