import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/auth_provider.dart';
import '../../repositories/artisan_repository.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/rating_display.dart';
import '../../widgets/stat_card.dart';
import '../../utils/error_messages.dart';

class ArtisanProfileScreen extends StatelessWidget {
  const ArtisanProfileScreen({super.key, this.embedded = false});

  final bool embedded;

  Future<void> _toggleAvailability(
    BuildContext context,
    AuthProvider auth,
    bool value,
  ) async {
    final uid = auth.user?.uid;
    if (uid == null) return;
    try {
      await ArtisanRepository().update(uid, {'is_available': value});
      await auth.refreshProfile();
      if (context.mounted) {
        Helpers.showSnack(
          context,
          value ? 'You are now available' : 'You are offline',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Helpers.showSnack(context, AppError.message(e), isError: true);
      }
    }
  }

  Future<void> _logout(BuildContext context, AuthProvider auth) async {
    final confirm = await Helpers.showConfirmDialog(
      context,
      title: 'Log out',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Log out',
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    final nav = Navigator.of(context);
    nav.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final artisan = auth.artisanProfile;
    final user = auth.user;

    if (artisan == null || user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profileUrl = 'artisanhub://artisan/${artisan.uid}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        automaticallyImplyLeading: !embedded,
      ),
      body: RefreshIndicator(
        onRefresh: auth.refreshProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (artisan.isPending)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your profile is pending admin approval. You may not receive bookings until approved.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundImage: artisan.photoUrl != null
                            ? CachedNetworkImageProvider(artisan.photoUrl!)
                            : null,
                        child: artisan.photoUrl == null
                            ? Text(
                                Helpers.initials(artisan.businessName),
                                style: const TextStyle(fontSize: 28),
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            artisan.businessName,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.editArtisanProfile),
                          ),
                        ],
                      ),
                      Text(
                        artisan.trade,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      RatingDisplay(
                        rating: artisan.averageRating,
                        reviewCount: artisan.totalReviews,
                      ),
                      if (artisan.serviceDescription.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          artisan.serviceDescription,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.95,
                children: [
                  StatCard(
                    label: 'Bookings',
                    value: '${artisan.totalBookings}',
                    icon: Icons.calendar_month,
                  ),
                  StatCard(
                    label: 'Rating',
                    value: artisan.averageRating.toStringAsFixed(1),
                    icon: Icons.star_rounded,
                    color: AppColors.secondary,
                  ),
                  StatCard(
                    label: 'Earnings',
                    value: Helpers.formatCurrency(artisan.totalEarnings),
                    icon: Icons.payments,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                secondary: Icon(
                  artisan.isAvailable
                      ? Icons.toggle_on_outlined
                      : Icons.toggle_off_outlined,
                  color: artisan.isAvailable
                      ? AppColors.success
                      : AppColors.error,
                ),
                title: const Text('Available for bookings'),
                subtitle: Text(
                  artisan.isAvailable
                      ? 'Clients can book you now'
                      : "You're hidden from new booking requests",
                ),
                value: artisan.isAvailable,
                onChanged: (v) => _toggleAvailability(context, auth, v),
              ),
              ListTile(
                leading: const Icon(Icons.event_busy_outlined),
                title: const Text('Availability Calendar'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.availability),
              ),
              ListTile(
                leading: const Icon(Icons.build_circle_outlined),
                title: const Text('Manage Services'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.artisanServices),
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: const Text('Earnings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.earnings),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Share Your Profile',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      QrImageView(
                        data: profileUrl,
                        size: 140,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Share.share(
                          'Book ${artisan.businessName} on ArtisanHub: $profileUrl',
                        ),
                        icon: const Icon(Icons.share),
                        label: const Text('Share QR / Link'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: AppColors.error),
                title: Text(
                  'Log out',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => _logout(context, auth),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
