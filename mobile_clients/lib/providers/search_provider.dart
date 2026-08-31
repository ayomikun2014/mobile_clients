import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../repositories/artisan_repository.dart';
import 'artisan_provider.dart';
import 'location_provider.dart';
import '../utils/error_messages.dart';

/// Unified search query and filter state that delegates to [ArtisanProvider].
class SearchProvider extends ChangeNotifier {
  SearchProvider({
    ArtisanProvider? artisanProvider,
    LocationProvider? locationProvider,
  })  : _artisanProvider = artisanProvider ?? ArtisanProvider(),
        _locationProvider = locationProvider;

  final ArtisanProvider _artisanProvider;
  LocationProvider? _locationProvider;

  String _query = '';
  String? _trade;
  String? _categoryId;
  String? _city;
  double? _minRating;
  int? _minExperience;
  double? _minPrice;
  double? _maxPrice;
  double _distanceKm = AppConfig.defaultSearchRadiusKm;
  bool? _onlyAvailable;
  bool _filterByAvailability = false;
  DateTime? _availabilityDate;
  bool _isSearching = false;
  String? _errorMessage;

  String get query => _query;
  String? get trade => _trade;
  String? get categoryId => _categoryId;
  String? get city => _city;
  double? get minRating => _minRating;
  int? get minExperience => _minExperience;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;
  double get distanceKm => _distanceKm;
  bool? get onlyAvailable => _onlyAvailable;
  bool get filterByAvailability => _filterByAvailability;
  DateTime? get availabilityDate => _availabilityDate;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;

  ArtisanProvider get artisanProvider => _artisanProvider;

  void bindLocationProvider(LocationProvider locationProvider) {
    _locationProvider = locationProvider;
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setTrade(String? value) {
    _trade = value;
    notifyListeners();
  }

  void setCategoryId(String? value) {
    _categoryId = value;
    notifyListeners();
  }

  void setCity(String? value) {
    _city = value;
    notifyListeners();
  }

  void setMinRating(double? value) {
    _minRating = value;
    notifyListeners();
  }

  void setMinExperience(int? value) {
    _minExperience = value;
    notifyListeners();
  }

  void setPriceRange({double? min, double? max}) {
    _minPrice = min;
    _maxPrice = max;
    notifyListeners();
  }

  void setDistance(double km) {
    _distanceKm = km;
    notifyListeners();
  }

  void setOnlyAvailable(bool? value) {
    _onlyAvailable = value;
    notifyListeners();
  }

  void setAvailabilityFilter({required bool enabled, DateTime? date}) {
    _filterByAvailability = enabled;
    _availabilityDate = date;
    notifyListeners();
  }

  ArtisanSearchFilter buildFilter() {
    return ArtisanSearchFilter(
      trade: _trade,
      categoryId: _categoryId,
      city: _city ?? _locationProvider?.city,
      minRating: _minRating,
      minExperience: _minExperience,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      keyword: _query.trim().isEmpty ? null : _query.trim(),
      onlyAvailable: _onlyAvailable,
    );
  }

  Future<void> applyFilters() async {
    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final filter = buildFilter();
      _artisanProvider.setFilter(filter);
      await _artisanProvider.search(filter: filter);

      if (_locationProvider?.hasLocation == true) {
        final loc = _locationProvider!;
        await _artisanProvider.loadNearby(
          latitude: loc.latitude!,
          longitude: loc.longitude!,
          radiusKm: _distanceKm,
        );
      }
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void resetFilters() {
    _query = '';
    _trade = null;
    _categoryId = null;
    _city = null;
    _minRating = null;
    _minExperience = null;
    _minPrice = null;
    _maxPrice = null;
    _distanceKm = AppConfig.defaultSearchRadiusKm;
    _onlyAvailable = null;
    _filterByAvailability = false;
    _availabilityDate = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
