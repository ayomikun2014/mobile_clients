import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/error_messages.dart';

/// Device location, reverse geocoding, and permission handling.
class LocationProvider extends ChangeNotifier {
  Position? _position;
  String? _address;
  String? _city;
  String? _state;
  bool _isLoading = false;
  bool _permissionDenied = false;
  String? _errorMessage;

  Position? get position => _position;
  double? get latitude => _position?.latitude;
  double? get longitude => _position?.longitude;
  String? get address => _address;
  String? get city => _city;
  String? get state => _state;
  bool get isLoading => _isLoading;
  bool get permissionDenied => _permissionDenied;
  String? get errorMessage => _errorMessage;
  bool get hasLocation => _position != null;

  Future<bool> requestPermission() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _permissionDenied = true;
        _errorMessage = 'Location permission denied.';
        return false;
      }

      _permissionDenied = false;
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> fetchCurrentLocation({bool resolveAddress = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _errorMessage = 'Location services are disabled.';
        return false;
      }

      final hasPermission = await requestPermission();
      if (!hasPermission) return false;

      _position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (resolveAddress) {
        await _resolveAddress(_position!.latitude, _position!.longitude);
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _resolveAddress(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return;

      final place = placemarks.first;
      _address = [
        place.street,
        place.subLocality,
        place.locality,
      ].where((p) => p != null && p.isNotEmpty).join(', ');
      _city = place.locality ?? place.subAdministrativeArea;
      _state = place.administrativeArea;
    } catch (e) {
      _errorMessage = AppError.message(e);
    }
  }

  Future<void> setManualLocation({
    required double latitude,
    required double longitude,
    String? address,
    String? city,
    String? state,
  }) async {
    _position = Position(
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    _address = address;
    _city = city;
    _state = state;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
