import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/profile_avatar.dart';
import 'edit_profile_screen.dart';
import 'favorites_screen.dart';
import 'settings_screen.dart';

/// Client profile overview with navigation to edit and settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        automaticallyImplyLeading: !isTab,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(const SettingsScreen()),
          ),
        ],
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final client = auth.clientProfile;
          final user = auth.user;

          if (client == null || user == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: auth.refreshProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        ProfileAvatar(
                          imageUrl: client.photoUrl,
                          name: client.fullName,
                          radius: 36,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.fullName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                client.email,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                client.phone,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              context.push(const EditProfileScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (client.address != null)
                  _InfoCard(
                    icon: Icons.location_on_outlined,
                    title: 'Address',
                    value: client.address!,
                  ),
                _InfoCard(
                  icon: Icons.calendar_month_outlined,
                  title: 'Total bookings',
                  value: '${client.totalBookings}',
                ),
                const SizedBox(height: 16),
                _MenuTile(
                  icon: Icons.person_outline,
                  title: 'Edit Profile',
                  onTap: () => context.push(const EditProfileScreen()),
                ),
                _MenuTile(
                  icon: Icons.favorite_outline,
                  title: 'Favorites',
                  onTap: () => context.push(const FavoritesScreen()),
                ),
                _MenuTile(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => context.push(const SettingsScreen()),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: auth.isLoading
                      ? null
                      : () async {
                          final confirm = await Helpers.showConfirmDialog(
                            context,
                            title: 'Log out',
                            message: 'Are you sure you want to log out?',
                            confirmLabel: 'Log out',
                            isDestructive: true,
                          );
                          if (confirm) {
                            await auth.logout();
                            if (context.mounted) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                AppRoutes.login,
                                (route) => false,
                              );
                            }
                          }
                        },
                  icon: const Icon(Icons.logout, color: AppColors.error),
                  label: const Text(
                    'Log out',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
