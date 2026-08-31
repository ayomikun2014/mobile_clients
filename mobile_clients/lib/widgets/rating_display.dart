import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../themes/app_colors.dart';

/// Star rating with average score and optional review count.
class RatingDisplay extends StatelessWidget {
  const RatingDisplay({
    super.key,
    required this.rating,
    this.reviewCount,
    this.size = 16,
    this.showValue = true,
    this.compact = false,
  });

  final double rating;
  final int? reviewCount;
  final double size;
  final bool showValue;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.colorScheme.onSurface.withValues(alpha: 0.6);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingBarIndicator(
          rating: rating.clamp(0, 5),
          itemBuilder: (_, __) => Icon(
            Icons.star_rounded,
            color: AppColors.secondary,
          ),
          itemCount: 5,
          itemSize: size,
          unratedColor: AppColors.lightBorder,
        ),
        if (showValue) ...[
          SizedBox(width: compact ? 4 : 6),
          Text(
            rating.toStringAsFixed(1),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (reviewCount != null) ...[
          SizedBox(width: compact ? 4 : 6),
          Text(
            '($reviewCount)',
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
      ],
    );
  }
}
