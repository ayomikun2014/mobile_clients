import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/artisan_model.dart';
import '../../providers/artisan_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../providers/review_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/image_gallery.dart';
import '../../widgets/rating_display.dart';
import '../../widgets/shimmer_loading.dart';
import 'chat_screen.dart';
import 'create_booking_screen.dart';
import 'reviews_screen.dart';

/// Full artisan profile with portfolio, reviews, and action buttons.
class ArtisanDetailsScreen extends StatefulWidget {
  const ArtisanDetailsScreen({super.key, required this.artisanId});

  final String artisanId;

  @override
  State<ArtisanDetailsScreen> createState() => _ArtisanDetailsScreenState();
}

class _ArtisanDetailsScreenState extends State<ArtisanDetailsScreen> {
  bool _isFavorite = false;
  bool _checkingFavorite = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final artisanProvider = context.read<ArtisanProvider>();
    final reviewProvider = context.read<ReviewProvider>();
    await artisanProvider.loadArtisan(widget.artisanId);
    reviewProvider.listenArtisanReviews(widget.artisanId);
    await _checkFavorite();
  }

  Future<void> _checkFavorite() async {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) {
      setState(() => _checkingFavorite = false);
      return;
    }
    final fav = await context.read<FavoriteProvider>().isFavorite(
      clientId: auth.user!.uid,
      artisanId: widget.artisanId,
    );
    if (mounted) {
      setState(() {
        _isFavorite = fav;
        _checkingFavorite = false;
      });
    }
  }

  Future<void> _toggleFavorite(ArtisanModel artisan) async {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) return;
    final result = await context.read<FavoriteProvider>().toggleFavorite(
      clientId: auth.user!.uid,
      artisanId: artisan.uid,
    );
    if (mounted) setState(() => _isFavorite = result);
  }

  void _showQrDialog(ArtisanModel artisan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share Artisan'),
        // AlertDialog measures its content with IntrinsicWidth, and
        // QrImageView uses a LayoutBuilder internally — which cannot report
        // intrinsic dimensions and throws during layout. Pinning an explicit
        // width means the dialog never has to measure through the QR widget.
        content: SizedBox(
          width: 220,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrImageView(
                data: 'artisanhub://artisan/${artisan.uid}',
                version: QrVersions.auto,
                size: 180,
                backgroundColor: Colors.white,
              ),
              const SizedBox(height: 12),
              Text(
                artisan.businessName,
                style: Theme.of(ctx).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Share.share(
                'Check out ${artisan.businessName} on ArtisanHub — ${artisan.trade}',
              );
              Navigator.pop(ctx);
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  // Photo viewing now goes through ImageGalleryDialog / FullScreenImageViewer
  // in widgets/image_gallery.dart, shared with bookings and the portfolio.

  Future<void> _messageArtisan(ArtisanModel artisan) async {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) return;
    if (!mounted) return;
    await context.push(
      ChatScreen(
        otherUserId: artisan.uid,
        otherUserName: artisan.businessName,
        otherUserPhoto: artisan.photoUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ArtisanProvider>(
      builder: (context, provider, _) {
        final artisan = provider.selectedArtisan;
        final loading = provider.isLoading && artisan == null;

        return Scaffold(
          body: loading
              ? const Center(child: CircularProgressIndicator())
              : artisan == null
              ? const EmptyStateFallback()
              : _buildContent(artisan),
        );
      },
    );
  }

  Widget _buildContent(ArtisanModel artisan) {
    final theme = Theme.of(context);
    final heroPhoto =
        artisan.photoUrl ??
        (artisan.portfolioUrls.isNotEmpty ? artisan.portfolioUrls.first : null);

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: 240,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: heroPhoto != null
                      ? Hero(
                          tag: 'artisan_${artisan.uid}',
                          child: CachedNetworkImage(
                            imageUrl: heroPhoto,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            placeholder: (_, __) => Container(
                              color: AppColors.primary.withValues(alpha: 0.1),
                            ),
                            errorWidget: (_, __, ___) =>
                                _HeroFallback(artisan: artisan),
                          ),
                        )
                      : _HeroFallback(artisan: artisan),
                ),
                actions: [
                  IconButton(
                    icon: _checkingFavorite
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: _isFavorite ? AppColors.error : null,
                          ),
                    onPressed: () => _toggleFavorite(artisan),
                  ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_rounded),
                    onPressed: () => _showQrDialog(artisan),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  artisan.businessName,
                                  style: theme.textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  artisan.trade,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _AvailabilityChip(isAvailable: artisan.isAvailable),
                        ],
                      ),
                      const SizedBox(height: 12),
                      RatingDisplay(
                        rating: artisan.averageRating,
                        reviewCount: artisan.totalReviews,
                      ),
                      const SizedBox(height: 16),
                      _InfoRow(
                        icon: Icons.work_outline,
                        label: '${artisan.yearsOfExperience} years experience',
                      ),
                      _InfoRow(
                        icon: Icons.payments_outlined,
                        label: artisan.priceRangeLabel,
                      ),
                      if (artisan.city != null)
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: artisan.city!,
                        ),
                      const SizedBox(height: 16),
                      if (artisan.skills.isNotEmpty) ...[
                        Text('Skills', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: artisan.skills
                              .map(
                                (s) => Chip(
                                  label: Text(s),
                                  visualDensity: VisualDensity.compact,
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (artisan.serviceDescription.isNotEmpty) ...[
                        Text('About', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(
                          artisan.serviceDescription,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _RatingBreakdown(breakdown: artisan.ratingBreakdown),
                      const SizedBox(height: 20),
                      if (artisan.portfolioUrls.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Portfolio',
                              style: theme.textTheme.titleMedium,
                            ),
                            TextButton.icon(
                              icon: const Icon(
                                Icons.collections_rounded,
                                size: 18,
                              ),
                              label: Text(
                                'View all (${artisan.portfolioUrls.length})',
                              ),
                              onPressed: () => ImageGalleryDialog.open(
                                context,
                                urls: artisan.portfolioUrls,
                                title: '${artisan.businessName} — Portfolio',
                                subtitle: artisan.trade,
                                heroPrefix: 'artisan-portfolio',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Tapping a thumbnail opens the gallery dialog, and
                        // from there each photo opens full screen.
                        GestureDetector(
                          onTap: () => ImageGalleryDialog.open(
                            context,
                            urls: artisan.portfolioUrls,
                            title: '${artisan.businessName} — Portfolio',
                            subtitle: artisan.trade,
                            heroPrefix: 'artisan-portfolio',
                          ),
                          child: AbsorbPointer(
                            child: ImageThumbRow(
                              urls: artisan.portfolioUrls,
                              size: 100,
                              heroPrefix: 'artisan-portfolio-strip',
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      SectionReviewsPreview(artisanId: artisan.uid),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
          child: Row(
            children: [
              Expanded(
                child: CustomButton(
                  label: 'Book Now',
                  icon: Icons.calendar_today_rounded,
                  onPressed: () =>
                      context.push(CreateBookingScreen(artisan: artisan)),
                ),
              ),
              const SizedBox(width: 8),
              _ActionIcon(
                icon: Icons.message_outlined,
                onPressed: () => _messageArtisan(artisan),
              ),
              _ActionIcon(
                icon: Icons.phone_outlined,
                onPressed: () => Helpers.launchPhone(artisan.phone),
              ),
              if (artisan.latitude != null && artisan.longitude != null)
                _ActionIcon(
                  icon: Icons.navigation_outlined,
                  onPressed: () => Helpers.openMapsNavigation(
                    artisan.latitude!,
                    artisan.longitude!,
                    artisan.businessName,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class SectionReviewsPreview extends StatelessWidget {
  const SectionReviewsPreview({super.key, required this.artisanId});

  final String artisanId;

  @override
  Widget build(BuildContext context) {
    return Consumer<ReviewProvider>(
      builder: (context, provider, _) {
        final reviews = provider.artisanReviews.take(3).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Reviews', style: Theme.of(context).textTheme.titleMedium),
                TextButton(
                  onPressed: () =>
                      context.push(ReviewsScreen(artisanId: artisanId)),
                  child: const Text('See all'),
                ),
              ],
            ),
            if (provider.isLoading && reviews.isEmpty)
              const ArtisanListShimmer(count: 2)
            else if (reviews.isEmpty)
              Text(
                'No reviews yet',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...reviews.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.clientName),
                    subtitle: Text(
                      r.comment,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    leading: RatingDisplay(
                      rating: r.rating,
                      size: 12,
                      showValue: false,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RatingBreakdown extends StatelessWidget {
  const _RatingBreakdown({required this.breakdown});

  final Map<String, int> breakdown;

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold(0, (a, b) => a + b);
    if (total == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rating breakdown',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...List.generate(5, (i) {
          final star = 5 - i;
          final count = breakdown['$star'] ?? 0;
          final fraction = total > 0 ? count / total : 0.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Text('$star', style: const TextStyle(fontSize: 12)),
                const Icon(Icons.star, size: 14, color: AppColors.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: LinearProgressIndicator(
                    value: fraction,
                    backgroundColor: AppColors.lightBorder,
                    color: AppColors.secondary,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$count', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback({required this.artisan});

  final ArtisanModel artisan;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      alignment: Alignment.center,
      child: Icon(
        Icons.handyman_rounded,
        size: 80,
        color: Colors.white.withValues(alpha: 0.5),
      ),
    );
  }
}

class _AvailabilityChip extends StatelessWidget {
  const _AvailabilityChip({required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final color = isAvailable ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        isAvailable ? 'Available' : 'Unavailable',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.lightBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class EmptyStateFallback extends StatelessWidget {
  const EmptyStateFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Artisan not found')),
    );
  }
}

// Replaced by FullScreenImageViewer in widgets/image_gallery.dart, which adds
// a page counter and hero transitions and is shared across the app.
