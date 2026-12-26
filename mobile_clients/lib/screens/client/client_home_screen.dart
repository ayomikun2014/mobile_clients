import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../config/app_config.dart';
import '../../models/artisan_model.dart';
import '../../providers/artisan_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/message_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/search_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/artisan_card.dart';
import '../../widgets/tab_icon.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shimmer_loading.dart';
import '../auth/account_suspended_screen.dart';
import 'artisan_details_screen.dart';
import 'booking_history_screen.dart';
import 'favorites_screen.dart';
import 'map_view_screen.dart';
import 'messages_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

/// Client shell with bottom navigation and home dashboard.
class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  Future<void> _initData() async {
    final auth = context.read<AuthProvider>();
    final categoryProvider = context.read<CategoryProvider>();
    final artisanProvider = context.read<ArtisanProvider>();
    final locationProvider = context.read<LocationProvider>();
    final notificationProvider = context.read<NotificationProvider>();

    await categoryProvider.init();
    categoryProvider.listenCategories();
    await Future.wait([
      artisanProvider.loadTopRated(),
      artisanProvider.loadPopular(),
    ]);

    if (auth.user != null) {
      notificationProvider.listen(auth.user!.uid);
    }

    final hasLocation = await locationProvider.fetchCurrentLocation();
    if (hasLocation && locationProvider.latitude != null) {
      await artisanProvider.loadNearby(
        latitude: locationProvider.latitude!,
        longitude: locationProvider.longitude!,
      );
    }
  }

  void _onTabSelected(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isSuspended) {
      return const AccountSuspendedScreen();
    }

    final pages = [
      _HomeTab(onSearchTap: () => _onTabSelected(1)),
      const SearchScreen(isTab: true),
      const BookingHistoryScreen(isTab: true),
      const MessagesScreen(isTab: true),
      const ProfileScreen(isTab: true),
    ];

    // Live counts so the tabs show activity without opening them.
    final unreadMessages = context
        .watch<MessageProvider>()
        .conversations
        .fold<int>(0, (sum, c) => sum + c.unreadFor(auth.user?.uid ?? ''));
    final activeBookings = context
        .watch<BookingProvider>()
        .clientBookings
        .where((b) => b.isPending || b.hasPendingReschedule)
        .length;

    return Scaffold(
      drawer: const _ClientDrawer(),
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: TabIcon(
              icon: Icons.calendar_month_outlined,
              count: activeBookings,
            ),
            selectedIcon: TabIcon(
              icon: Icons.calendar_month,
              count: activeBookings,
            ),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: TabIcon(
              icon: Icons.chat_bubble_outline,
              count: unreadMessages,
            ),
            selectedIcon: TabIcon(
              icon: Icons.chat_bubble,
              count: unreadMessages,
            ),
            label: 'Messages',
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

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onSearchTap});

  final VoidCallback onSearchTap;

  Future<void> _onRefresh(BuildContext context) async {
    final categoryProvider = context.read<CategoryProvider>();
    final artisanProvider = context.read<ArtisanProvider>();
    final locationProvider = context.read<LocationProvider>();

    await categoryProvider.init();
    await Future.wait([
      artisanProvider.loadTopRated(),
      artisanProvider.loadPopular(),
    ]);
    if (locationProvider.hasLocation) {
      await artisanProvider.loadNearby(
        latitude: locationProvider.latitude!,
        longitude: locationProvider.longitude!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _onRefresh(context),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            title: Consumer<AuthProvider>(
              builder: (_, auth, __) {
                final name =
                    auth.clientProfile?.fullName ??
                    auth.user?.fullName ??
                    'there';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Helpers.greeting(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      name.split(' ').first,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                );
              },
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.map_outlined),
                tooltip: 'Map view',
                onPressed: () => context.push(const MapViewScreen()),
              ),
              Consumer<NotificationProvider>(
                // The badge wrapped the whole IconButton, so it sat at the
                // corner of the button's 48px tap target rather than on the
                // bell. TabIcon badges the icon itself — the same treatment
                // the artisan home and the nav bar already use.
                builder: (_, notif, __) => IconButton(
                  tooltip: 'Notifications',
                  icon: TabIcon(
                    icon: Icons.notifications_outlined,
                    count: notif.unreadCount,
                  ),
                  onPressed: () => context.push(const NotificationsScreen()),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GestureDetector(
                onTap: onSearchTap,
                child: AbsorbPointer(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search plumbers, electricians…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: Icon(
                        Icons.mic_none,
                        color: AppColors.primary.withValues(alpha: 0.7),
                      ),
                      filled: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _CategoriesSection()),
          SliverToBoxAdapter(
            child: _ArtisanSection(
              title: 'Top Rated',
              artisansGetter: (p) => p.topRated,
            ),
          ),
          SliverToBoxAdapter(child: _NearbySection()),
          SliverToBoxAdapter(
            child: _ArtisanSection(
              title: 'Popular Services',
              artisansGetter: (p) => p.popular,
            ),
          ),
          SliverToBoxAdapter(child: _EmergencyCta()),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryProvider>(
      builder: (context, provider, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeader(title: 'Categories'),
            ),
            const SizedBox(height: 12),
            if (provider.isLoading && provider.categories.isEmpty)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 6,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, __) => Shimmer.fromColors(
                    baseColor: AppColors.lightBorder,
                    highlightColor: AppColors.lightBorder.withValues(
                      alpha: 0.5,
                    ),
                    child: Container(
                      width: 110,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.lightBorder,
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: provider.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final cat = provider.categories[i];
                    return CategoryChip(
                      name: cat.name,
                      iconName: cat.icon,
                      onTap: () {
                        context.read<SearchProvider>().setCategoryId(cat.id);
                        context.push(SearchScreen(initialCategoryId: cat.id));
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}

// SearchProvider import above

class _ArtisanSection extends StatelessWidget {
  const _ArtisanSection({required this.title, required this.artisansGetter});

  final String title;
  final List<ArtisanModel> Function(ArtisanProvider) artisansGetter;

  @override
  Widget build(BuildContext context) {
    return Consumer2<ArtisanProvider, LocationProvider>(
      builder: (context, artisanProvider, location, _) {
        final artisans = artisansGetter(artisanProvider);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SectionHeader(
                title: title,
                onAction: () => context.push(const SearchScreen()),
              ),
              const SizedBox(height: 12),
              if (artisanProvider.isLoading && artisans.isEmpty)
                const ArtisanListShimmer(count: 2)
              else if (artisans.isEmpty)
                Text(
                  'No artisans found',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                ...artisans.take(5).map((artisan) {
                  double? dist;
                  if (location.hasLocation &&
                      artisan.latitude != null &&
                      artisan.longitude != null) {
                    dist = Helpers.distanceKm(
                      location.latitude!,
                      location.longitude!,
                      artisan.latitude!,
                      artisan.longitude!,
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ArtisanCard(
                      artisan: artisan,
                      distanceKm: dist,
                      onTap: () => context.push(
                        ArtisanDetailsScreen(artisanId: artisan.uid),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _NearbySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer2<ArtisanProvider, LocationProvider>(
      builder: (context, provider, location, _) {
        if (!location.hasLocation) return const SizedBox.shrink();
        final artisans = provider.nearbyArtisans;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              SectionHeader(
                title: 'Nearby',
                onAction: () => context.push(const MapViewScreen()),
                actionLabel: 'Map',
              ),
              const SizedBox(height: 12),
              if (provider.isLoadingNearby)
                const ArtisanListShimmer(count: 2)
              else if (artisans.isEmpty)
                Text(
                  'No nearby artisans',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                ...artisans.take(5).map((artisan) {
                  final dist =
                      location.latitude != null && artisan.latitude != null
                      ? Helpers.distanceKm(
                          location.latitude!,
                          location.longitude!,
                          artisan.latitude!,
                          artisan.longitude!,
                        )
                      : null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ArtisanCard(
                      artisan: artisan,
                      distanceKm: dist,
                      onTap: () => context.push(
                        ArtisanDetailsScreen(artisanId: artisan.uid),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _EmergencyCta extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Material(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(const SearchScreen(emergencyOnly: true)),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.error,
                  AppColors.error.withValues(alpha: 0.85),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emergency_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Emergency Service',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Find artisans available for urgent requests',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClientDrawer extends StatelessWidget {
  const _ClientDrawer();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  AppConfig.appName,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall?.copyWith(color: Colors.white),
                ),
                Text(
                  AppConfig.appTagline,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Favorites'),
            onTap: () {
              Navigator.pop(context);
              context.push(const FavoritesScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Map View'),
            onTap: () {
              Navigator.pop(context);
              context.push(const MapViewScreen());
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              context.push(const SettingsScreen());
            },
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
              nav.pop(); // close the drawer first
              final confirm = await Helpers.showConfirmDialog(
                context,
                title: 'Log out',
                message: 'Are you sure you want to log out?',
                confirmLabel: 'Log out',
                isDestructive: true,
              );
              if (!confirm) return;
              nav.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
              await auth.logout();
            },
          ),
        ],
      ),
    );
  }
}
