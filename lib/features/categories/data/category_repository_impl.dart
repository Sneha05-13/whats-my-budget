import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Category>> watchActiveCategories() {
    final query = (_db.select(_db.categories)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();

    return query.map((rows) => rows.map(_mapRow).toList(growable: false));
  }

  @override
  Stream<List<Category>> watchAllCategories() {
    final query = (_db.select(_db.categories)
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.name),
          ]))
        .watch();

    return query.map((rows) => rows.map(_mapRow).toList(growable: false));
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    final row = await (_db.select(_db.categories)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<void> upsertCategory(Category category) async {
    await _db.into(_db.categories).insertOnConflictUpdate(
          CategoriesCompanion(
            id: Value(category.id),
            name: Value(category.name.trim()),
            iconKey: Value(category.iconKey),
            colorValue: Value(category.colorValue),
            categoryType: Value(category.categoryType.storageValue),
            isDefault: Value(category.isDefault),
            isActive: Value(category.isActive),
            sortOrder: Value(category.sortOrder),
          ),
        );
  }

  @override
  Future<void> setCategoryActive(String id, bool isActive) async {
    await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(isActive: Value(isActive)),
    );
  }

  Category _mapRow(CategoryRow row) {
    return Category(
      id: row.id,
      name: row.name,
      iconKey: row.iconKey,
      colorValue: row.colorValue,
      categoryType: CategoryType.fromStorage(row.categoryType),
      isDefault: row.isDefault,
      isActive: row.isActive,
      sortOrder: row.sortOrder,
    );
  }
}
