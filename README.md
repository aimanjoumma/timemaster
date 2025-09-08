# TimeMaster — Flutter Starter

This is a starter Flutter project scaffold for *TimeMaster*, a cross-platform time management app.

## How to run

1. Ensure Flutter SDK is installed and on your PATH.
2. From this directory:
   - Option A (recommended): Run `flutter create .` to generate platform folders, then:
     ```
     flutter pub get
     flutter run
     ```
   - Option B: Create a new Flutter project and replace `pubspec.yaml` and `lib/` with the contents of this scaffold, then run `flutter pub get` and `flutter run`.

## Features included in this scaffold (MVP)
- Define activities and weekly schedule (basic CRUD).
- Day Runner with sequential countdown and progress entry.
- Records runs in local SQLite (sqflite).
- Basic per-activity history list and a simple line/bar chart using fl_chart.

This is a starter codebase and intended to be expanded. If you want, I can expand any module (database, charts, sync) next.
