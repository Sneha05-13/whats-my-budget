import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../constants/app_constants.dart';
import 'migrations/database_migrations.dart';
import 'tables/categories_table.dart';
import 'tables/expenses_table.dart';
import 'tables/recurring_bills_table.dart';
import 'tables/settings_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Expenses,
    RecurringBills,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor for unit/integration tests using an in-memory executor.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => DatabaseMigrations.currentSchemaVersion;

  @override
  MigrationStrategy get migration => DatabaseMigrations.buildStrategy(this);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: AppConstants.databaseName,
      native: const DriftNativeOptions(
        shareAcrossIsolates: false,
      ),
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
