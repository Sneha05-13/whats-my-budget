# WhatsMyBudget

A **100% offline-first** personal expense and recurring bill tracker built with Flutter and local SQLite. All financial data stays on your device—no accounts, cloud sync, or external servers.

## Features

- **Dashboard**: Monthly spending overview vs. budget, upcoming bills with one-tap **Mark Paid**, category pie chart, monthly bar chart, and recent transactions.
- **3-Tap Quick Add**: Fast expense logging via category selection, preset amount chips (`50`–`2000`) or custom input, and integer minor-unit storage.
- **Fixed Bills**: Recurring bill tracking with due-day clamping, status filters (`Overdue`, `Due Today`, `Upcoming`, `Paid`, `Inactive`), and duplicate-payment protection.
- **History & Insights**: Searchable/filterable transactions, category breakdowns, and spending trend charts.
- **Categories & Settings**: 10 default categories plus custom categories, `INR`/`USD`/`EUR`/`GBP` currency presets, and Light/Dark/System Material 3 themes.
- **Local Notifications**: Offline bill reminders, budget alerts, daily expense check-ins, and weekly spending summaries from local SQLite data.

## Tech Stack

- **Framework**: Flutter (Dart `^3.13.2`), Material 3
- **State & Routing**: `flutter_riverpod`, `go_router`
- **Database**: `drift` + `sqlite3_flutter_libs` (SQLite, schema v2)
- **Charts & Notifications**: `fl_chart`, `flutter_local_notifications`, `timezone`

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run the app
flutter run
```

If you modify Drift tables or `AppDatabase`, regenerate code with:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Testing

```bash
flutter analyze
flutter test
```

See [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) for current progress and upcoming phases.
