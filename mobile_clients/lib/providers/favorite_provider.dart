import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/artisan_model.dart';
import '../models/portfolio_model.dart';
import '../repositories/artisan_repository.dart';
import '../repositories/favorite_repository.dart';
import '../utils/error_messages.dart';

/// Client favourite artisans with toggle and live list.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({
    FavoriteRepository? favoriteRepository,
    ArtisanRepository? artisanRepository,
  }) : _favoriteRepository = favoriteRepository ?? FavoriteRepository(),
       _artisanRepository = artisanRepository ?? ArtisanRepository();

  final FavoriteRepository _favoriteRepository;
  final ArtisanRepository _artisanRepository;
  StreamSubscription<List<FavoriteModel>>? _subscription;

  List<FavoriteModel> _favorites = [];
  List<ArtisanModel> _favoriteArtisans = [];
  final Map<String, bool> _favoriteStatus = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<FavoriteModel> get favorites => _favorites;
  List<ArtisanModel> get favoriteArtisans => _favoriteArtisans;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listenFavorites(String clientId) {
    _subscription?.cancel();
    _subscription = _favoriteRepository
        .streamFavorites(clientId)
        .listen(
          (list) async {
            _favorites = list;
            await _loadArtisanDetails(list);
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  Future<void> _loadArtisanDetails(List<FavoriteModel> favorites) async {
    final artisans = <ArtisanModel>[];
    for (final fav in favorites) {
      final artisan = await _artisanRepository.getById(fav.artisanId);
      if (artisan != null) artisans.add(artisan);
    }
    _favoriteArtisans = artisans;
  }

  Future<bool> toggleFavorite({
    required String clientId,
    required String artisanId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final isNowFavorite = await _favoriteRepository.toggleFavorite(
        clientId: clientId,
        artisanId: artisanId,
      );
      _favoriteStatus[artisanId] = isNowFavorite;
      return isNowFavorite;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return _favoriteStatus[artisanId] ?? false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> isFavorite({
    required String clientId,
    required String artisanId,
  }) async {
    if (_favoriteStatus.containsKey(artisanId)) {
      return _favoriteStatus[artisanId]!;
    }
    final result = await _favoriteRepository.isFavorite(
      clientId: clientId,
      artisanId: artisanId,
    );
    _favoriteStatus[artisanId] = result;
    return result;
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
