import 'package:drift/drift.dart';

import '../app_database.dart';

/// Handles Drift database schema creation, indexes, initial seed data,
/// and future schema migrations.
class DatabaseMigrations {
  const DatabaseMigrations._();

  static const int currentSchemaVersion = 2;

  static MigrationStrategy buildStrategy(AppDatabase db) {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _createIndexes(db);
        await _seedInitialData(db);
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 1) {
          await m.createAll();
          await _createIndexes(db);
          await _seedInitialData(db);
        } else if (from < 2) {
          await m.addColumn(db.settings, db.settings.billRemindersEnabled);
          await m.addColumn(db.settings, db.settings.budgetAlertsEnabled);
          await m.addColumn(db.settings, db.settings.dailyReminderEnabled);
          await m.addColumn(db.settings, db.settings.dailyReminderHour);
          await m.addColumn(db.settings, db.settings.dailyReminderMinute);
          await m.addColumn(db.settings, db.settings.weeklySummaryEnabled);
          await m.addColumn(db.settings, db.settings.weeklySummaryWeekday);
          await m.addColumn(db.settings, db.settings.weeklySummaryHour);
          await m.addColumn(db.settings, db.settings.weeklySummaryMinute);
        }
      },
      beforeOpen: (OpeningDetails details) async {
        await db.customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }

  static Future<void> _createIndexes(AppDatabase db) async {
    await db.customStatement(
      'CREATE INDEX IF NOT EXISTS idx_expenses_transaction_date '
      'ON expenses (transaction_date DESC);',
    );
    await db.customStatement(
      'CREATE INDEX IF NOT EXISTS idx_expenses_category_id '
      'ON expenses (category_id);',
    );
    await db.customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_expenses_bill_period '
      'ON expenses (recurring_bill_id, billing_period) '
      'WHERE recurring_bill_id IS NOT NULL AND billing_period IS NOT NULL;',
    );
    await db.customStatement(
      'CREATE INDEX IF NOT EXISTS idx_bills_active '
      'ON recurring_bills (is_active);',
    );
    await db.customStatement(
      'CREATE INDEX IF NOT EXISTS idx_bills_category_id '
      'ON recurring_bills (category_id);',
    );
  }

  static Future<void> _seedInitialData(AppDatabase db) async {
    await db.transaction(() async {
      final defaults = <CategoriesCompanion>[
        CategoriesCompanion.insert(
          id: 'cat_food',
          name: 'Food',
          iconKey: 'restaurant',
          colorValue: 0xFF173D32,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(1),
        ),
        CategoriesCompanion.insert(
          id: 'cat_groceries',
          name: 'Groceries',
          iconKey: 'local_grocery_store',
          colorValue: 0xFF3E7B67,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(2),
        ),
        CategoriesCompanion.insert(
          id: 'cat_transport',
          name: 'Transport',
          iconKey: 'directions_car',
          colorValue: 0xFF5A7394,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(3),
        ),
        CategoriesCompanion.insert(
          id: 'cat_shopping',
          name: 'Shopping',
          iconKey: 'shopping_bag',
          colorValue: 0xFFD27D46,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(4),
        ),
        CategoriesCompanion.insert(
          id: 'cat_bills',
          name: 'Bills',
          iconKey: 'receipt_long',
          colorValue: 0xFFE9A45B,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(5),
        ),
        CategoriesCompanion.insert(
          id: 'cat_entertainment',
          name: 'Entertainment',
          iconKey: 'movie',
          colorValue: 0xFF9E7B9B,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(6),
        ),
        CategoriesCompanion.insert(
          id: 'cat_health',
          name: 'Health',
          iconKey: 'medical_services',
          colorValue: 0xFFC25E5B,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(7),
        ),
        CategoriesCompanion.insert(
          id: 'cat_education',
          name: 'Education',
          iconKey: 'school',
          colorValue: 0xFF4C7F8E,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(8),
        ),
        CategoriesCompanion.insert(
          id: 'cat_travel',
          name: 'Travel',
          iconKey: 'flight',
          colorValue: 0xFF6B9E8A,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(9),
        ),
        CategoriesCompanion.insert(
          id: 'cat_other',
          name: 'Other',
          iconKey: 'category',
          colorValue: 0xFF7C877F,
          categoryType: const Value('both'),
          isDefault: const Value(true),
          isActive: const Value(true),
          sortOrder: const Value(10),
        ),
      ];

      await db.batch((batch) {
        batch.insertAllOnConflictUpdate(db.categories, defaults);
        batch.insert(
          db.settings,
          SettingsCompanion.insert(
            id: const Value(1),
            currencyCode: const Value('INR'),
            currencySymbol: const Value('₹'),
            monthlyBudgetPaise: const Value(0),
            notificationsEnabled: const Value(true),
            reminderHour: const Value(9),
            reminderMinute: const Value(0),
            themePreference: const Value('light'),
            onboardingCompleted: const Value(true),
          ),
          mode: InsertMode.insertOrIgnore,
        );
      });
    });
  }
}
