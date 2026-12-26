import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../config/constants.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../providers/artisan_provider.dart';
import '../../widgets/payment_gateway_dialog.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/image_gallery.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/status_badge.dart';
import '../client/chat_screen.dart';
import '../client/write_review_screen.dart';

/// Full booking detail with role-based actions and status timeline.
class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingProvider>().listenSingleBooking(widget.bookingId);
    });
  }

  @override
  void dispose() {
    context.read<BookingProvider>().stopListeningSingleBooking();
    super.dispose();
  }

  /// Prompts the artisan for a naira amount. Returns null if they back out.
  Future<double?> _askForPrice({
    required String title,
    required String label,
    required String confirmLabel,
    double? initial,
  }) async {
    final controller = TextEditingController(
      text: initial != null ? initial.toStringAsFixed(0) : '',
    );
    String? errorText;

    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: label,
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
                final value = double.tryParse(controller.text.trim());
                if (value == null || value < 0) {
                  setDialogState(() => errorText = 'Enter a valid amount');
                  return;
                }
                Navigator.pop(ctx, value);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    return amount;
  }

  Future<void> _cancelBooking(BookingModel booking) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            hintText: 'Reason for cancellation',
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || reasonController.text.trim().isEmpty || !mounted)
      return;

    final ok = await context.read<BookingProvider>().cancelBooking(
      booking.id,
      reason: reasonController.text.trim(),
      cancelledById: context.read<AuthProvider>().user?.uid,
    );
    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Booking cancelled' : 'Could not cancel',
        isError: !ok,
        isSuccess: ok,
      );
      if (ok) context.read<BookingProvider>().loadBooking(widget.bookingId);
    }
  }

  Future<void> _artisanAction(
    Future<bool> Function() action,
    String successMsg,
  ) async {
    final ok = await action();
    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? successMsg : 'Action failed',
        isError: !ok,
        isSuccess: ok,
      );
      if (ok) context.read<BookingProvider>().loadBooking(widget.bookingId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<BookingProvider, AuthProvider>(
      builder: (context, bookingProvider, auth, _) {
        final booking = bookingProvider.selectedBooking;
        final loading = bookingProvider.isLoading && booking == null;

        return Scaffold(
          appBar: AppBar(title: const Text('Booking Details')),
          body: LoadingOverlayStack(
            isLoading: loading,
            child: booking == null
                ? const Center(child: Text('Booking not found'))
                : _buildBody(booking, auth),
          ),
        );
      },
    );
  }

  Widget _buildBody(BookingModel booking, AuthProvider auth) {
    final isClient = auth.isClient;
    final isArtisan = auth.isArtisan;

    return RefreshIndicator(
      onRefresh: () async {
        await context.read<BookingProvider>().loadBooking(widget.bookingId);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              StatusBadge(status: booking.status, label: booking.statusLabel),
              if (booking.isEmergency) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.emergency_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          _DetailTile(
            icon: Icons.handyman_outlined,
            label: 'Service',
            value: booking.trade,
          ),
          _DetailTile(
            icon: Icons.business_outlined,
            label: isClient ? 'Artisan' : 'Client',
            value: isClient ? booking.artisanBusinessName : booking.clientName,
          ),
          _DetailTile(
            icon: Icons.calendar_today_outlined,
            label: 'Date',
            value: Helpers.formatDate(booking.preferredDate),
          ),
          _DetailTile(
            icon: Icons.access_time,
            label: 'Time',
            value: booking.preferredTime,
          ),
          _DetailTile(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: booking.address,
          ),
          if (booking.description.isNotEmpty)
            _DetailTile(
              icon: Icons.description_outlined,
              label: 'Description',
              value: booking.description,
            ),
          if (booking.estimatedCost != null)
            _DetailTile(
              icon: Icons.payments_outlined,
              label: booking.isCompleted ? 'Quoted price' : 'Agreed price',
              value: Helpers.formatCurrency(booking.estimatedCost!),
            )
          else if (!booking.isCompleted)
            _DetailTile(
              icon: Icons.payments_outlined,
              label: 'Price',
              value: isArtisan
                  ? 'Not set yet — set it when you accept'
                  : 'Awaiting artisan’s quote',
            ),
          if (booking.finalCost != null)
            _DetailTile(
              icon: Icons.payments,
              label: 'Final amount charged',
              value: Helpers.formatCurrency(booking.finalCost!),
            ),
          // Photos sit as the last detail row, right before the status
          // timeline. Tap any thumbnail to view it full screen.
          if (booking.imageUrls.isNotEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.imageUrls.length == 1
                            ? 'Photo'
                            : '${booking.imageUrls.length} Photos',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      ImageThumbRow(
                        urls: booking.imageUrls,
                        size: 100,
                        heroPrefix: 'booking-${booking.id}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 20),
          Text(
            'Status timeline',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          _StatusTimeline(currentStatus: booking.status),
          const SizedBox(height: 24),
          _rescheduleBanner(booking, auth),
          _paymentSection(booking, auth),
          if (isClient) ..._clientActions(booking),
          if (isArtisan) ..._artisanActions(booking),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// Price and payment state, plus the actions each side can take on it.
  ///
  /// The client can pay the agreed price, or counter it — countering blocks
  /// payment until the artisan responds. Cash payments wait on the artisan to
  /// confirm the amount they received.
  Widget _paymentSection(BookingModel booking, AuthProvider auth) {
    final isClient = auth.isClient;
    final isArtisan = auth.isArtisan;
    final agreed = booking.estimatedCost;

    // Nothing to show until a price exists, and nothing after a cancelled or
    // rejected booking.
    if (agreed == null || booking.isCancelled || booking.isRejected) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final proposal = booking.proposedPrice;

    Color tone;
    IconData icon;
    String heading;
    if (booking.isPaid) {
      tone = AppColors.success;
      icon = Icons.verified_rounded;
      heading = 'Paid';
    } else if (booking.isAwaitingPaymentConfirmation) {
      tone = AppColors.warning;
      icon = Icons.hourglass_top_rounded;
      heading = 'Awaiting payment confirmation';
    } else if (proposal != null) {
      tone = AppColors.warning;
      icon = Icons.price_change_rounded;
      heading = 'Price change requested';
    } else {
      tone = AppColors.info;
      icon = Icons.payments_rounded;
      heading = 'Payment due';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: tone),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  heading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                Helpers.formatCurrency(booking.amountDue),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (proposal != null) ...[
            const SizedBox(height: 10),
            Text(
              'Agreed price: ${Helpers.formatCurrency(agreed)}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'Client proposes: ${Helpers.formatCurrency(proposal)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (booking.isPaid && booking.paymentMethod != null) ...[
            const SizedBox(height: 6),
            Text(
              booking.paidWithCash ? 'Paid in cash' : 'Paid online',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),

          // ── Price negotiation, either direction ────────────────────────
          if (proposal != null && booking.canRenegotiatePrice)
            _negotiation(booking, auth, isClient),

          // ── Client side ────────────────────────────────────────────────
          if (isClient && booking.isAwaitingPaymentConfirmation)
            Text(
              'Waiting for the artisan to confirm they received your payment.',
              style: theme.textTheme.bodySmall,
            ),
          if (isClient && booking.canClientPay) ...[
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Pay now',
                    height: 42,
                    icon: Icons.lock_rounded,
                    onPressed: () => _startPayment(booking),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    label: 'Change price',
                    height: 42,
                    variant: CustomButtonVariant.outlined,
                    onPressed: () => _proposePrice(booking),
                  ),
                ),
              ],
            ),
          ] else if (isClient &&
              booking.canClientProposePrice &&
              proposal == null) ...[
            CustomButton(
              label: 'Change price',
              height: 42,
              variant: CustomButtonVariant.outlined,
              onPressed: () => _proposePrice(booking),
            ),
          ],

          // ── Artisan side ───────────────────────────────────────────────
          if (isArtisan && booking.needsArtisanCashConfirmation)
            CustomButton(
              label: 'Confirm cash received',
              height: 42,
              icon: Icons.price_check_rounded,
              onPressed: () => _confirmCash(booking),
            ),
          if (isArtisan && booking.isUnpaid && proposal == null)
            Text(
              'Waiting for the client to pay.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  /// Client counters the artisan's quote.
  /// The open price offer, shown to whichever side is looking at it.
  ///
  /// Whoever did not make the current offer can approve it, decline it, or
  /// counter with their own figure — and a counter goes back to the other
  /// party for approval. Before this, only the client could propose and only
  /// the artisan could answer, so an artisan who wanted a different number had
  /// no way to say so from this card.
  Widget _negotiation(BookingModel booking, AuthProvider auth, bool isClient) {
    final proposal = booking.proposedPrice;
    final uid = auth.user?.uid;
    if (proposal == null || uid == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final iProposed = booking.proposedPriceBy == uid;
    final otherParty = isClient ? 'artisan' : 'client';

    if (iProposed) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'Waiting for the $otherParty to respond to your '
          '${Helpers.formatCurrency(proposal)} offer.',
          style: theme.textTheme.bodySmall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'The $otherParty proposed ${Helpers.formatCurrency(proposal)}.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: CustomButton(
                label: 'Approve',
                height: 42,
                icon: Icons.check_rounded,
                onPressed: () => _artisanAction(
                  () => context.read<BookingProvider>().acceptProposedPrice(
                    booking.id,
                  ),
                  'New price approved',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomButton(
                label: 'Decline',
                height: 42,
                variant: CustomButtonVariant.outlined,
                onPressed: () => _artisanAction(
                  () => context.read<BookingProvider>().declineProposedPrice(
                    booking.id,
                  ),
                  'Kept the original price',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        CustomButton(
          label: 'Update price',
          height: 42,
          icon: Icons.edit_outlined,
          variant: CustomButtonVariant.outlined,
          onPressed: () => _counterPrice(booking, uid, proposal),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// Replaces the open offer with your own figure, which the other side then
  /// has to approve.
  Future<void> _counterPrice(
    BookingModel booking,
    String uid,
    double current,
  ) async {
    final amount = await _askForPrice(
      title: 'Update the price',
      label: 'Your price',
      confirmLabel: 'Send for approval',
      initial: current,
    );
    if (amount == null || !mounted) return;

    await _artisanAction(
      () => context.read<BookingProvider>().proposePrice(
        booking.id,
        amount: amount,
        proposedBy: uid,
      ),
      'Price sent for approval',
    );
  }

  Future<void> _proposePrice(BookingModel booking) async {
    final amount = await _askForPrice(
      title: 'Propose a different price',
      label: 'Your price',
      confirmLabel: 'Send to artisan',
      initial: booking.estimatedCost,
    );
    if (amount == null || !mounted) return;

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    await _artisanAction(
      () => context.read<BookingProvider>().proposePrice(
        booking.id,
        amount: amount,
        proposedBy: uid,
      ),
      'Price sent — waiting for the artisan to approve',
    );
  }

  /// Client picks a payment method, then pays.
  Future<void> _startPayment(BookingModel booking) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      constraints: BoxConstraints(
        minWidth: MediaQuery.sizeOf(context).width,
        maxWidth: MediaQuery.sizeOf(context).width,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'How would you like to pay?',
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    Helpers.formatCurrency(booking.amountDue),
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card_rounded),
              title: const Text('Pay online'),
              subtitle: const Text('Card, bank transfer or OTP'),
              onTap: () => Navigator.pop(ctx, PaymentMethods.online),
            ),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Cash'),
              subtitle: const Text('Cash on completion or manual transfer'),
              onTap: () => Navigator.pop(ctx, PaymentMethods.cash),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (choice == null || !mounted) return;

    final provider = context.read<BookingProvider>();
    final auth = context.read<AuthProvider>();

    if (choice == PaymentMethods.cash) {
      final ok = await provider.payForBooking(
        booking.id,
        method: PaymentMethods.cash,
        amount: booking.amountDue,
      );
      if (mounted) {
        Helpers.showSnack(
          context,
          ok
              ? 'Marked as cash — the artisan will confirm it'
              : provider.errorMessage ?? 'Could not record payment',
          isSuccess: ok,
          isError: !ok,
        );
        if (ok) await provider.loadBooking(widget.bookingId);
      }
      return;
    }

    // Online: pull the artisan in so the Transfer tab can show bank details.
    final artisan = await context.read<ArtisanProvider>().fetchArtisan(
      booking.artisanId,
    );
    if (!mounted) return;

    final result = await PaymentGatewayDialog.show(
      context,
      amount: booking.amountDue,
      email: auth.user?.email ?? '',
      artisan: artisan,
    );
    if (result == null || !mounted) return;

    final ok = await provider.payForBooking(
      booking.id,
      method: result.method,
      channel: result.channel,
      amount: booking.amountDue,
    );
    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Payment successful' : provider.errorMessage ?? 'Payment failed',
        isSuccess: ok,
        isError: !ok,
      );
      if (ok) await provider.loadBooking(widget.bookingId);
    }
  }

  /// Artisan confirms a cash payment and states the amount received.
  Future<void> _confirmCash(BookingModel booking) async {
    final amount = await _askForPrice(
      title: 'Confirm cash received',
      label: 'Amount received',
      confirmLabel: 'Confirm payment',
      initial: booking.amountDue,
    );
    if (amount == null || !mounted) return;

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    await _artisanAction(
      () => context.read<BookingProvider>().confirmCashPayment(
        booking.id,
        amount: amount,
        confirmedBy: uid,
      ),
      'Payment confirmed',
    );
  }

  /// Surfaces an outstanding reschedule request to whichever side is looking:
  /// the responder gets Accept/Decline, the proposer gets a "waiting" note.
  Widget _rescheduleBanner(BookingModel booking, AuthProvider auth) {
    final uid = auth.user?.uid ?? '';
    if (!booking.hasPendingReschedule) return const SizedBox.shrink();

    final mustRespond = booking.awaitingRescheduleResponseFrom(uid);
    final proposedLabel =
        '${Helpers.formatDate(booking.proposedDate!)} at ${booking.proposedTime}';

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_repeat_rounded, color: AppColors.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  mustRespond
                      ? 'Reschedule requested'
                      : 'Reschedule request sent',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Current: ${Helpers.formatDate(booking.preferredDate)} at ${booking.preferredTime}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Proposed: $proposedLabel',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (booking.rescheduleNote != null &&
              booking.rescheduleNote!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${booking.rescheduleNote}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),
          if (mustRespond)
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Accept',
                    height: 42,
                    icon: Icons.check_rounded,
                    onPressed: () => _artisanAction(
                      () => context.read<BookingProvider>().acceptReschedule(
                        booking.id,
                        respondedBy: uid,
                      ),
                      'New time confirmed',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    label: 'Decline',
                    height: 42,
                    variant: CustomButtonVariant.outlined,
                    onPressed: () => _artisanAction(
                      () => context.read<BookingProvider>().declineReschedule(
                        booking.id,
                        respondedBy: uid,
                      ),
                      'Reschedule declined — original time kept',
                    ),
                  ),
                ),
              ],
            )
          else
            Text(
              'Waiting for the other party to accept the new time. '
              'The original time still stands until they do.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  List<Widget> _clientActions(BookingModel booking) {
    return [
      if ((booking.isAccepted || booking.isPending) &&
          !booking.hasPendingReschedule) ...[
        CustomButton(
          label: 'Request Reschedule',
          variant: CustomButtonVariant.outlined,
          icon: Icons.event_repeat_outlined,
          onPressed: () => _showReschedule(booking),
        ),
        const SizedBox(height: 12),
      ],
      if (booking.canCancel)
        CustomButton(
          label: 'Cancel Booking',
          variant: CustomButtonVariant.outlined,
          icon: Icons.cancel_outlined,
          onPressed: () => _cancelBooking(booking),
        ),
      if (booking.canReview) ...[
        const SizedBox(height: 12),
        CustomButton(
          label: 'Write Review',
          icon: Icons.rate_review_outlined,
          onPressed: () => context.push(WriteReviewScreen(booking: booking)),
        ),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: CustomButton(
              label: 'Message',
              variant: CustomButtonVariant.outlined,
              icon: Icons.message_outlined,
              onPressed: () => context.push(
                ChatScreen(
                  otherUserId: booking.artisanId,
                  otherUserName: booking.artisanBusinessName,
                  bookingId: booking.id,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CustomButton(
              label: 'Call',
              variant: CustomButtonVariant.outlined,
              icon: Icons.phone_outlined,
              onPressed: () => Helpers.launchPhone(booking.artisanPhone),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _artisanActions(BookingModel booking) {
    final provider = context.read<BookingProvider>();
    return [
      if (booking.isPending) ...[
        CustomButton(
          label: 'Accept & Set Price',
          icon: Icons.check_circle_outline,
          onPressed: () async {
            final price = await _askForPrice(
              title: 'Set your price',
              label: 'Price for this job',
              confirmLabel: 'Accept booking',
              initial: booking.estimatedCost,
            );
            if (price == null || !mounted) return;
            await _artisanAction(
              () => provider.acceptBooking(booking.id, estimatedCost: price),
              'Booking accepted',
            );
          },
        ),
        const SizedBox(height: 12),
        CustomButton(
          label: 'Reject',
          variant: CustomButtonVariant.outlined,
          icon: Icons.cancel_outlined,
          onPressed: () async {
            final reason = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Reject booking'),
                content: TextField(
                  controller: reason,
                  decoration: const InputDecoration(hintText: 'Reason'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Back'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Reject'),
                  ),
                ],
              ),
            );
            if (ok == true && reason.text.isNotEmpty) {
              await _artisanAction(
                () => provider.rejectBooking(booking.id, reason: reason.text),
                'Booking rejected',
              );
            }
          },
        ),
      ],
      // Paid jobs are closed to re-pricing — see canArtisanSetPrice.
      if (booking.canArtisanSetPrice) ...[
        const SizedBox(height: 12),
        CustomButton(
          label: booking.estimatedCost == null ? 'Set Price' : 'Update Price',
          variant: CustomButtonVariant.outlined,
          icon: Icons.payments_outlined,
          onPressed: () async {
            final price = await _askForPrice(
              title: booking.estimatedCost == null
                  ? 'Set your price'
                  : 'Update price',
              label: 'Price for this job',
              confirmLabel: 'Save price',
              initial: booking.estimatedCost,
            );
            if (price == null || !mounted) return;
            await _artisanAction(
              () => provider.acceptBooking(booking.id, estimatedCost: price),
              'Price updated',
            );
          },
        ),
      ],
      // Starting the job is about the work, not the money, so it stays
      // available once a booking is accepted whether or not the client has
      // paid yet. It used to sit inside the re-pricing block above, which
      // meant paying for a job left the artisan with no way to start it.
      if (booking.isAccepted) ...[
        const SizedBox(height: 12),
        CustomButton(
          label: 'Start Job',
          onPressed: () => _artisanAction(
            () => provider.startProgress(booking.id),
            'Job started',
          ),
        ),
      ],
      if (booking.isInProgress) ...[
        const SizedBox(height: 12),
        CustomButton(
          // The price is already agreed (and usually already paid), so
          // completing no longer asks the artisan to re-enter an amount.
          // The one exception is an unpaid job, where they still confirm what
          // was charged.
          label: 'Mark Complete',
          onPressed: () async {
            if (booking.isPaid) {
              await _artisanAction(
                () => provider.completeBooking(booking.id),
                'Booking completed',
              );
              return;
            }
            final price = await _askForPrice(
              title: 'Confirm final amount',
              label: 'Final amount charged',
              confirmLabel: 'Complete job',
              initial: booking.amountDue,
            );
            if (price == null || !mounted) return;
            await _artisanAction(
              () => provider.completeBooking(booking.id, finalCost: price),
              'Booking completed',
            );
          },
        ),
      ],
      // Hidden while a request is already outstanding — the banner above owns
      // that conversation until it's accepted or declined.
      if ((booking.isAccepted || booking.isPending) &&
          !booking.hasPendingReschedule) ...[
        const SizedBox(height: 12),
        CustomButton(
          label: 'Request Reschedule',
          variant: CustomButtonVariant.outlined,
          onPressed: () => _showReschedule(booking),
        ),
      ],
      const SizedBox(height: 12),
      CustomButton(
        label: 'Message Client',
        variant: CustomButtonVariant.outlined,
        icon: Icons.message_outlined,
        onPressed: () => context.push(
          ChatScreen(
            otherUserId: booking.clientId,
            otherUserName: booking.clientName,
            bookingId: booking.id,
          ),
        ),
      ),
    ];
  }

  Future<void> _showReschedule(BookingModel booking) async {
    DateTime? newDate = booking.preferredDate;
    String? newTime = booking.preferredTime;
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reschedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(Helpers.formatDate(newDate!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: newDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) setDialogState(() => newDate = picked);
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: newTime,
                items: AppConstants.timeSlots
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setDialogState(() => newTime = v),
              ),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(hintText: 'Note (optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && newDate != null && newTime != null && mounted) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid == null) return;
      await _artisanAction(
        () => context.read<BookingProvider>().proposeReschedule(
          booking.id,
          newDate: newDate!,
          newTime: newTime!,
          proposedBy: uid,
          note: noteController.text.isEmpty ? null : noteController.text,
        ),
        'Reschedule request sent — waiting for approval',
      );
    }
    noteController.dispose();
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.currentStatus});

  final String currentStatus;

  static const _steps = [
    AppConstants.bookingPending,
    AppConstants.bookingAccepted,
    AppConstants.bookingInProgress,
    AppConstants.bookingCompleted,
  ];

  int _index(String status) {
    if (status == AppConstants.bookingRejected ||
        status == AppConstants.bookingCancelled) {
      return -1;
    }
    if (status == AppConstants.bookingRescheduled) {
      return _steps.indexOf(AppConstants.bookingPending);
    }
    return _steps.indexOf(status);
  }

  @override
  Widget build(BuildContext context) {
    final currentIdx = _index(currentStatus);
    final isTerminalBad =
        currentStatus == AppConstants.bookingRejected ||
        currentStatus == AppConstants.bookingCancelled;

    if (isTerminalBad) {
      return StatusBadge(status: currentStatus);
    }

    return Column(
      children: List.generate(_steps.length, (i) {
        final done = i <= currentIdx;
        final isLast = i == _steps.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: done ? AppColors.primary : AppColors.lightBorder,
                    shape: BoxShape.circle,
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 28,
                    color: i < currentIdx
                        ? AppColors.primary
                        : AppColors.lightBorder,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 16),
                child: Text(
                  _steps[i].replaceAll('_', ' ').toUpperCase(),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: done ? AppColors.primary : null,
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
