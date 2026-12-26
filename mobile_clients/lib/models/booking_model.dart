import 'package:equatable/equatable.dart';

/// Service booking record in the `bookings` table.
class BookingModel extends Equatable {
  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String? clientPhotoUrl;
  final String artisanId;
  final String artisanName;
  final String artisanBusinessName;
  final String artisanPhone;
  final String trade;
  final String categoryId;
  final DateTime preferredDate;
  final String preferredTime;
  final String address;
  final String? city;
  final double? latitude;
  final double? longitude;
  final String description;
  final List<String> imageUrls;
  final String status;
  final bool isEmergency;
  final double? estimatedCost;
  final double? finalCost;
  final String? rejectionReason;
  final String? cancellationReason;
  final String? rescheduleNote;

  /// Pending reschedule proposal. The live [preferredDate]/[preferredTime]
  /// are left untouched until the other party accepts, so the originally
  /// agreed slot stays visible while the request is outstanding.
  final DateTime? proposedDate;
  final String? proposedTime;

  /// uid of whoever proposed the pending reschedule (client or artisan).
  final String? rescheduleBy;

  /// Status to fall back to when a reschedule is accepted or declined.
  final String? reschedulePrevStatus;

  /// Price the client has countered with, awaiting the artisan's approval.
  /// While this is set, payment is blocked.
  final double? proposedPrice;
  final String? proposedPriceBy;

  /// 'unpaid' | 'awaiting_confirmation' | 'paid'
  final String paymentStatus;

  /// 'online' | 'cash' (null until the client picks one)
  final String? paymentMethod;
  final DateTime? paidAt;

  final DateTime? completedAt;
  final bool hasReview;
  final String? certificateUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BookingModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    this.clientPhotoUrl,
    required this.artisanId,
    required this.artisanName,
    required this.artisanBusinessName,
    required this.artisanPhone,
    required this.trade,
    required this.categoryId,
    required this.preferredDate,
    required this.preferredTime,
    required this.address,
    this.city,
    this.latitude,
    this.longitude,
    required this.description,
    this.imageUrls = const [],
    this.status = 'pending',
    this.isEmergency = false,
    this.estimatedCost,
    this.finalCost,
    this.rejectionReason,
    this.cancellationReason,
    this.rescheduleNote,
    this.proposedDate,
    this.proposedTime,
    this.rescheduleBy,
    this.reschedulePrevStatus,
    this.proposedPrice,
    this.proposedPriceBy,
    this.paymentStatus = 'unpaid',
    this.paymentMethod,
    this.paidAt,
    this.completedAt,
    this.hasReview = false,
    this.certificateUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isRejected => status == 'rejected';
  bool get isRescheduled => status == 'rescheduled';

  /// Finished work whose bill is still open.
  ///
  /// Only completed jobs qualify. While the work is still running the booking
  /// belongs in its normal status list even though nothing has been paid yet —
  /// it is the completion that turns an outstanding balance into something
  /// both sides need chasing.
  bool get awaitsPaymentSettlement => isCompleted && !isPaid;

  /// A settled bill closes the booking to cancellation.
  ///
  /// Neither app models a refund, so letting a client cancel after paying
  /// would strand their money against a booking nobody is working on.
  bool get canCancel =>
      isUnpaid && (status == 'pending' || status == 'accepted');

  /// The artisan may only quote a job that has not been paid for.
  ///
  /// Changing the price after payment would leave the amount paid and the
  /// amount owed disagreeing, with nothing able to settle the gap.
  bool get canArtisanSetPrice => isUnpaid && isAccepted;

  /// Price negotiation closes once money has moved, for the same reason.
  bool get canRenegotiatePrice => isUnpaid && !isCancelled && !isRejected;
  bool get canReview => status == 'completed' && !hasReview;

  /// True while a reschedule request is waiting on the other party.
  bool get hasPendingReschedule =>
      isRescheduled && proposedDate != null && proposedTime != null;

  /// Whether [uid] is the one who must respond to the pending reschedule —
  /// i.e. anyone involved in the booking other than whoever proposed it.
  bool awaitingRescheduleResponseFrom(String uid) =>
      hasPendingReschedule && rescheduleBy != null && rescheduleBy != uid;

  /// Whether [uid] proposed the pending reschedule and is waiting on a reply.
  bool rescheduleProposedBy(String uid) =>
      hasPendingReschedule && rescheduleBy == uid;

  // ── Price negotiation & payment ────────────────────────────────────────

  bool get isPaid => paymentStatus == 'paid';
  bool get isAwaitingPaymentConfirmation =>
      paymentStatus == 'awaiting_confirmation';
  bool get isUnpaid => paymentStatus == 'unpaid';
  bool get paidWithCash => paymentMethod == 'cash';

  /// A counter-offer from the client is on the table.
  bool get hasPendingPriceProposal => proposedPrice != null;

  /// The client may pay once a price is agreed and nothing is under
  /// negotiation. Proposing a new price deliberately blocks payment until the
  /// artisan responds.
  ///
  /// `isCompleted` matters: the artisan marking the job done used to close
  /// payment off, so the "Pay now" button vanished while the "Payment due"
  /// banner stayed — leaving the client no way to settle the bill.
  bool get canClientPay =>
      isUnpaid &&
      !hasPendingPriceProposal &&
      estimatedCost != null &&
      (isAccepted || isInProgress || isCompleted);

  /// The client may still renegotiate right up until they've paid.
  bool get canClientProposePrice =>
      isUnpaid &&
      estimatedCost != null &&
      (isAccepted || isInProgress || isCompleted);

  /// The artisan must confirm a cash payment (and state what they received).
  bool get needsArtisanCashConfirmation =>
      isAwaitingPaymentConfirmation && paidWithCash;

  /// The amount the client should actually be charged.
  double get amountDue => finalCost ?? estimatedCost ?? 0;

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'rescheduled':
        return 'Rescheduled';
      default:
        return status;
    }
  }

  factory BookingModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['uid'] ?? '').toString();

    return BookingModel(
      id: docId,
      clientId: (map['client_id'] ?? map['clientId'] as String?) ?? '',
      clientName: (map['client_name'] ?? map['clientName'] as String?) ?? '',
      clientPhone: (map['client_phone'] ?? map['clientPhone'] as String?) ?? '',
      clientPhotoUrl:
          (map['client_photo_url'] ?? map['clientPhotoUrl']) as String?,
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? '',
      artisanName: (map['artisan_name'] ?? map['artisanName'] as String?) ?? '',
      artisanBusinessName:
          (map['artisan_business_name'] ??
              map['artisanBusinessName'] as String?) ??
          '',
      artisanPhone:
          (map['artisan_phone'] ?? map['artisanPhone'] as String?) ?? '',
      trade: map['trade'] as String? ?? '',
      categoryId: (map['category_id'] ?? map['categoryId'] as String?) ?? '',
      preferredDate: _parseDate(map['date_time'] ?? map['preferredDate']),
      preferredTime:
          map['preferred_time'] ?? map['preferredTime'] as String? ?? '',
      address: map['address'] as String? ?? '',
      city: map['city'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      description: map['description'] as String? ?? '',
      imageUrls: List<String>.from(map['images'] ?? map['imageUrls'] ?? []),
      status: map['status'] as String? ?? 'pending',
      isEmergency:
          (map['is_emergency'] ?? map['isEmergency']) as bool? ?? false,
      estimatedCost: (map['price'] ?? map['estimatedCost'] as num?)?.toDouble(),
      finalCost: (map['final_cost'] ?? map['finalCost'] as num?)?.toDouble(),
      rejectionReason:
          (map['rejection_reason'] ?? map['rejectionReason']) as String?,
      cancellationReason:
          (map['cancellation_reason'] ?? map['cancellationReason']) as String?,
      rescheduleNote:
          (map['reschedule_note'] ?? map['rescheduleNote']) as String?,
      proposedDate:
          (map['rescheduled_date_time'] ?? map['proposedDate']) != null
          ? _parseDate(map['rescheduled_date_time'] ?? map['proposedDate'])
          : null,
      proposedTime: (map['reschedule_time'] ?? map['proposedTime']) as String?,
      rescheduleBy: (map['reschedule_by'] ?? map['rescheduleBy']) as String?,
      reschedulePrevStatus:
          (map['reschedule_prev_status'] ?? map['reschedulePrevStatus'])
              as String?,
      proposedPrice: ((map['proposed_price'] ?? map['proposedPrice']) as num?)
          ?.toDouble(),
      proposedPriceBy:
          (map['proposed_price_by'] ?? map['proposedPriceBy']) as String?,
      paymentStatus:
          (map['payment_status'] ?? map['paymentStatus']) as String? ??
          'unpaid',
      paymentMethod: (map['payment_method'] ?? map['paymentMethod']) as String?,
      paidAt: (map['paid_at'] ?? map['paidAt']) != null
          ? _parseDate(map['paid_at'] ?? map['paidAt'])
          : null,
      completedAt: map['completed_at'] != null || map['completedAt'] != null
          ? _parseDate(map['completed_at'] ?? map['completedAt'])
          : null,
      hasReview: (map['has_review'] ?? map['hasReview']) as bool? ?? false,
      certificateUrl:
          (map['certificate_url'] ?? map['certificateUrl']) as String?,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'client_id': clientId,
      'client_name': clientName,
      'client_phone': clientPhone,
      'client_photo_url': clientPhotoUrl,
      'artisan_id': artisanId,
      'artisan_name': artisanName,
      'artisan_business_name': artisanBusinessName,
      'artisan_phone': artisanPhone,
      'trade': trade,
      'category_id': categoryId,
      'date_time': preferredDate.toIso8601String(),
      'preferred_time': preferredTime,
      'address': address,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
      'images': imageUrls,
      'status': status,
      'is_emergency': isEmergency,
      'price': estimatedCost,
      'final_cost': finalCost,
      'rejection_reason': rejectionReason,
      'cancellation_reason': cancellationReason,
      'reschedule_note': rescheduleNote,
      'rescheduled_date_time': proposedDate?.toIso8601String(),
      'reschedule_time': proposedTime,
      'reschedule_by': rescheduleBy,
      'reschedule_prev_status': reschedulePrevStatus,
      'proposed_price': proposedPrice,
      'proposed_price_by': proposedPriceBy,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'paid_at': paidAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'has_review': hasReview,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  BookingModel copyWith({
    String? status,
    DateTime? preferredDate,
    String? preferredTime,
    String? rejectionReason,
    String? cancellationReason,
    String? rescheduleNote,
    DateTime? proposedDate,
    String? proposedTime,
    String? rescheduleBy,
    String? reschedulePrevStatus,
    double? proposedPrice,
    String? proposedPriceBy,
    String? paymentStatus,
    String? paymentMethod,
    DateTime? paidAt,
    double? estimatedCost,
    double? finalCost,
    DateTime? completedAt,
    bool? hasReview,
    String? certificateUrl,
    DateTime? updatedAt,
  }) {
    return BookingModel(
      id: id,
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      clientPhotoUrl: clientPhotoUrl,
      artisanId: artisanId,
      artisanName: artisanName,
      artisanBusinessName: artisanBusinessName,
      artisanPhone: artisanPhone,
      trade: trade,
      categoryId: categoryId,
      preferredDate: preferredDate ?? this.preferredDate,
      preferredTime: preferredTime ?? this.preferredTime,
      address: address,
      city: city,
      latitude: latitude,
      longitude: longitude,
      description: description,
      imageUrls: imageUrls,
      status: status ?? this.status,
      isEmergency: isEmergency,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      finalCost: finalCost ?? this.finalCost,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      rescheduleNote: rescheduleNote ?? this.rescheduleNote,
      proposedDate: proposedDate ?? this.proposedDate,
      proposedTime: proposedTime ?? this.proposedTime,
      rescheduleBy: rescheduleBy ?? this.rescheduleBy,
      reschedulePrevStatus: reschedulePrevStatus ?? this.reschedulePrevStatus,
      proposedPrice: proposedPrice ?? this.proposedPrice,
      proposedPriceBy: proposedPriceBy ?? this.proposedPriceBy,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidAt: paidAt ?? this.paidAt,
      completedAt: completedAt ?? this.completedAt,
      hasReview: hasReview ?? this.hasReview,
      certificateUrl: certificateUrl ?? this.certificateUrl,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, status, preferredDate, preferredTime];
}
