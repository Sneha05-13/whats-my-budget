import 'package:drift/drift.dart';

/// Drift table storing expense and recurring bill categories.
@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().withLength(min: 1, max: 50)();

  TextColumn get iconKey => text()();

  IntColumn get colorValue => integer()();

  /// 'expense', 'bill', or 'both'
  TextColumn get categoryType => text().withDefault(const Constant('both'))();

  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
