import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../models/portfolio_model.dart';
import '../repositories/portfolio_repository.dart';
import '../utils/error_messages.dart';

/// Portfolio grid management for artisans.
class PortfolioProvider extends ChangeNotifier {
  PortfolioProvider({PortfolioRepository? repository})
    : _repository = repository ?? PortfolioRepository();

  final PortfolioRepository _repository;
  StreamSubscription<List<PortfolioModel>>? _subscription;

  List<PortfolioModel> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<PortfolioModel> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void listen(String artisanId) {
    _subscription?.cancel();
    _subscription = _repository
        .streamByArtisan(artisanId)
        .listen(
          (list) {
            _items = list;
            notifyListeners();
          },
          onError: (Object e) {
            _errorMessage = AppError.message(e);
            notifyListeners();
          },
        );
  }

  /// Adds one portfolio item carrying one or more photos.
  Future<bool> addItem({
    required String artisanId,
    required String title,
    String description = '',
    List<File> imageFiles = const [],
    List<Uint8List> imageBytes = const [],
    String? categoryId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final item = await _repository.add(
        artisanId: artisanId,
        title: title,
        description: description,
        imageFiles: imageFiles,
        imageBytes: imageBytes,
        categoryId: categoryId,
      );
      // Don't wait on the realtime stream to reflect the insert — show it now.
      _items = [item, ..._items];
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteItem(String portfolioId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.delete(portfolioId);
      _items = _items.where((p) => p.id != portfolioId).toList();
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh(String artisanId) async {
    try {
      _items = await _repository.listByArtisan(artisanId);
      notifyListeners();
    } catch (e) {
      _errorMessage = AppError.message(e);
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
