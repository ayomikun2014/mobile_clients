import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../utils/extensions.dart';
import '../../widgets/artisan_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_loading.dart';
import 'artisan_details_screen.dart';

/// List of client's favourite artisans.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<FavoriteProvider>().listenFavorites(auth.user!.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: Consumer<FavoriteProvider>(
        builder: (context, provider, _) {
          Future<void> onRefresh() async {
            final auth = context.read<AuthProvider>();
            if (auth.user != null) {
              context.read<FavoriteProvider>().listenFavorites(auth.user!.uid);
            }
          }

          if (provider.isLoading && provider.favoriteArtisans.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: ArtisanListShimmer(count: 4),
            );
          }

          if (provider.favoriteArtisans.isEmpty) {
            return RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      icon: Icons.favorite_border,
                      title: 'No favorites yet',
                      subtitle: 'Save artisans you like to find them quickly.',
                      actionLabel: 'Browse artisans',
                      onAction: () => Navigator.pop(context),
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
              padding: const EdgeInsets.all(16),
              itemCount: provider.favoriteArtisans.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final artisan = provider.favoriteArtisans[i];
                return ArtisanCard(
                  artisan: artisan,
                  onTap: () => context.push(
                    ArtisanDetailsScreen(artisanId: artisan.uid),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
