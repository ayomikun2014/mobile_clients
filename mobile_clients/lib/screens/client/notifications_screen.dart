import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../config/constants.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../widgets/empty_state.dart';
import '../shared/booking_details_screen.dart';

/// In-app notifications list with read/unread handling.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<NotificationProvider>().listen(auth.user!.uid);
      }
    });
  }

  void _onTap(NotificationModel notification) async {
    final provider = context.read<NotificationProvider>();
    if (!notification.isRead) {
      await provider.markRead(notification.id);
    }

    if (!mounted) return;

    final refId = notification.referenceId;
    if (refId != null &&
        (notification.type.startsWith('booking') ||
            notification.type == AppConstants.notifyEmergency)) {
      context.push(BookingDetailsScreen(bookingId: refId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          Consumer<NotificationProvider>(
            builder: (_, provider, __) {
              if (provider.unreadCount == 0) return const SizedBox.shrink();
              return TextButton(
                onPressed: () {
                  final uid = context.read<AuthProvider>().user?.uid;
                  if (uid != null) provider.markAllRead(uid);
                },
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, _) {
          Future<void> onRefresh() async {
            final auth = context.read<AuthProvider>();
            if (auth.user != null) {
              context.read<NotificationProvider>().listen(auth.user!.uid);
            }
          }

          if (provider.notifications.isEmpty) {
            return RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      icon: Icons.notifications_none_outlined,
                      title: 'No notifications',
                      subtitle: 'You\'re all caught up!',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: provider.notifications.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = provider.notifications[i];
                return Dismissible(
                  key: Key(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: AppColors.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                    ),
                  ),
                  onDismissed: (_) => provider.deleteNotification(n.id),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: n.isRead
                          ? AppColors.lightBorder
                          : AppColors.primary.withValues(alpha: 0.15),
                      child: Icon(
                        _iconForType(n.type),
                        color: n.isRead
                            ? AppColors.lightTextSecondary
                            : AppColors.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight: n.isRead
                            ? FontWeight.normal
                            : FontWeight.w700,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          timeago.format(n.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    trailing: n.isRead
                        ? null
                        : const Icon(
                            Icons.circle,
                            size: 10,
                            color: AppColors.primary,
                          ),
                    onTap: () => _onTap(n),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  IconData _iconForType(String type) {
    if (type.contains('booking')) return Icons.calendar_today_outlined;
    if (type == AppConstants.notifyNewMessage) return Icons.chat_bubble_outline;
    if (type == AppConstants.notifyNewReview) return Icons.rate_review_outlined;
    if (type == AppConstants.notifyEmergency) return Icons.emergency_outlined;
    return Icons.notifications_outlined;
  }
}
