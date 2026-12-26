import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../providers/auth_provider.dart';
import '../../providers/message_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/profile_avatar.dart';
import 'chat_screen.dart';

/// Conversation inbox for the current user.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<MessageProvider>().listenConversations(auth.user!.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        automaticallyImplyLeading: !widget.isTab,
      ),
      body: userId == null
          ? const Center(child: CircularProgressIndicator())
          : Consumer<MessageProvider>(
              builder: (context, provider, _) {
                if (provider.conversations.isEmpty) {
                  return const EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No messages yet',
                    subtitle:
                        'Start a conversation from an artisan profile or booking.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => provider.listenConversations(userId),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: provider.conversations.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final conv = provider.conversations[i];
                      final otherName = conv.otherParticipantName(userId);
                      final otherPhoto = conv.otherParticipantPhoto(userId);
                      final otherId = conv.otherParticipantId(userId);
                      final unread = conv.unreadFor(userId);

                      return ListTile(
                        leading: ProfileAvatar(
                          imageUrl: otherPhoto,
                          name: otherName,
                          radius: 24,
                        ),
                        title: Text(
                          otherName,
                          style: TextStyle(
                            fontWeight: unread > 0
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          conv.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              timeago.format(conv.lastMessageAt),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (unread > 0) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$unread',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        onTap: () => context.push(
                          ChatScreen(
                            conversationId: conv.id,
                            otherUserId: otherId,
                            otherUserName: otherName,
                            otherUserPhoto: otherPhoto,
                            bookingId: conv.bookingId,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
