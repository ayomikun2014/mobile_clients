import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/review_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/rating_display.dart';

class ManageReviewsScreen extends StatefulWidget {
  const ManageReviewsScreen({super.key});

  @override
  State<ManageReviewsScreen> createState() => _ManageReviewsScreenState();
}

class _ManageReviewsScreenState extends State<ManageReviewsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().listenReportedReviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();
          final reviews = admin.reportedReviews;

          return Scaffold(
            appBar: AppBar(title: const Text('Reported Reviews')),
            drawer: const AdminDrawer(selected: AppRoutes.manageReviews),
            body: RefreshIndicator(
              onRefresh: () async =>
                  context.read<AdminProvider>().listenReportedReviews(),
              child: reviews.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 120,
                          child: Center(child: Text('No reported reviews')),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: reviews.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final review = reviews[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        review.clientName,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                    ),
                                    RatingDisplay(
                                      rating: review.rating,
                                      compact: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(review.comment),
                                if (review.reportReason != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Report: ${review.reportReason}',
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          _dismiss(context, review.id),
                                      child: const Text('Dismiss Report'),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () =>
                                          _hide(context, review.id),
                                      child: const Text('Hide'),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.error,
                                      ),
                                      onPressed: () =>
                                          _delete(context, review.id),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _dismiss(BuildContext context, String reviewId) async {
    final auth = context.read<AuthProvider>();
    final admin = context.read<AdminProvider>();
    final ok = await admin.dismissReviewReport(
      reviewId,
      adminId: auth.user!.uid,
      adminName: auth.user!.fullName,
    );
    if (context.mounted)
      Helpers.showSnack(
        context,
        ok ? 'Report dismissed' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }

  Future<void> _hide(BuildContext context, String reviewId) async {
    final reviewProvider = context.read<ReviewProvider>();
    final ok = await reviewProvider.hideReview(reviewId);
    if (ok && context.mounted) {
      context.read<AdminProvider>().removeReportedReviewLocally(reviewId);
    }
    if (context.mounted)
      Helpers.showSnack(
        context,
        ok ? 'Review hidden' : reviewProvider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }

  Future<void> _delete(BuildContext context, String reviewId) async {
    final confirm = await Helpers.showConfirmDialog(
      context,
      title: 'Delete Review',
      message: 'Permanently delete this review?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    final reviewProvider = context.read<ReviewProvider>();
    final ok = await reviewProvider.deleteReview(reviewId);
    if (ok && context.mounted)
      context.read<AdminProvider>().removeReportedReviewLocally(reviewId);
    if (context.mounted)
      Helpers.showSnack(
        context,
        ok ? 'Review deleted' : reviewProvider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }
}
