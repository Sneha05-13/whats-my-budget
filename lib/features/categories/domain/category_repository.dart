import 'category.dart';

/// Repository contract for managing expense and bill categories.
abstract class CategoryRepository {
  Stream<List<Category>> watchActiveCategories();

  Stream<List<Category>> watchAllCategories();

  Future<Category?> getCategoryById(String id);

  Future<void> upsertCategory(Category category);

  Future<void> setCategoryActive(String id, bool isActive);
}
