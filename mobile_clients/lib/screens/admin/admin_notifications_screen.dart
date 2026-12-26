import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/user_model.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/notification_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  final _userSearchController = TextEditingController();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _notificationService = NotificationService();
  UserModel? _selectedUser;
  bool _broadcastAll = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadUsers();
    });
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_titleController.text.trim().isEmpty ||
        _bodyController.text.trim().isEmpty) {
      Helpers.showSnack(
        context,
        'Title and message body are required',
        isError: true,
      );
      return;
    }

    setState(() => _sending = true);
    try {
      if (_broadcastAll) {
        final admin = context.read<AdminProvider>();
        if (admin.users.isEmpty) await admin.loadUsers();
        final targets = admin.users;
        for (final user in targets) {
          await _notificationService.createNotificationDocument(
            userId: user.uid,
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            type: 'admin_broadcast',
          );
        }
        if (mounted)
          Helpers.showSnack(
            context,
            'Broadcast sent to ${targets.length} users',
            isSuccess: true,
          );
      } else {
        String? targetUid = _selectedUser?.uid;
        final query = _userSearchController.text.trim();

        if (targetUid == null && query.isNotEmpty) {
          final users = context.read<AdminProvider>().users;
          final matched = users
              .where(
                (u) =>
                    u.email.toLowerCase() == query.toLowerCase() ||
                    u.uid == query ||
                    u.fullName.toLowerCase() == query.toLowerCase(),
              )
              .firstOrNull;
          targetUid = matched?.uid ?? query;
        }

        if (targetUid == null || targetUid.isEmpty) {
          Helpers.showSnack(
            context,
            'Please select a user, enter an email, or enable broadcast',
            isError: true,
          );
          return;
        }

        await _notificationService.createNotificationDocument(
          userId: targetUid,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          type: AppConstants.notifyBookingReminder,
        );
        if (mounted)
          Helpers.showSnack(
            context,
            'Notification sent successfully',
            isSuccess: true,
          );
      }
      _titleController.clear();
      _bodyController.clear();
      _userSearchController.clear();
      setState(() => _selectedUser = null);
    } catch (e) {
      if (mounted)
        Helpers.showSnack(context, Helpers.cleanErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final users = admin.users;

    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(title: const Text('Send Notification')),
        drawer: const AdminDrawer(selected: AppRoutes.adminNotifications),
        body: RefreshIndicator(
          onRefresh: () => context.read<AdminProvider>().loadUsers(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Send real-time in-app and push notifications to a specific user by email/name or broadcast to all system users.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Broadcast to all users'),
                  subtitle: Text(
                    'Sender: ${context.watch<AuthProvider>().user?.fullName ?? 'Admin'}',
                  ),
                  value: _broadcastAll,
                  onChanged: (v) => setState(() => _broadcastAll = v),
                ),
                if (!_broadcastAll) ...[
                  const SizedBox(height: 12),
                  if (users.isNotEmpty) ...[
                    DropdownButtonFormField<UserModel>(
                      initialValue: _selectedUser,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select User or Artisan',
                        hintText: 'Choose recipient',
                      ),
                      items: users.map((u) {
                        return DropdownMenuItem<UserModel>(
                          value: u,
                          child: Text(
                            '${u.fullName} (${u.email})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (u) => setState(() {
                        _selectedUser = u;
                        if (u != null) _userSearchController.text = u.email;
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'OR',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  CustomTextField(
                    controller: _userSearchController,
                    label: 'User Email or ID',
                    hint: 'e.g. user@example.com',
                  ),
                ],
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _titleController,
                  label: 'Title',
                  hint: 'Notification title',
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _bodyController,
                  label: 'Message',
                  hint: 'Notification message body',
                  maxLines: 4,
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Send Notification',
                  isLoading: _sending,
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
