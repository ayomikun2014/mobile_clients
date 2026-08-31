import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../repositories/category_repository.dart';
import '../utils/error_messages.dart';

/// Service category list with automatic seeding when empty.
class CategoryProvider extends ChangeNotifier {
  CategoryProvider({CategoryRepository? repository})
      : _repository = repository ?? CategoryRepository();

  final CategoryRepository _repository;
  StreamSubscription<List<CategoryModel>>? _subscription;

  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  bool _isSeeded = false;
  String? _errorMessage;

  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isSeeded => _isSeeded;
  String? get errorMessage => _errorMessage;

  Future<void> init({bool seedIfEmpty = true}) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (seedIfEmpty) {
        _isSeeded = await _repository.seedDefaults();
      }
      _categories = await _repository.getAll();
    } catch (e) {
      _errorMessage = AppError.message(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void listenCategories() {
    _subscription?.cancel();
    _subscription = _repository.streamAll().listen(
      (cats) {
        _categories = cats;
        notifyListeners();
      },
      onError: (Object e) {
        _errorMessage = AppError.message(e);
        notifyListeners();
      },
    );
  }

  Future<bool> createCategory(CategoryModel category) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.create(category);
      _categories = await _repository.getAll(activeOnly: false);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateCategory(String id, Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.update(id, data);
      _categories = await _repository.getAll(activeOnly: false);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteCategory(String id) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.delete(id);
      _categories = await _repository.getAll(activeOnly: false);
      return true;
    } catch (e) {
      _errorMessage = AppError.message(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  CategoryModel? getById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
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
