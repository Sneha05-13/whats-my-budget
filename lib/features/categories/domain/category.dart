enum CategoryType {
  expense('expense'),
  bill('bill'),
  both('both');

  const CategoryType(this.storageValue);

  final String storageValue;

  static CategoryType fromStorage(String value) {
    return CategoryType.values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => CategoryType.both,
    );
  }
}

/// Domain entity representing an expense or bill category.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.categoryType,
    required this.isDefault,
    required this.isActive,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final CategoryType categoryType;
  final bool isDefault;
  final bool isActive;
  final int sortOrder;

  Category copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    CategoryType? categoryType,
    bool? isDefault,
    bool? isActive,
    int? sortOrder,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      categoryType: categoryType ?? this.categoryType,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
