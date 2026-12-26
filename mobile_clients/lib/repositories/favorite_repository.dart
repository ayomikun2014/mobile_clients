import '../config/app_config.dart';
import '../models/portfolio_model.dart';
import '../services/supabase_service.dart';

/// Client favourite artisan relationships using Supabase.
class FavoriteRepository {
  FavoriteRepository({SupabaseService? supabase})
    : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;

  String _docId(String clientId, String artisanId) => '${clientId}_$artisanId';

  /// Toggle favourite status; returns true if now favourited.
  Future<bool> toggleFavorite({
    required String clientId,
    required String artisanId,
  }) async {
    final id = _docId(clientId, artisanId);
    final existing = await _supabase.getDoc(AppConfig.favoritesCollection, id);

    if (existing != null) {
      await _supabase.deleteDoc(AppConfig.favoritesCollection, id);
      return false;
    }

    final now = DateTime.now();
    final favorite = FavoriteModel(
      id: id,
      clientId: clientId,
      artisanId: artisanId,
      createdAt: now,
    );

    await _supabase.setDoc(AppConfig.favoritesCollection, id, favorite.toMap());
    return true;
  }

  Stream<List<FavoriteModel>> streamFavorites(String clientId) {
    return _supabase.collectionStream(AppConfig.favoritesCollection).map((
      list,
    ) {
      return list
          .map(FavoriteModel.fromMap)
          .where((f) => f.clientId == clientId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<bool> isFavorite({
    required String clientId,
    required String artisanId,
  }) async {
    final doc = await _supabase.getDoc(
      AppConfig.favoritesCollection,
      _docId(clientId, artisanId),
    );
    return doc != null;
  }

  Stream<bool> streamIsFavorite({
    required String clientId,
    required String artisanId,
  }) {
    final id = _docId(clientId, artisanId);
    return _supabase
        .docStream(AppConfig.favoritesCollection, id)
        .map((doc) => doc != null);
  }

  Future<List<String>> getFavoriteArtisanIds(String clientId) async {
    final list = await _supabase.queryCollection(
      AppConfig.favoritesCollection,
      filters: [QueryFilter(field: 'client_id', isEqualTo: clientId)],
    );
    return list
        .map((d) => ((d['artisan_id'] ?? d['artisanId']) as String?) ?? '')
        .where((id) => id.isNotEmpty)
        .cast<String>()
        .toList();
  }
}
