import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/booking_model.dart';
import '../models/payment_model.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';

/// Booking lifecycle management against Supabase.
class BookingRepository {
  BookingRepository({
    SupabaseService? supabase,
    NotificationService? notifications,
  }) : _supabase = supabase ?? SupabaseService(),
       _notifications = notifications ?? NotificationService();

  final SupabaseService _supabase;
  final NotificationService _notifications;
  final _uuid = const Uuid();

  /// Notifications must never break the booking action that triggered them.
  Future<void> _notifySafely(Future<void> Function() send) async {
    try {
      await send();
    } catch (_) {
      // Best-effort only — the status change itself already succeeded.
    }
  }

  Future<BookingModel> create(BookingModel booking) async {
    final id = booking.id.isEmpty ? _uuid.v4() : booking.id;
    final now = DateTime.now();

    final model = BookingModel(
      id: id,
      clientId: booking.clientId,
      clientName: booking.clientName,
      clientPhone: booking.clientPhone,
      clientPhotoUrl: booking.clientPhotoUrl,
      artisanId: booking.artisanId,
      artisanName: booking.artisanName,
      artisanBusinessName: booking.artisanBusinessName,
      artisanPhone: booking.artisanPhone,
      trade: booking.trade,
      categoryId: booking.categoryId,
      preferredDate: booking.preferredDate,
      preferredTime: booking.preferredTime,
      address: booking.address,
      city: booking.city,
      latitude: booking.latitude,
      longitude: booking.longitude,
      description: booking.description,
      imageUrls: booking.imageUrls,
      status: AppConstants.bookingPending,
      isEmergency: booking.isEmergency,
      estimatedCost: booking.estimatedCost,
      createdAt: now,
      updatedAt: now,
    );

    await _supabase.setDoc(AppConfig.bookingsCollection, id, model.toMap());

    // Update totals for client and artisan
    final clientDoc = await _supabase.getDoc(
      AppConfig.clientsCollection,
      booking.clientId,
    );
    if (clientDoc != null) {
      final total = (clientDoc['total_bookings'] ?? 0) as int;
      await _supabase.updateDoc(AppConfig.clientsCollection, booking.clientId, {
        'total_bookings': total + 1,
        'updated_at': now.toIso8601String(),
      });
    }

    final artisanDoc = await _supabase.getDoc(
      AppConfig.artisansCollection,
      booking.artisanId,
    );
    if (artisanDoc != null) {
      final total = (artisanDoc['total_bookings'] ?? 0) as int;
      await _supabase.updateDoc(
        AppConfig.artisansCollection,
        booking.artisanId,
        {'total_bookings': total + 1, 'updated_at': now.toIso8601String()},
      );
    }

    await _notifySafely(
      () => _notifications.notifyBookingRequested(
        artisanUserId: model.artisanId,
        bookingId: id,
        clientName: model.clientName,
        serviceName: model.trade,
      ),
    );

    return model;
  }

  Future<BookingModel?> getById(String id) async {
    final doc = await _supabase.getDoc(AppConfig.bookingsCollection, id);
    if (doc == null) return null;
    return BookingModel.fromMap(doc, id);
  }

  /// Stream a single booking record by ID in real-time.
  Stream<BookingModel?> streamBooking(String id) {
    return _supabase.docStream(AppConfig.bookingsCollection, id).map((doc) {
      if (doc == null) return null;
      return BookingModel.fromMap(doc, id);
    });
  }

  Stream<List<BookingModel>> streamClientBookings(String clientId) {
    return _supabase
        .collectionStream(AppConfig.bookingsCollection)
        .map(
          (list) =>
              list
                  .map(BookingModel.fromMap)
                  .where((b) => b.clientId == clientId)
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Stream<List<BookingModel>> streamArtisanBookings(String artisanId) {
    return _supabase
        .collectionStream(AppConfig.bookingsCollection)
        .map(
          (list) =>
              list
                  .map(BookingModel.fromMap)
                  .where((b) => b.artisanId == artisanId)
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  /// Artisan accepts and quotes the agreed price for the job.
  Future<void> accept(String bookingId, {double? estimatedCost}) async {
    await _updateStatus(
      bookingId,
      AppConstants.bookingAccepted,
      extra: {
        if (estimatedCost != null) 'price': estimatedCost,
        // Accepting supersedes any outstanding reschedule request.
        ..._clearRescheduleFields(),
      },
    );

    final booking = await getById(bookingId);
    if (booking == null) return;
    await _notifySafely(
      () => _notifications.notifyBookingAccepted(
        clientUserId: booking.clientId,
        bookingId: bookingId,
        artisanName: booking.artisanBusinessName,
      ),
    );
  }

  Future<void> reject(String bookingId, {required String reason}) async {
    await _updateStatus(
      bookingId,
      AppConstants.bookingRejected,
      extra: {'rejection_reason': reason, ..._clearRescheduleFields()},
    );

    final booking = await getById(bookingId);
    if (booking == null) return;
    await _notifySafely(
      () => _notifications.notifyBookingRejected(
        clientUserId: booking.clientId,
        bookingId: bookingId,
        artisanName: booking.artisanBusinessName,
        reason: reason,
      ),
    );
  }

  Future<void> startProgress(String bookingId) async {
    await _updateStatus(bookingId, AppConstants.bookingInProgress);
  }

  /// Artisan marks the job done, recording what was actually charged.
  ///
  /// [finalCost] lands in its own `final_cost` column so the originally
  /// quoted `price` stays intact for comparison, and falls back to the
  /// quote when the artisan doesn't adjust it.
  Future<void> complete(String bookingId, {double? finalCost}) async {
    final now = DateTime.now();
    final bookingDoc = await _supabase.getDoc(
      AppConfig.bookingsCollection,
      bookingId,
    );
    if (bookingDoc == null) throw Exception('Booking not found');
    final booking = BookingModel.fromMap(bookingDoc, bookingId);

    // The agreed price already settled at payment time, so completing just
    // records it — the artisan is not asked to re-enter an amount.
    final charged = finalCost ?? booking.finalCost ?? booking.estimatedCost;

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'status': AppConstants.bookingCompleted,
      'completed_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      if (charged != null) 'final_cost': charged,
    });

    final artisanDoc = await _supabase.getDoc(
      AppConfig.artisansCollection,
      booking.artisanId,
    );
    if (artisanDoc != null) {
      final completed = (artisanDoc['completed_bookings'] ?? 0) as int;
      final earnings =
          (artisanDoc['total_earnings'] as num?)?.toDouble() ?? 0.0;
      await _supabase.updateDoc(
        AppConfig.artisansCollection,
        booking.artisanId,
        {
          'completed_bookings': completed + 1,
          // Earnings are credited when a payment settles (_creditArtisan), so
          // only add here for a job completed without any payment recorded —
          // otherwise the amount would be counted twice.
          if (charged != null && booking.isUnpaid)
            'total_earnings': earnings + charged,
          'updated_at': now.toIso8601String(),
        },
      );
    }

    await _notifySafely(
      () => _notifications.notifyBookingCompleted(
        clientUserId: booking.clientId,
        bookingId: bookingId,
        artisanName: booking.artisanBusinessName,
      ),
    );
  }

  Future<void> cancel(
    String bookingId, {
    required String reason,
    String? cancelledById,
  }) async {
    final booking = await getById(bookingId);

    await _updateStatus(
      bookingId,
      AppConstants.bookingCancelled,
      extra: {'cancellation_reason': reason, ..._clearRescheduleFields()},
    );

    if (booking == null) return;
    // Tell whichever side didn't press cancel.
    final cancelledByClient =
        cancelledById == null || cancelledById == booking.clientId;
    await _notifySafely(
      () => _notifications.notifyBookingCancelled(
        recipientUserId: cancelledByClient
            ? booking.artisanId
            : booking.clientId,
        bookingId: bookingId,
        cancelledByName: cancelledByClient
            ? booking.clientName
            : booking.artisanBusinessName,
      ),
    );
  }

  /// Propose a new date/time. Either side may propose; the booking moves to
  /// `rescheduled` and waits for the *other* party to accept or decline.
  ///
  /// The live `date_time`/`preferred_time` are deliberately left alone so the
  /// currently agreed slot remains valid until the proposal is accepted.
  Future<void> proposeReschedule(
    String bookingId, {
    required DateTime newDate,
    required String newTime,
    required String proposedBy,
    String? note,
  }) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');

    // Remember where to return to if the request is declined. Never overwrite
    // a stored previous status with 'rescheduled' when re-proposing.
    final prevStatus = booking.isRescheduled
        ? (booking.reschedulePrevStatus ?? AppConstants.bookingPending)
        : booking.status;

    await _updateStatus(
      bookingId,
      AppConstants.bookingRescheduled,
      extra: {
        'rescheduled_date_time': newDate.toIso8601String(),
        'reschedule_time': newTime,
        'reschedule_by': proposedBy,
        'reschedule_prev_status': prevStatus,
        'reschedule_note': note,
      },
    );

    final isFromClient = proposedBy == booking.clientId;
    await _notifySafely(
      () => _notifications.notifyBookingRescheduled(
        recipientUserId: isFromClient ? booking.artisanId : booking.clientId,
        bookingId: bookingId,
        rescheduledByName: isFromClient
            ? booking.clientName
            : booking.artisanBusinessName,
        newDateTime: '${_formatDate(newDate)} at $newTime',
      ),
    );
  }

  /// The other party agrees: the proposed slot becomes the real one and the
  /// booking returns to its normal pre-reschedule state.
  Future<void> acceptReschedule(
    String bookingId, {
    required String respondedBy,
  }) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');
    if (!booking.hasPendingReschedule) {
      throw Exception('No reschedule request to accept');
    }

    // A reschedule agreed by both sides means the slot is settled, so a
    // still-pending booking graduates to accepted rather than back to pending.
    final restored = booking.reschedulePrevStatus == AppConstants.bookingPending
        ? AppConstants.bookingAccepted
        : (booking.reschedulePrevStatus ?? AppConstants.bookingAccepted);

    await _updateStatus(
      bookingId,
      restored,
      extra: {
        'date_time': booking.proposedDate!.toIso8601String(),
        'preferred_time': booking.proposedTime,
        ..._clearRescheduleFields(),
      },
    );

    final acceptedByClient = respondedBy == booking.clientId;
    await _notifySafely(
      () => _notifications.notifyBookingRescheduled(
        recipientUserId: acceptedByClient
            ? booking.artisanId
            : booking.clientId,
        bookingId: bookingId,
        rescheduledByName: acceptedByClient
            ? booking.clientName
            : booking.artisanBusinessName,
        newDateTime:
            'confirmed for ${_formatDate(booking.proposedDate!)} at ${booking.proposedTime}',
      ),
    );
  }

  /// The other party says no: drop the proposal and keep the original slot.
  Future<void> declineReschedule(
    String bookingId, {
    required String respondedBy,
  }) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');
    if (!booking.hasPendingReschedule) {
      throw Exception('No reschedule request to decline');
    }

    await _updateStatus(
      bookingId,
      booking.reschedulePrevStatus ?? AppConstants.bookingPending,
      extra: _clearRescheduleFields(),
    );

    final declinedByClient = respondedBy == booking.clientId;
    await _notifySafely(
      () => _notifications.notifyBookingRescheduled(
        recipientUserId: declinedByClient
            ? booking.artisanId
            : booking.clientId,
        bookingId: bookingId,
        rescheduledByName: declinedByClient
            ? booking.clientName
            : booking.artisanBusinessName,
        newDateTime:
            'declined — keeping ${_formatDate(booking.preferredDate)} at ${booking.preferredTime}',
      ),
    );
  }

  /// Wipes an outstanding reschedule request.
  Map<String, dynamic> _clearRescheduleFields() => {
    'rescheduled_date_time': null,
    'reschedule_time': null,
    'reschedule_by': null,
    'reschedule_prev_status': null,
  };

  // ── Price negotiation ──────────────────────────────────────────────────

  /// Client counters the artisan's quote. Payment stays blocked until the
  /// artisan responds.
  Future<void> proposePrice(
    String bookingId, {
    required double amount,
    required String proposedBy,
  }) async {
    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'proposed_price': amount,
      'proposed_price_by': proposedBy,
      'updated_at': DateTime.now().toIso8601String(),
    });

    final booking = await getById(bookingId);
    if (booking == null) return;
    // Either side can propose now, so the notice goes to the other party
    // rather than always to the artisan.
    final counterparty = proposedBy == booking.clientId
        ? booking.artisanId
        : booking.clientId;
    await _notifySafely(
      () => _notifications.sendInAppNotification(
        userId: counterparty,
        title: 'Price change requested',
        body:
            '${booking.clientName} proposed '
            '${AppConfig.currencySymbol}${amount.toStringAsFixed(0)} for this job.',
        type: AppConstants.notifyBookingRequested,
        referenceId: bookingId,
      ),
    );
  }

  /// Artisan accepts the client's counter-offer — it becomes the agreed price.
  Future<void> acceptProposedPrice(String bookingId) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');
    final proposed = booking.proposedPrice;
    if (proposed == null) throw Exception('No price change to approve');
    // Tell whoever made the offer, whichever side that was.
    final proposer = booking.proposedPriceBy ?? booking.clientId;

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'price': proposed,
      ..._clearPriceProposal(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await _notifySafely(
      () => _notifications.sendInAppNotification(
        userId: proposer,
        title: 'Price approved',
        body:
            '${booking.artisanBusinessName} approved '
            '${AppConfig.currencySymbol}${proposed.toStringAsFixed(0)}. You can now pay.',
        type: AppConstants.notifyBookingAccepted,
        referenceId: bookingId,
      ),
    );
  }

  /// Artisan rejects the counter-offer — the original quote stands.
  Future<void> declineProposedPrice(String bookingId) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');
    final proposer = booking.proposedPriceBy ?? booking.clientId;

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      ..._clearPriceProposal(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await _notifySafely(
      () => _notifications.sendInAppNotification(
        userId: proposer,
        title: 'Price change declined',
        body:
            '${booking.artisanBusinessName} kept the original price of '
            '${AppConfig.currencySymbol}${(booking.estimatedCost ?? 0).toStringAsFixed(0)}.',
        type: AppConstants.notifyBookingRejected,
        referenceId: bookingId,
      ),
    );
  }

  Map<String, dynamic> _clearPriceProposal() => {
    'proposed_price': null,
    'proposed_price_by': null,
  };

  // ── Payment ────────────────────────────────────────────────────────────

  /// Records a payment. Online settles immediately; cash waits on the artisan
  /// to confirm they actually received it.
  Future<PaymentModel> recordPayment(
    String bookingId, {
    required String method,
    String? channel,
    required double amount,
  }) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');

    final now = DateTime.now();
    final isOnline = method == PaymentMethods.online;

    final payment = PaymentModel(
      id: _uuid.v4(),
      bookingId: bookingId,
      clientId: booking.clientId,
      artisanId: booking.artisanId,
      amount: amount,
      method: method,
      channel: channel,
      status: isOnline ? PaymentStatuses.success : PaymentStatuses.pending,
      reference: generateReference(),
      createdAt: now,
      confirmedAt: isOnline ? now : null,
    );

    await _supabase.setDoc(
      AppConfig.paymentsCollection,
      payment.id,
      payment.toMap(),
    );

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'payment_status': isOnline ? 'paid' : 'awaiting_confirmation',
      'payment_method': method,
      if (isOnline) 'paid_at': now.toIso8601String(),
      if (isOnline) 'final_cost': amount,
      'updated_at': now.toIso8601String(),
    });

    if (isOnline) await _creditArtisan(booking.artisanId, amount);

    await _notifySafely(
      () => _notifications.sendInAppNotification(
        userId: booking.artisanId,
        title: isOnline ? 'Payment received' : 'Cash payment to confirm',
        body: isOnline
            ? '${booking.clientName} paid '
                  '${AppConfig.currencySymbol}${amount.toStringAsFixed(0)}.'
            : '${booking.clientName} marked this paid by cash — confirm the amount.',
        type: AppConstants.notifyBookingCompleted,
        referenceId: bookingId,
      ),
    );

    return payment;
  }

  /// Artisan confirms a cash payment and states what they received.
  Future<void> confirmCashPayment(
    String bookingId, {
    required double amount,
    required String confirmedBy,
  }) async {
    final booking = await getById(bookingId);
    if (booking == null) throw Exception('Booking not found');

    final now = DateTime.now();

    // Settle any outstanding cash payment rows for this booking.
    final rows = await _supabase.queryCollection(
      AppConfig.paymentsCollection,
      filters: [
        QueryFilter(field: 'booking_id', isEqualTo: bookingId),
        const QueryFilter(field: 'status', isEqualTo: PaymentStatuses.pending),
      ],
    );
    for (final row in rows) {
      await _supabase.updateDoc(
        AppConfig.paymentsCollection,
        (row['id'] ?? '').toString(),
        {
          'status': PaymentStatuses.success,
          'amount': amount,
          'confirmed_at': now.toIso8601String(),
          'confirmed_by': confirmedBy,
        },
      );
    }

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'payment_status': 'paid',
      'paid_at': now.toIso8601String(),
      'final_cost': amount,
      'updated_at': now.toIso8601String(),
    });

    await _creditArtisan(booking.artisanId, amount);

    await _notifySafely(
      () => _notifications.sendInAppNotification(
        userId: booking.clientId,
        title: 'Payment confirmed',
        body:
            '${booking.artisanBusinessName} confirmed receiving '
            '${AppConfig.currencySymbol}${amount.toStringAsFixed(0)}.',
        type: AppConstants.notifyBookingCompleted,
        referenceId: bookingId,
      ),
    );
  }

  /// Adds a settled payment to the artisan's running earnings total.
  Future<void> _creditArtisan(String artisanId, double amount) async {
    final doc = await _supabase.getDoc(AppConfig.artisansCollection, artisanId);
    if (doc == null) return;
    final earnings = (doc['total_earnings'] as num?)?.toDouble() ?? 0.0;
    await _supabase.updateDoc(AppConfig.artisansCollection, artisanId, {
      'total_earnings': earnings + amount,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<PaymentModel>> paymentsForBooking(String bookingId) async {
    final rows = await _supabase.queryCollection(
      AppConfig.paymentsCollection,
      filters: [QueryFilter(field: 'booking_id', isEqualTo: bookingId)],
      orderByField: 'created_at',
      descending: true,
    );
    return rows.map(PaymentModel.fromMap).toList();
  }

  /// Gateway-style reference, e.g. `AH-9F2C4A81B3D0`.
  String generateReference({String prefix = 'AH'}) =>
      '$prefix-${_uuid.v4().replaceAll('-', '').substring(0, 12).toUpperCase()}';

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Adds photo urls to a booking, keeping any already attached.
  Future<void> attachImages(String bookingId, List<String> urls) async {
    if (urls.isEmpty) return;
    final doc = await _supabase.getDoc(AppConfig.bookingsCollection, bookingId);
    final existing = doc == null
        ? <String>[]
        : List<String>.from(doc['images'] ?? const []);

    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'images': [...existing, ...urls],
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> markHasReview(String bookingId) async {
    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'has_review': true,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _updateStatus(
    String bookingId,
    String status, {
    Map<String, dynamic>? extra,
  }) async {
    await _supabase.updateDoc(AppConfig.bookingsCollection, bookingId, {
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
      ...?extra,
    });
  }
}
