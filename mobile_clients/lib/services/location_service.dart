import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/app_config.dart';
import '../utils/helpers.dart';

/// Geolocation, permission, and reverse-geocoding helpers.
class LocationService {
  /// Check whether location services are enabled on the device.
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  /// Current permission status without prompting the user.
  Future<LocationPermission> checkPermissionStatus() {
    return Geolocator.checkPermission();
  }

  /// Whether the app currently has permission to read the device location.
  Future<bool> hasLocationPermission() async {
    final permission = await checkPermissionStatus();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Request location permission from the user.
  ///
  /// Returns `true` when permission is granted (while-in-use or always).
  Future<bool> requestPermission() async {
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceException(
        'Location services are disabled. Please enable GPS in device settings.',
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      // Offer to open app settings when permanently denied.
      await openAppSettings();
      throw LocationServiceException(
        'Location permission permanently denied. Enable it in app settings.',
      );
    }

    if (permission == LocationPermission.denied) {
      throw LocationServiceException('Location permission denied.');
    }

    return true;
  }

  /// Get the device's current GPS position.
  ///
  /// Automatically requests permission when not yet granted.
  Future<Position> getCurrentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
  }) async {
    final granted = await hasLocationPermission();
    if (!granted) {
      await requestPermission();
    }

    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceException(
        'Location services are disabled. Please enable GPS.',
      );
    }

    try {
      return Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: const Duration(seconds: 15),
        ),
      );
    } on LocationServiceDisabledException {
      throw LocationServiceException(
        'Location services are disabled. Please enable GPS.',
      );
    } on PermissionDeniedException {
      throw LocationServiceException('Location permission denied.');
    }
  }

  /// Reverse-geocode coordinates into a human-readable address string.
  Future<String> reverseGeocode(double latitude, double longitude) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) {
        return '$latitude, $longitude';
      }
      return _formatPlacemark(placemarks.first);
    } catch (_) {
      return '$latitude, $longitude';
    }
  }

  /// Reverse-geocode and return structured address components.
  Future<AddressResult> reverseGeocodeDetailed(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isEmpty) {
        return AddressResult(
          formattedAddress: '$latitude, $longitude',
          latitude: latitude,
          longitude: longitude,
        );
      }

      final place = placemarks.first;
      return AddressResult(
        formattedAddress: _formatPlacemark(place),
        street: place.street,
        city: place.locality ?? place.subAdministrativeArea,
        state: place.administrativeArea,
        country: place.country,
        postalCode: place.postalCode,
        latitude: latitude,
        longitude: longitude,
      );
    } catch (e) {
      return AddressResult(
        formattedAddress: '$latitude, $longitude',
        latitude: latitude,
        longitude: longitude,
      );
    }
  }

  /// Haversine distance in kilometres between two coordinate pairs.
  double calculateDistanceKm(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Helpers.distanceKm(startLat, startLng, endLat, endLng);
  }

  /// Whether [targetLat/targetLng] is within [radiusKm] of [originLat/originLng].
  ///
  /// Defaults to [AppConfig.defaultSearchRadiusKm].
  bool isWithinRadius({
    required double originLat,
    required double originLng,
    required double targetLat,
    required double targetLng,
    double? radiusKm,
  }) {
    final distance = calculateDistanceKm(
      originLat,
      originLng,
      targetLat,
      targetLng,
    );
    return distance <= (radiusKm ?? AppConfig.defaultSearchRadiusKm);
  }

  String _formatPlacemark(Placemark place) {
    final parts = <String>[
      if (place.street != null && place.street!.isNotEmpty) place.street!,
      if (place.subLocality != null && place.subLocality!.isNotEmpty)
        place.subLocality!,
      if (place.locality != null && place.locality!.isNotEmpty) place.locality!,
      if (place.administrativeArea != null &&
          place.administrativeArea!.isNotEmpty)
        place.administrativeArea!,
      if (place.country != null && place.country!.isNotEmpty) place.country!,
    ];
    return parts.isEmpty ? 'Unknown location' : parts.join(', ');
  }
}

/// Structured reverse-geocoding result.
class AddressResult {
  const AddressResult({
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.street,
    this.city,
    this.state,
    this.country,
    this.postalCode,
  });

  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String? street;
  final String? city;
  final String? state;
  final String? country;
  final String? postalCode;
}

/// Location-related errors surfaced to the UI layer.
class LocationServiceException implements Exception {
  LocationServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
