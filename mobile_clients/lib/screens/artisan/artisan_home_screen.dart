import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/message_provider.dart';
import '../../providers/notification_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/rating_display.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/tab_icon.dart';
import '../auth/account_suspended_screen.dart';
import '../client/notifications_screen.dart';
import '../shared/messages_list_screen.dart';
import 'artisan_bookings_screen.dart';
import 'artisan_profile_screen.dart';
import 'portfolio_screen.dart';

/// Artisan shell with bottom navigation: Dashboard, Bookings, Messages, Portfolio, Profile.
class ArtisanHomeScreen extends StatefulWidget {
  const ArtisanHomeScreen({super.key});

  @override
  State<ArtisanHomeScreen> createState() => _ArtisanHomeScreenState();
}

class _ArtisanHomeScreenState extends State<ArtisanHomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) {
        context.read<BookingProvider>().listenArtisanBookings(uid);
        // Artisans had no notification feed at all — start the stream so the
        // dashboard bell and its badge stay live.
        context.read<NotificationProvider>().listen(uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isSuspended) {
      return const AccountSuspendedScreen();
    }

    final artisan = auth.artisanProfile;

    if (artisan == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final tabs = [
      _DashboardTab(
        artisanName: artisan.businessName,
        onGoToProfile: () => setState(() => _index = 4),
      ),
      const ArtisanBookingsScreen(embedded: true),
      const MessagesListScreen(),
      const PortfolioScreen(embedded: true),
      const ArtisanProfileScreen(embedded: true),
    ];

    // Live counts so the tabs surface activity without being opened.
    final uid = auth.user?.uid ?? '';
    final unreadMessages = context
        .watch<MessageProvider>()
        .conversations
        .fold<int>(0, (sum, c) => sum + c.unreadFor(uid));
    final jobsNeedingAction = context
        .watch<BookingProvider>()
        .artisanBookings
        .where((b) => b.isPending || b.awaitingRescheduleResponseFrom(uid))
        .length;

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: TabIcon(
              icon: Icons.calendar_month_outlined,
              count: jobsNeedingAction,
            ),
            selectedIcon: TabIcon(
              icon: Icons.calendar_month,
              count: jobsNeedingAction,
            ),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: TabIcon(icon: Icons.chat_outlined, count: unreadMessages),
            selectedIcon: TabIcon(icon: Icons.chat, count: unreadMessages),
            label: 'Messages',
          ),
          const NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library),
            label: 'Portfolio',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({required this.artisanName, required this.onGoToProfile});

  final String artisanName;
  final VoidCallback onGoToProfile;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final artisan = auth.artisanProfile!;
    final bookings = context.watch<BookingProvider>().artisanBookings;
    final pending = bookings.where((b) => b.isPending).length;
    final today = DateTime.now();
    final todayJobs = bookings.where((b) {
      return b.preferredDate.isSameDay(today) &&
          (b.isAccepted || b.isInProgress);
    }).length;
    final recentPending = bookings.where((b) => b.isPending).take(5).toList();

    final bookingProvider = context.read<BookingProvider>();
    final uid = auth.user?.uid;

    return RefreshIndicator(
      onRefresh: () async {
        await auth.refreshProfile();
        if (uid != null) bookingProvider.listenArtisanBookings(uid);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            actions: [
              Consumer<NotificationProvider>(
                builder: (_, notif, __) => IconButton(
                  tooltip: 'Notifications',
                  icon: TabIcon(
                    icon: Icons.notifications_outlined,
                    count: notif.unreadCount,
                    color: AppColors.secondary,
                  ),
                  color: Colors.white,
                  onPressed: () => context.push(const NotificationsScreen()),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                start: 16,
                bottom: 16,
                end: 16,
              ),
              title: Text(
                '${Helpers.greeting()}, $artisanName',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black26, blurRadius: 6)],
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primaryDark,
                      AppColors.primary,
                      AppColors.secondaryDark,
                    ],
                  ),
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      top: -30,
                      right: -30,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -40,
                      right: 30,
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -20,
                      left: -20,
                      child: Icon(
                        Icons.handyman_rounded,
                        size: 110,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!artisan.isAvailable)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "You're currently unavailable — clients can't book you. Go to your profile to turn availability back on.",
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: onGoToProfile,
                          child: const Text('Profile'),
                        ),
                      ],
                    ),
                  ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                  children: [
                    StatCard(
                      label: 'Pending Requests',
                      value: '$pending',
                      icon: Icons.pending_actions_rounded,
                      color: AppColors.warning,
                    ),
                    StatCard(
                      label: "Today's Jobs",
                      value: '$todayJobs',
                      icon: Icons.today_rounded,
                      color: AppColors.info,
                    ),
                    StatCard(
                      label: 'Total Earnings',
                      value: Helpers.formatCurrency(artisan.totalEarnings),
                      icon: Icons.payments_rounded,
                    ),
                    StatCard(
                      label: 'Completed Jobs',
                      value: '${artisan.completedBookings}',
                      icon: Icons.task_alt_rounded,
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        RatingDisplay(
                          rating: artisan.averageRating,
                          reviewCount: artisan.totalReviews,
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Average Rating',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              '${artisan.averageRating.toStringAsFixed(1)} / 5',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.schedule, size: 18),
                      label: const Text('Availability'),
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.availability),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.bar_chart, size: 18),
                      label: const Text('Earnings'),
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.earnings),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.build_circle_outlined, size: 18),
                      label: const Text('Services'),
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.artisanServices),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Requests',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (pending > 0) Chip(label: Text('$pending pending')),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentPending.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No pending booking requests')),
                    ),
                  )
                else
                  ...recentPending.map((b) => _BookingRequestTile(booking: b)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingRequestTile extends StatelessWidget {
  const _BookingRequestTile({required this.booking});

  final BookingModel booking;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(booking.clientName),
        subtitle: Text(
          '${booking.trade} · ${Helpers.formatDate(booking.preferredDate)}',
        ),
        trailing: const StatusBadge(status: 'pending', compact: true),
        onTap: () => Navigator.of(
          context,
        ).pushNamed(AppRoutes.bookingDetails, arguments: booking.id),
      ),
    );
  }
}

// `isSameDay` now comes from utils/extensions.dart (DateTimeX), which this
// file imports for `context.push` — the local copy was an exact duplicate.
