import 'category.dart';
import 'category_repository.dart';

/// Streams active categories ordered for Quick Add and selectors.
class GetCategoriesUseCase {
  const GetCategoriesUseCase(this._repository);

  final CategoryRepository _repository;

  Stream<List<Category>> watchActive() => _repository.watchActiveCategories();

  Stream<List<Category>> watchAll() => _repository.watchAllCategories();
}
