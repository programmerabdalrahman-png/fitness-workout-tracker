# Fit Tracker

A Flutter app to record workouts, organize a weekly training schedule, and track progress.

## Features
- Log exercises with sets, reps and weight (swipe left to delete)
- Weekly schedule: tap a day to plan its workout, or leave it as a rest day
- Progress tab: workouts in the last 7 days, total volume, per-day chart and personal bests
- Data is stored locally with `shared_preferences`

## Tech
Flutter, Dart, shared_preferences

## Run locally
```bash
git clone https://github.com/programmerabdalrahman-png/fitness-workout-tracker.git
cd fitness-workout-tracker
flutter create . --project-name fit_tracker
flutter pub get
flutter run -d chrome
```

## Project structure
- `lib/main.dart` - UI, workout model, local storage, schedule and progress logic
- `pubspec.yaml` - dependencies

## Author
Abd Al Rahman Al-Hawari - programmer.abdalrahman@gmail.com
