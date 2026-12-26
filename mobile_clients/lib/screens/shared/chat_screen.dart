import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../utils/helpers.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserPhoto,
    this.bookingId,
  });

  final String otherUserId;
  final String otherUserName;
  final String? otherUserPhoto;
  final String? bookingId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openChat());
  }

  Future<void> _openChat() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user!;
    final provider = context.read<MessageProvider>();
    final conv = await provider.openConversation(
      currentUserId: user.uid,
      otherUserId: widget.otherUserId,
      currentUserName: user.fullName,
      otherUserName: widget.otherUserName,
      currentUserPhoto: user.photoUrl,
      otherUserPhoto: widget.otherUserPhoto,
      bookingId: widget.bookingId,
    );

    // This screen never cleared its unread badge, so an artisan's message
    // count kept climbing even after they'd read the thread.
    if (conv != null) {
      await provider.markConversationRead(
        conversationId: conv.id,
        userId: user.uid,
      );
    }
  }

  Future<void> _send() async {
    // Guard against the send button and the keyboard's send action both
    // firing for one gesture, which would post the message twice.
    if (_sending) return;

    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final auth = context.read<AuthProvider>();
    final user = auth.user!;
    final provider = context.read<MessageProvider>();
    final conv = provider.activeConversation;
    if (conv == null) return;

    setState(() => _sending = true);
    _textController.clear();

    try {
      final ok = await provider.sendMessage(
        conversationId: conv.id,
        senderId: user.uid,
        senderName: user.fullName,
        receiverId: widget.otherUserId,
        text: text,
      );

      if (!ok && mounted) {
        _textController.text = text;
        Helpers.showSnack(context, 'Failed to send message', isError: true);
      }

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    context.read<MessageProvider>().clearActiveChat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<MessageProvider>();
    final uid = auth.user?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: widget.otherUserPhoto != null
                  ? NetworkImage(widget.otherUserPhoto!)
                  : null,
              child: widget.otherUserPhoto == null
                  ? Text(Helpers.initials(widget.otherUserName))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.otherUserName)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: provider.activeMessages.isEmpty
                ? const Center(child: Text('Start the conversation'))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.activeMessages.length,
                    itemBuilder: (context, index) {
                      final msg = provider.activeMessages[index];
                      final isMine = msg.senderId == uid;
                      return Align(
                        alignment: isMine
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
                            color: isMine
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg.text,
                                style: TextStyle(
                                  color: isMine ? Colors.white : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                timeago.format(msg.createdAt),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMine
                                      ? Colors.white70
                                      : Theme.of(context).colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ),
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
                      controller: _textController,
                      decoration: InputDecoration(
                        hintText: 'Type a message…',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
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

extension on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);
}
