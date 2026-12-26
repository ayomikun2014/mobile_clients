import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../utils/error_messages.dart';

/// Booking creation, status updates, and live lists for clients/artisans.
class BookingProvider extends ChangeNotifier {
  BookingProvider({BookingRepository? repository})
    : _repository = repository ?? BookingRepository();

  final BookingRepository _repository;
  StreamSubscription<List<BookingModel>>? _bookingsSubscription;
  StreamSubscription<BookingModel?>? _singleBookingSubscription;

  List<BookingModel> _clientBookings = [];
  List<BookingModel> _artisanBookings = [];
  BookingModel? _selectedBooking;
  bool _isLoading = false;
  String? _errorMessage;

  List<BookingModel> get clientBookings => _clientBookings;
  List<BookingModel> get artisanBookings => _artisanBookings;
  BookingModel? get selectedBooking => _selectedBooking;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listenClientBookings(String clientId) {
    _bookingsSubscription?.cancel();
    _bookingsSubscription = _repository
        .streamClientBookings(clientId)
        .listen(
          (bookings) {
            _clientBookings = bookings;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  void listenArtisanBookings(String artisanId) {
    _bookingsSubscription?.cancel();
    _bookingsSubscription = _repository
        .streamArtisanBookings(artisanId)
        .listen(
          (bookings) {
            _artisanBookings = bookings;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  Future<BookingModel?> createBooking(BookingModel booking) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.create(booking);
      _selectedBooking = created;
      // Show it immediately rather than waiting on the realtime stream.
      _clientBookings = [created, ..._clientBookings];
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = AppError.message(e);
      notifyListeners();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attaches uploaded photo urls to a booking after it has been created.
  Future<bool> attachImages(String bookingId, List<String> urls) async {
    return _runAction(
      bookingId,
      () => _repository.attachImages(bookingId, urls),
    );
  }

  Future<bool> acceptBooking(String bookingId, {double? estimatedCost}) async {
    return _runAction(
      bookingId,
      () => _repository.accept(bookingId, estimatedCost: estimatedCost),
    );
  }

  Future<bool> rejectBooking(String bookingId, {required String reason}) async {
    return _runAction(
      bookingId,
      () => _repository.reject(bookingId, reason: reason),
    );
  }

  Future<bool> startProgress(String bookingId) async {
    return _runAction(bookingId, () => _repository.startProgress(bookingId));
  }

  Future<bool> completeBooking(String bookingId, {double? finalCost}) async {
    return _runAction(
      bookingId,
      () => _repository.complete(bookingId, finalCost: finalCost),
    );
  }

  Future<bool> cancelBooking(
    String bookingId, {
    required String reason,
    String? cancelledById,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.cancel(
        bookingId,
        reason: reason,
        cancelledById: cancelledById,
      ),
    );
  }

  /// Propose a new slot. Waits on the other party to accept or decline.
  Future<bool> proposeReschedule(
    String bookingId, {
    required DateTime newDate,
    required String newTime,
    required String proposedBy,
    String? note,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.proposeReschedule(
        bookingId,
        newDate: newDate,
        newTime: newTime,
        proposedBy: proposedBy,
        note: note,
      ),
    );
  }

  Future<bool> acceptReschedule(
    String bookingId, {
    required String respondedBy,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.acceptReschedule(bookingId, respondedBy: respondedBy),
    );
  }

  Future<bool> declineReschedule(
    String bookingId, {
    required String respondedBy,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.declineReschedule(bookingId, respondedBy: respondedBy),
    );
  }

  // ── Price negotiation ──────────────────────────────────────────────────

  /// Client counters the artisan's quote; blocks payment until answered.
  Future<bool> proposePrice(
    String bookingId, {
    required double amount,
    required String proposedBy,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.proposePrice(
        bookingId,
        amount: amount,
        proposedBy: proposedBy,
      ),
    );
  }

  Future<bool> acceptProposedPrice(String bookingId) async {
    return _runAction(
      bookingId,
      () => _repository.acceptProposedPrice(bookingId),
    );
  }

  Future<bool> declineProposedPrice(String bookingId) async {
    return _runAction(
      bookingId,
      () => _repository.declineProposedPrice(bookingId),
    );
  }

  // ── Payment ────────────────────────────────────────────────────────────

  Future<bool> payForBooking(
    String bookingId, {
    required String method,
    String? channel,
    required double amount,
  }) async {
    return _runAction(bookingId, () async {
      await _repository.recordPayment(
        bookingId,
        method: method,
        channel: channel,
        amount: amount,
      );
    });
  }

  Future<bool> confirmCashPayment(
    String bookingId, {
    required double amount,
    required String confirmedBy,
  }) async {
    return _runAction(
      bookingId,
      () => _repository.confirmCashPayment(
        bookingId,
        amount: amount,
        confirmedBy: confirmedBy,
      ),
    );
  }

  Future<void> loadBooking(String id) async {
    _isLoading = true;
    notifyListeners();
    try {
      _selectedBooking = await _repository.getById(id);
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void listenSingleBooking(String bookingId) {
    _singleBookingSubscription?.cancel();
    _singleBookingSubscription = _repository
        .streamBooking(bookingId)
        .listen(
          (booking) {
            if (booking != null) {
              _selectedBooking = booking;
              _refreshBookingInLists(bookingId);
              notifyListeners();
            }
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  void stopListeningSingleBooking() {
    _singleBookingSubscription?.cancel();
    _singleBookingSubscription = null;
  }

  Future<bool> _runAction(
    String bookingId,
    Future<void> Function() action,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      await _refreshBookingInLists(bookingId);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Re-fetches a single booking and splices it into whichever local list
  /// holds it, so the status change is visible immediately instead of
  /// waiting on the realtime stream to catch up.
  Future<void> _refreshBookingInLists(String bookingId) async {
    final updated = await _repository.getById(bookingId);
    if (updated == null) return;

    if (_selectedBooking?.id == bookingId) _selectedBooking = updated;

    final clientIdx = _clientBookings.indexWhere((b) => b.id == bookingId);
    if (clientIdx != -1) {
      _clientBookings = List<BookingModel>.from(_clientBookings)
        ..[clientIdx] = updated;
    }

    final artisanIdx = _artisanBookings.indexWhere((b) => b.id == bookingId);
    if (artisanIdx != -1) {
      _artisanBookings = List<BookingModel>.from(_artisanBookings)
        ..[artisanIdx] = updated;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    _singleBookingSubscription?.cancel();
    super.dispose();
  }
}
