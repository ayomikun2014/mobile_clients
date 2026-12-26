import '../config/app_config.dart';
import '../config/constants.dart';
import '../models/category_model.dart';
import '../services/supabase_service.dart';

/// Category listing, seeding, and admin CRUD using Supabase.
class CategoryRepository {
  CategoryRepository({SupabaseService? supabase})
    : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;

  Future<List<CategoryModel>> getAll({bool activeOnly = true}) async {
    final filters = activeOnly
        ? [const QueryFilter(field: 'is_active', isEqualTo: true)]
        : <QueryFilter>[];

    final list = await _supabase.queryCollection(
      AppConfig.categoriesCollection,
      filters: filters,
      orderByField: 'sort_order',
    );
    return list.map(CategoryModel.fromMap).toList();
  }

  Stream<List<CategoryModel>> streamAll({bool activeOnly = true}) {
    return _supabase
        .collectionStream(
          AppConfig.categoriesCollection,
          orderByField: 'sort_order',
        )
        .map((list) {
          var categories = list.map(CategoryModel.fromMap).toList();
          if (activeOnly) {
            categories = categories.where((c) => c.isActive).toList();
          }
          return categories;
        });
  }

  Future<CategoryModel?> getById(String id) async {
    final doc = await _supabase.getDoc(AppConfig.categoriesCollection, id);
    if (doc == null) return null;
    return CategoryModel.fromMap(doc, id);
  }

  /// Seed default categories into the categories table.
  Future<bool> seedDefaults({bool force = false}) async {
    final batch = _supabase.batch();
    final now = DateTime.now();

    for (var i = 0; i < AppConstants.defaultCategories.length; i++) {
      final cat = AppConstants.defaultCategories[i];
      final id = cat['id']!;
      final model = CategoryModel(
        id: id,
        name: cat['name']!,
        icon: cat['icon']!,
        sortOrder: i,
        createdAt: now,
      );
      batch.set(AppConfig.categoriesCollection, id, model.toMap());
    }

    await batch.commit();
    return true;
  }

  Future<CategoryModel> create(CategoryModel category) async {
    final id = category.id.isEmpty
        ? category.name.toLowerCase().replaceAll(' ', '_')
        : category.id;
    final model = CategoryModel(
      id: id,
      name: category.name,
      icon: category.icon,
      description: category.description,
      isActive: category.isActive,
      artisanCount: category.artisanCount,
      sortOrder: category.sortOrder,
      createdAt: category.createdAt,
    );
    await _supabase.setDoc(AppConfig.categoriesCollection, id, model.toMap());
    return model;
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    await _supabase.updateDoc(AppConfig.categoriesCollection, id, data);
  }

  Future<void> updateCategory(CategoryModel category) async {
    await _supabase.setDoc(
      AppConfig.categoriesCollection,
      category.id,
      category.toMap(),
    );
  }

  Future<void> delete(String id) async {
    await _supabase.deleteDoc(AppConfig.categoriesCollection, id);
  }

  Future<void> setActive(String id, bool isActive) async {
    await _supabase.updateDoc(AppConfig.categoriesCollection, id, {
      'is_active': isActive,
    });
  }
}
