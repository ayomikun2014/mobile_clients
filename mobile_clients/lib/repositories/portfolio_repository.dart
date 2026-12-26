import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/portfolio_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

/// Portfolio item management using Supabase and Supabase Storage.
class PortfolioRepository {
  PortfolioRepository({SupabaseService? supabase, StorageService? storage})
    : _supabase = supabase ?? SupabaseService(),
      _storage = storage ?? StorageService();

  final SupabaseService _supabase;
  final StorageService _storage;
  final _uuid = const Uuid();

  Future<List<PortfolioModel>> listByArtisan(String artisanId) async {
    final list = await _supabase.queryCollection(
      AppConfig.portfolioCollection,
      filters: [QueryFilter(field: 'artisan_id', isEqualTo: artisanId)],
      orderByField: 'created_at',
      descending: true,
    );
    return list.map(PortfolioModel.fromMap).toList();
  }

  Stream<List<PortfolioModel>> streamByArtisan(String artisanId) {
    return _supabase.collectionStream(AppConfig.portfolioCollection).map((
      list,
    ) {
      return list
          .map(PortfolioModel.fromMap)
          .where((p) => p.artisanId == artisanId)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  /// Creates one portfolio item that can carry several images.
  ///
  /// At least one image is required — a portfolio entry with no picture isn't
  /// worth showing to a client. Pass files (mobile) or bytes (web).
  Future<PortfolioModel> add({
    required String artisanId,
    required String title,
    String description = '',
    List<String> imageUrls = const [],
    String? categoryId,
    List<File> imageFiles = const [],
    List<Uint8List> imageBytes = const [],
  }) async {
    final uploaded = <String>[...imageUrls];

    for (final bytes in imageBytes) {
      uploaded.add(
        await _storage.uploadPortfolioImageBytes(
          artisanId: artisanId,
          bytes: bytes,
        ),
      );
    }
    for (final file in imageFiles) {
      uploaded.add(
        await _storage.uploadPortfolioImage(artisanId: artisanId, file: file),
      );
    }

    if (uploaded.isEmpty) {
      throw Exception('Add at least one photo to this portfolio item.');
    }

    final id = _uuid.v4();
    final now = DateTime.now();
    final item = PortfolioModel(
      id: id,
      artisanId: artisanId,
      title: title,
      description: description,
      imageUrl: uploaded.first,
      imageUrls: uploaded,
      categoryId: categoryId,
      createdAt: now,
    );

    await _supabase.setDoc(AppConfig.portfolioCollection, id, item.toMap());
    await _syncPortfolioUrls(artisanId);

    return item;
  }

  Future<void> delete(String portfolioId) async {
    final doc = await _supabase.getDoc(
      AppConfig.portfolioCollection,
      portfolioId,
    );
    if (doc == null) return;

    final item = PortfolioModel.fromMap(doc, portfolioId);
    await _supabase.deleteDoc(AppConfig.portfolioCollection, portfolioId);
    await _syncPortfolioUrls(item.artisanId);
  }

  Future<void> _syncPortfolioUrls(String artisanId) async {
    final list = await _supabase.queryCollection(
      AppConfig.portfolioCollection,
      filters: [QueryFilter(field: 'artisan_id', isEqualTo: artisanId)],
      orderByField: 'created_at',
      descending: true,
    );

    // Flatten every image across every item onto the artisan row, so the
    // gallery on their public profile shows all of them.
    final urls = <String>[];
    for (final d in list) {
      final many = List<String>.from(
        d['image_urls'] ?? const [],
      ).where((u) => u.isNotEmpty);
      if (many.isNotEmpty) {
        urls.addAll(many);
      } else {
        final single = (d['image_url'] ?? d['imageUrl'] as String?) ?? '';
        if (single.isNotEmpty) urls.add(single);
      }
    }

    await _supabase.updateDoc(AppConfig.artisansCollection, artisanId, {
      'portfolio_urls': urls,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}
