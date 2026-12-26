import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';

/// App settings: theme, notifications info, about, logout.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          Consumer<ThemeProvider>(
            builder: (context, theme, _) {
              return SwitchListTile(
                title: const Text('Dark mode'),
                subtitle: Text(_themeLabel(theme.themeMode)),
                value: theme.themeMode == ThemeMode.dark,
                onChanged: (_) => theme.toggleDarkLight(),
              );
            },
          ),
          Consumer<ThemeProvider>(
            builder: (context, theme, _) => SwitchListTile(
              secondary: const Icon(
                Icons.dark_mode_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Dark mode'),
              subtitle: Text(
                theme.isDarkMode ? 'Dark theme active' : 'Light theme active',
              ),
              value: theme.isDarkMode,
              onChanged: (v) => theme.toggleTheme(),
            ),
          ),
          const Divider(),
          const _SectionHeader('Notifications'),
          SwitchListTile(
            title: const Text('Push notifications'),
            subtitle: const Text('Booking updates and messages'),
            value: true,
            onChanged: (_) {
              Helpers.showSnack(context, 'Notification preferences saved.');
            },
          ),
          const Divider(),
          const _SectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: const Text('App version'),
            subtitle: Text(AppConfig.appVersion),
          ),
          ListTile(
            leading: const Icon(
              Icons.handyman_outlined,
              color: AppColors.primary,
            ),
            title: Text(AppConfig.appName),
            subtitle: Text(AppConfig.appTagline),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text(
              'Log out',
              style: TextStyle(color: AppColors.error),
            ),
            onTap: () async {
              final confirm = await Helpers.showConfirmDialog(
                context,
                title: 'Log out',
                message: 'Are you sure you want to log out?',
                confirmLabel: 'Log out',
                isDestructive: true,
              );
              if (confirm && context.mounted) {
                final nav = Navigator.of(context);
                final auth = context.read<AuthProvider>();
                nav.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
                await auth.logout();
              }
            },
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light theme active';
      case ThemeMode.dark:
        return 'Dark theme active';
      case ThemeMode.system:
        return 'Follow system setting';
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(color: AppColors.primary),
      ),
    );
  }
}
