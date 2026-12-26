import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_loading.dart';
import '../../utils/extensions.dart';
import '../shared/booking_details_screen.dart';

/// Client booking history with status filters.
class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  /// Not a booking status — a cross-cutting view of completed work the client
  /// has not paid for yet.
  static const _unpaidFilter = 'unpaid';

  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<BookingProvider>().listenClientBookings(auth.user!.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final unpaidCount = context
        .watch<BookingProvider>()
        .clientBookings
        .where((b) => b.awaitsPaymentSettlement)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        automaticallyImplyLeading: !widget.isTab,
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                _FilterChip(
                  label: 'Unpaid',
                  count: unpaidCount,
                  selected: _statusFilter == _unpaidFilter,
                  onTap: () => setState(() => _statusFilter = _unpaidFilter),
                ),
                ...AppConstants.bookingStatuses.map(
                  (s) => _FilterChip(
                    label: s.replaceAll('_', ' '),
                    selected: _statusFilter == s,
                    onTap: () => setState(() => _statusFilter = s),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Consumer<BookingProvider>(
              builder: (context, provider, _) {
                var bookings = provider.clientBookings;
                if (_statusFilter == _unpaidFilter) {
                  bookings = bookings
                      .where((b) => b.awaitsPaymentSettlement)
                      .toList();
                } else if (_statusFilter != null) {
                  bookings = bookings
                      .where((b) => b.status == _statusFilter)
                      .toList();
                }

                if (provider.isLoading && bookings.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: ArtisanListShimmer(count: 4),
                  );
                }

                Future<void> onRefresh() async {
                  final auth = context.read<AuthProvider>();
                  if (auth.user != null) {
                    context.read<BookingProvider>().listenClientBookings(
                      auth.user!.uid,
                    );
                  }
                }

                if (bookings.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: onRefresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: EmptyState(
                            icon: Icons.calendar_today_outlined,
                            title: 'No bookings yet',
                            subtitle: _statusFilter == null
                                ? 'Book an artisan to get started.'
                                : 'No bookings with this status.',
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
                    itemCount: bookings.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => BookingCard(
                      booking: bookings[i],
                      showClientName: false,
                      currentUserId: context.read<AuthProvider>().user?.uid,
                      onTap: () => context.push(
                        BookingDetailsScreen(bookingId: bookings[i].id),
                      ),
                    ),
                  ),
                );
              },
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
    required this.selected,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Rendered as a badge beside the label when non-zero.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Badge(label: Text('$count')),
            ],
          ],
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: Theme.of(context).colorScheme.primary,
        checkmarkColor: Colors.white,
        backgroundColor: Colors.grey.shade200,
      ),
    );
  }
}
