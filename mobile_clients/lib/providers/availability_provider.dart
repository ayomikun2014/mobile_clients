import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/availability_model.dart';
import '../repositories/availability_repository.dart';
import '../utils/extensions.dart';
import '../utils/error_messages.dart';

/// Weekly schedule and blocked dates for an artisan.
class AvailabilityProvider extends ChangeNotifier {
  AvailabilityProvider({AvailabilityRepository? repository})
    : _repository = repository ?? AvailabilityRepository();

  final AvailabilityRepository _repository;
  StreamSubscription<AvailabilityModel?>? _subscription;

  AvailabilityModel? _availability;
  bool _isLoading = false;
  String? _errorMessage;

  AvailabilityModel? get availability => _availability;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load(String artisanId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _availability = await _repository.getOrCreate(artisanId);
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void listen(String artisanId) {
    _subscription?.cancel();
    _subscription = _repository
        .streamByArtisan(artisanId)
        .listen(
          (model) {
            if (model != null) _availability = model;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  void updateDaySchedule(String day, DaySchedule schedule) {
    if (_availability == null) return;
    final scheduleMap = Map<String, DaySchedule>.from(
      _availability!.weeklySchedule,
    );
    scheduleMap[day] = schedule;
    _availability = AvailabilityModel(
      id: _availability!.id,
      artisanId: _availability!.artisanId,
      weeklySchedule: scheduleMap,
      blockedDates: _availability!.blockedDates,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void toggleBlockedDate(DateTime date) {
    if (_availability == null) return;
    final blocked = List<DateTime>.from(_availability!.blockedDates);
    final index = blocked.indexWhere((d) => d.isSameDay(date));
    if (index >= 0) {
      blocked.removeAt(index);
    } else {
      blocked.add(date.dateOnly);
    }
    _availability = AvailabilityModel(
      id: _availability!.id,
      artisanId: _availability!.artisanId,
      weeklySchedule: _availability!.weeklySchedule,
      blockedDates: blocked,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  Future<bool> save() async {
    if (_availability == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.update(_availability!);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
