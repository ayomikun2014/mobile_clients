import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../config/constants.dart';
import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/status_badge.dart';

class ArtisanBookingsScreen extends StatefulWidget {
  const ArtisanBookingsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ArtisanBookingsScreen> createState() => _ArtisanBookingsScreenState();
}

class _ArtisanBookingsScreenState extends State<ArtisanBookingsScreen> {
  /// Not a booking status — a cross-cutting view of completed work that has
  /// not been paid for.
  static const _unpaidFilter = 'unpaid';

  String _filter = 'all';

  List<BookingModel> _filtered(List<BookingModel> bookings) {
    switch (_filter) {
      case AppConstants.bookingPending:
        return bookings.where((b) => b.isPending).toList();
      case AppConstants.bookingAccepted:
        return bookings.where((b) => b.isAccepted).toList();
      case AppConstants.bookingInProgress:
        return bookings.where((b) => b.isInProgress).toList();
      case AppConstants.bookingCompleted:
        return bookings.where((b) => b.isCompleted).toList();
      case _unpaidFilter:
        return bookings.where((b) => b.awaitsPaymentSettlement).toList();
      default:
        return bookings;
    }
  }

  Future<void> _rejectBooking(BookingModel booking) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Booking'),
        content: CustomTextField(
          controller: reasonController,
          label: 'Reason',
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, reasonController.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;

    final provider = context.read<BookingProvider>();
    final ok = await provider.rejectBooking(booking.id, reason: reason);
    if (mounted)
      Helpers.showSnack(
        context,
        ok ? 'Rejected' : provider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }

  /// Accepting always quotes a price — the client can't be left guessing what
  /// the job will cost.
  Future<void> _acceptBooking(BookingModel booking) async {
    final priceController = TextEditingController(
      text: booking.estimatedCost?.toStringAsFixed(0) ?? '',
    );
    String? errorText;

    final price = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Set your price'),
          content: TextField(
            controller: priceController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Price for this job',
              prefixText: '${AppConfig.currencySymbol} ',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = double.tryParse(priceController.text.trim());
                if (value == null || value < 0) {
                  setDialogState(() => errorText = 'Enter a valid amount');
                  return;
                }
                Navigator.pop(ctx, value);
              },
              child: const Text('Accept booking'),
            ),
          ],
        ),
      ),
    );
    priceController.dispose();
    if (price == null || !mounted) return;

    final provider = context.read<BookingProvider>();
    final ok = await provider.acceptBooking(booking.id, estimatedCost: price);
    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Accepted' : provider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<BookingProvider>().artisanBookings;
    final bookings = _filtered(all);

    return Scaffold(
      appBar: widget.embedded ? AppBar(title: const Text('Bookings')) : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Pending',
                  value: AppConstants.bookingPending,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                _FilterChip(
                  label: 'Accepted',
                  value: AppConstants.bookingAccepted,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                _FilterChip(
                  label: 'In Progress',
                  value: AppConstants.bookingInProgress,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                _FilterChip(
                  label: 'Completed',
                  value: AppConstants.bookingCompleted,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                _FilterChip(
                  label: 'Unpaid',
                  value: _unpaidFilter,
                  count: all.where((b) => b.awaitsPaymentSettlement).length,
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                _FilterChip(
                  label: 'All',
                  value: 'all',
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final uid = context.read<AuthProvider>().user?.uid;
                if (uid != null) {
                  context.read<BookingProvider>().listenArtisanBookings(uid);
                }
              },
              child: bookings.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 120,
                          child: Center(
                            child: Text('No bookings in this category'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: bookings.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final booking = bookings[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        booking.clientName,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                    ),
                                    StatusBadge(
                                      status: booking.status,
                                      label: booking.statusLabel,
                                      compact: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${booking.trade} · ${Helpers.formatDate(booking.preferredDate)} ${booking.preferredTime}',
                                ),
                                Text(
                                  booking.address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (booking.estimatedCost != null)
                                  Text(
                                    'Price: ${Helpers.formatCurrency(booking.estimatedCost!)}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                if (booking.hasPendingReschedule) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.warning.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.warning.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.event_repeat_rounded,
                                          size: 15,
                                          color: AppColors.warning,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            booking.awaitingRescheduleResponseFrom(
                                                  context
                                                          .read<AuthProvider>()
                                                          .user
                                                          ?.uid ??
                                                      '',
                                                )
                                                ? 'Client proposed ${Helpers.formatDate(booking.proposedDate!)} at ${booking.proposedTime} — open details to respond'
                                                : 'Reschedule request sent — awaiting client response',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pushNamed(
                                            AppRoutes.bookingDetails,
                                            arguments: booking.id,
                                          ),
                                      child: const Text('Details'),
                                    ),
                                    if (booking.isPending) ...[
                                      const Spacer(),
                                      CustomButton(
                                        label: 'Accept',
                                        fullWidth: false,
                                        height: 36,
                                        onPressed: () =>
                                            _acceptBooking(booking),
                                      ),
                                      const SizedBox(width: 8),
                                      CustomButton(
                                        label: 'Reject',
                                        variant: CustomButtonVariant.outlined,
                                        fullWidth: false,
                                        height: 36,
                                        onPressed: () =>
                                            _rejectBooking(booking),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
    this.count = 0,
  });

  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onSelected;

  /// Rendered as a badge beside the label when non-zero.
  final int count;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.primary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Badge(label: Text('$count')),
            ],
          ],
        ),
        selected: isSelected,
        onSelected: (_) => onSelected(value),
        selectedColor: AppColors.primary,
        checkmarkColor: Colors.white,
        backgroundColor: AppColors.primary.withValues(alpha: 0.08),
      ),
    );
  }
}
