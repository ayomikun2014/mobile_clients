import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/artisan_model.dart';
import '../repositories/artisan_repository.dart';
import '../utils/error_messages.dart';

/// Artisan discovery, search results, and filter state.
class ArtisanProvider extends ChangeNotifier {
  ArtisanProvider({ArtisanRepository? repository})
      : _repository = repository ?? ArtisanRepository();

  final ArtisanRepository _repository;

  List<ArtisanModel> _searchResults = [];
  List<ArtisanModel> _nearbyArtisans = [];
  List<ArtisanModel> _topRated = [];
  List<ArtisanModel> _popular = [];
  ArtisanModel? _selectedArtisan;
  ArtisanSearchFilter _filter = const ArtisanSearchFilter();
  bool _isLoading = false;
  bool _isLoadingNearby = false;
  String? _errorMessage;

  List<ArtisanModel> get searchResults => _searchResults;
  List<ArtisanModel> get nearbyArtisans => _nearbyArtisans;
  List<ArtisanModel> get topRated => _topRated;
  List<ArtisanModel> get popular => _popular;
  ArtisanModel? get selectedArtisan => _selectedArtisan;
  ArtisanSearchFilter get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isLoadingNearby => _isLoadingNearby;
  String? get errorMessage => _errorMessage;

  Future<void> search({ArtisanSearchFilter? filter}) async {
    if (filter != null) _filter = filter;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _searchResults = await _repository.search(_filter);
    } catch (e) {
      _errorMessage = AppError.message(e);
      _searchResults = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadNearby({
    required double latitude,
    required double longitude,
    double radiusKm = AppConfig.defaultSearchRadiusKm,
  }) async {
    _isLoadingNearby = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _nearbyArtisans = await _repository.getNearby(
        latitude: latitude,
        longitude: longitude,
        radiusKm: radiusKm,
        filter: _filter,
      );
    } catch (e) {
      _errorMessage = AppError.message(e);
      _nearbyArtisans = [];
    } finally {
      _isLoadingNearby = false;
      notifyListeners();
    }
  }

  Future<void> loadTopRated() async {
    _isLoading = true;
    notifyListeners();
    try {
      _topRated = await _repository.getTopRated();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPopular() async {
    _isLoading = true;
    notifyListeners();
    try {
      _popular = await _repository.getPopular();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadArtisan(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _selectedArtisan = await _repository.getById(uid);
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetches one artisan without disturbing [selectedArtisan] — used where a
  /// caller just needs the record (e.g. bank details at checkout).
  Future<ArtisanModel?> fetchArtisan(String uid) async {
    try {
      return await _repository.getById(uid);
    } catch (e) {
      _errorMessage = AppError.message(e);
      return null;
    }
  }

  void setFilter(ArtisanSearchFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void clearSelected() {
    _selectedArtisan = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
