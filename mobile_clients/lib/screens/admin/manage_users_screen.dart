import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/status_badge.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().listenUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();
          var users = admin.users.where((u) => u.isClient).toList();
          if (_filter == 'suspended')
            users = users.where((u) => u.isSuspended).toList();
          if (_filter == 'active')
            users = users.where((u) => u.isActive && !u.isSuspended).toList();

          return Scaffold(
            appBar: AppBar(title: const Text('Manage Clients')),
            drawer: const AdminDrawer(selected: AppRoutes.manageUsers),
            body: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text(
                          'All',
                          style: TextStyle(
                            color: _filter == 'all' ? Colors.white : null,
                          ),
                        ),
                        selected: _filter == 'all',
                        onSelected: (_) => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Active',
                          style: TextStyle(
                            color: _filter == 'active' ? Colors.white : null,
                          ),
                        ),
                        selected: _filter == 'active',
                        onSelected: (_) => setState(() => _filter = 'active'),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Suspended',
                          style: TextStyle(
                            color: _filter == 'suspended' ? Colors.white : null,
                          ),
                        ),
                        selected: _filter == 'suspended',
                        onSelected: (_) =>
                            setState(() => _filter = 'suspended'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: admin.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: () => admin.loadUsers(),
                          child: users.isEmpty
                              ? ListView(
                                  children: const [
                                    SizedBox(
                                      height: 120,
                                      child: Center(
                                        child: Text('No clients found'),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: users.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final user = users[index];
                                    return Card(
                                      child: ListTile(
                                        title: Text(user.fullName),
                                        subtitle: Text(
                                          '${user.email}\n${user.phone}',
                                        ),
                                        isThreeLine: true,
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            StatusBadge(
                                              status: user.isSuspended
                                                  ? 'suspended'
                                                  : 'active',
                                              compact: true,
                                            ),
                                            PopupMenuButton<String>(
                                              onSelected: (action) =>
                                                  _handleAction(
                                                    context,
                                                    user.uid,
                                                    action,
                                                    user.isSuspended,
                                                  ),
                                              itemBuilder: (_) => [
                                                if (user.isSuspended)
                                                  const PopupMenuItem(
                                                    value: 'activate',
                                                    child: Text('Activate'),
                                                  )
                                                else
                                                  const PopupMenuItem(
                                                    value: 'suspend',
                                                    child: Text('Suspend'),
                                                  ),
                                                const PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text('Delete'),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    String uid,
    String action,
    bool isSuspended,
  ) async {
    final auth = context.read<AuthProvider>();
    final admin = context.read<AdminProvider>();

    if (action == 'delete') {
      final confirm = await Helpers.showConfirmDialog(
        context,
        title: 'Delete User',
        message: 'Permanently delete this user?',
        confirmLabel: 'Delete',
        isDestructive: true,
      );
      if (!confirm) return;
      final ok = await admin.deleteUser(
        uid,
        adminId: auth.user!.uid,
        adminName: auth.user!.fullName,
      );
      if (context.mounted)
        Helpers.showSnack(
          context,
          ok ? 'User deleted' : admin.errorMessage ?? 'Failed',
          isSuccess: ok,
          isError: !ok,
        );
      return;
    }

    final ok = isSuspended || action == 'activate'
        ? await admin.activateUser(
            uid,
            adminId: auth.user!.uid,
            adminName: auth.user!.fullName,
          )
        : await admin.suspendUser(
            uid,
            adminId: auth.user!.uid,
            adminName: auth.user!.fullName,
          );

    if (context.mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Updated' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
      await admin.loadUsers();
    }
  }
}
