import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/review_provider.dart';
import '../../utils/extensions.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/review_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'write_review_screen.dart';

/// All reviews for a specific artisan.
class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key, required this.artisanId});

  final String artisanId;

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReviewProvider>().listenArtisanReviews(widget.artisanId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().user?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: Consumer<ReviewProvider>(
        builder: (context, provider, _) {
          final reviews = provider.artisanReviews;

          Future<void> onRefresh() async {
            context.read<ReviewProvider>().listenArtisanReviews(
              widget.artisanId,
            );
          }

          if (provider.isLoading && reviews.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: ArtisanListShimmer(count: 4),
            );
          }

          if (reviews.isEmpty) {
            return RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      icon: Icons.rate_review_outlined,
                      title: 'No reviews yet',
                      subtitle: 'Be the first to review this artisan.',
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
              itemCount: reviews.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final review = reviews[i];
                final canEdit = review.clientId == currentUserId;
                return ReviewCard(
                  review: review,
                  canEdit: canEdit,
                  canReport: !canEdit,
                  onEdit: canEdit
                      ? () => context.push(
                          WriteReviewScreen(existingReview: review),
                        )
                      : null,
                  onReport: !canEdit
                      ? () async {
                          await provider.reportReview(
                            reviewId: review.id,
                            reason: 'Inappropriate content',
                            reporterId: currentUserId ?? '',
                          );
                        }
                      : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
