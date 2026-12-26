import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/stat_card.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();
          final stats = admin.stats;

          return Scaffold(
            appBar: AppBar(title: const Text('Admin Dashboard')),
            drawer: const AdminDrawer(selected: AppRoutes.adminHome),
            body: admin.isLoading && stats == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () =>
                        context.read<AdminProvider>().loadDashboard(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (stats != null)
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.3,
                              children: [
                                StatCard(
                                  label: 'Clients',
                                  value: '${stats.totalClients}',
                                  icon: Icons.people_outline,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.manageUsers,
                                  ),
                                ),
                                StatCard(
                                  label: 'Artisans',
                                  value: '${stats.totalArtisans}',
                                  icon: Icons.handyman_outlined,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.manageArtisans,
                                  ),
                                ),
                                StatCard(
                                  label: 'Bookings',
                                  value: '${stats.totalBookings}',
                                  icon: Icons.calendar_month_outlined,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.adminAnalytics,
                                  ),
                                ),
                                StatCard(
                                  label: 'Reviews',
                                  value: '${stats.totalReviews}',
                                  icon: Icons.star_outline,
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.manageReviews,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 24),
                          if (stats != null && stats.totalBookings > 0)
                            SizedBox(
                              height: 180,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: PieChart(
                                    PieChartData(
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 36,
                                      sections: [
                                        PieChartSectionData(
                                          value: stats.totalClients.toDouble(),
                                          title: 'Clients',
                                          color: AppColors.primary,
                                          radius: 40,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: stats.totalArtisans.toDouble(),
                                          title: 'Artisans',
                                          color: AppColors.secondary,
                                          radius: 40,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: stats.totalBookings.toDouble(),
                                          title: 'Bookings',
                                          color: AppColors.info,
                                          radius: 40,
                                          titleStyle: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Pending Artisan Approvals',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (stats != null)
                                Chip(label: Text('${stats.pendingArtisans}')),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (admin.pendingArtisans.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: Text('No pending approvals'),
                                ),
                              ),
                            )
                          else
                            ...admin.pendingArtisans
                                .take(5)
                                .map(
                                  (a) => Card(
                                    child: ListTile(
                                      title: Text(a.businessName),
                                      subtitle: Text('${a.trade} · ${a.email}'),
                                      trailing: FilledButton(
                                        onPressed: () =>
                                            _approveArtisan(context, a.uid),
                                        child: const Text('Approve'),
                                      ),
                                    ),
                                  ),
                                ),
                          const SizedBox(height: 24),
                          Text(
                            'Quick Links',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(
                                  Icons.people_outline,
                                  size: 18,
                                ),
                                label: const Text('Users'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.manageUsers,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.handyman_outlined,
                                  size: 18,
                                ),
                                label: const Text('Artisans'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.manageArtisans,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.category_outlined,
                                  size: 18,
                                ),
                                label: const Text('Categories'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.manageCategories,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.star_outline,
                                  size: 18,
                                ),
                                label: const Text('Reviews'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.manageReviews,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.analytics_outlined,
                                  size: 18,
                                ),
                                label: const Text('Analytics'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.adminAnalytics,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.notifications_outlined,
                                  size: 18,
                                ),
                                label: const Text('Notifications'),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.adminNotifications,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Future<void> _approveArtisan(BuildContext context, String uid) async {
    final auth = context.read<AuthProvider>();
    final admin = context.read<AdminProvider>();
    final ok = await admin.approveArtisan(
      uid,
      adminId: auth.user!.uid,
      adminName: auth.user!.fullName,
    );
    if (context.mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Artisan approved' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
    }
  }
}
