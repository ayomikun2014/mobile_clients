import 'package:equatable/equatable.dart';

/// Payment methods a client can choose at checkout.
class PaymentMethods {
  PaymentMethods._();

  /// Settles immediately through the in-app gateway.
  static const String online = 'online';

  /// Covers cash on delivery and manual bank transfers — the artisan has to
  /// confirm they actually received it.
  static const String cash = 'cash';
}

/// Channels offered inside the online gateway.
class PaymentChannels {
  PaymentChannels._();

  static const String card = 'card';
  static const String transfer = 'transfer';
  static const String otp = 'otp';
}

class PaymentStatuses {
  PaymentStatuses._();

  static const String pending = 'pending';
  static const String success = 'success';
  static const String failed = 'failed';
}

/// A payment attempt against a booking, stored in the `payments` table.
class PaymentModel extends Equatable {
  const PaymentModel({
    required this.id,
    required this.bookingId,
    required this.clientId,
    required this.artisanId,
    required this.amount,
    this.method = PaymentMethods.online,
    this.channel,
    this.status = PaymentStatuses.pending,
    required this.reference,
    required this.createdAt,
    this.confirmedAt,
    this.confirmedBy,
  });

  final String id;
  final String bookingId;
  final String clientId;
  final String artisanId;
  final double amount;
  final String method;
  final String? channel;
  final String status;
  final String reference;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final String? confirmedBy;

  bool get isSuccessful => status == PaymentStatuses.success;
  bool get isCash => method == PaymentMethods.cash;

  factory PaymentModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? '').toString();

    return PaymentModel(
      id: docId,
      bookingId: (map['booking_id'] ?? map['bookingId'] as String?) ?? '',
      clientId: (map['client_id'] ?? map['clientId'] as String?) ?? '',
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      method: map['method'] as String? ?? PaymentMethods.online,
      channel: map['channel'] as String?,
      status: map['status'] as String? ?? PaymentStatuses.pending,
      reference: map['reference'] as String? ?? '',
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
      confirmedAt: (map['confirmed_at'] ?? map['confirmedAt']) != null
          ? _parseDate(map['confirmed_at'] ?? map['confirmedAt'])
          : null,
      confirmedBy: (map['confirmed_by'] ?? map['confirmedBy']) as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'booking_id': bookingId,
      'client_id': clientId,
      'artisan_id': artisanId,
      'amount': amount,
      'method': method,
      'channel': channel,
      'status': status,
      'reference': reference,
      'created_at': createdAt.toIso8601String(),
      'confirmed_at': confirmedAt?.toIso8601String(),
      'confirmed_by': confirmedBy,
    };
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, bookingId, status, amount];
}
