import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../routes/app_routes.dart';
import '../themes/app_colors.dart';

/// Navigation drawer shared across admin screens.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key, required this.selected});

  final String selected;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Admin Panel',
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(color: Colors.white),
              ),
            ),
          ),
          _DrawerTile(
            route: AppRoutes.adminHome,
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.manageUsers,
            icon: Icons.people_outline,
            label: 'Users',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.manageArtisans,
            icon: Icons.handyman_outlined,
            label: 'Artisans',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.manageCategories,
            icon: Icons.category_outlined,
            label: 'Categories',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.manageReviews,
            icon: Icons.rate_review_outlined,
            label: 'Reviews',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.adminAnalytics,
            icon: Icons.analytics_outlined,
            label: 'Analytics',
            selected: selected,
          ),
          _DrawerTile(
            route: AppRoutes.adminNotifications,
            icon: Icons.notifications_active_outlined,
            label: 'Notifications',
            selected: selected,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: const Text(
              'Log out',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () async {
              final nav = Navigator.of(context);
              final auth = context.read<AuthProvider>();
              nav.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
              await auth.logout();
            },
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.route,
    required this.icon,
    required this.label,
    required this.selected,
  });

  final String route;
  final IconData icon;
  final String label;
  final String selected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: selected == route,
      onTap: () {
        Navigator.pop(context);
        if (selected != route) Navigator.pushReplacementNamed(context, route);
      },
    );
  }
}
