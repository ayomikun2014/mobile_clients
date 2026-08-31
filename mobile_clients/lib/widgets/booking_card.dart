import 'package:flutter/material.dart';

import '../models/booking_model.dart';
import '../themes/app_colors.dart';
import '../utils/helpers.dart';
import 'status_badge.dart';

/// Card summarising a booking for history and dashboard lists.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.showClientName = true,
    this.onTap,
    this.currentUserId,
  });

  final BookingModel booking;
  final bool showClientName;
  final VoidCallback? onTap;

  /// Used to work out whether a pending reschedule is waiting on this viewer.
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName =
        showClientName ? booking.clientName : booking.artisanBusinessName;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusBadge(
                    status: booking.status,
                    label: booking.statusLabel,
                    compact: true,
                  ),
                  if (booking.isEmergency) ...[
                    const SizedBox(width: 8),
                    _EmergencyBadge(),
                  ],
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.handyman_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.trade,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Helpers.formatDate(booking.preferredDate),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    booking.preferredTime,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              if (booking.hasPendingReschedule) ...[
                const SizedBox(height: 10),
                _ReschedulePrompt(
                  booking: booking,
                  needsMyResponse: currentUserId != null &&
                      booking.awaitingRescheduleResponseFrom(currentUserId!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline hint that a new date/time is on the table for this booking.
class _ReschedulePrompt extends StatelessWidget {
  const _ReschedulePrompt(
      {required this.booking, required this.needsMyResponse});

  final BookingModel booking;
  final bool needsMyResponse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_repeat_rounded,
              size: 15, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              needsMyResponse
                  ? 'New time proposed: ${Helpers.formatDate(booking.proposedDate!)} '
                      'at ${booking.proposedTime} — tap to respond'
                  : 'Reschedule request sent — awaiting response',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight:
                        needsMyResponse ? FontWeight.w700 : FontWeight.normal,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emergency_rounded, size: 12, color: AppColors.error),
          SizedBox(width: 4),
          Text(
            'Emergency',
            style: TextStyle(
              color: AppColors.error,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
