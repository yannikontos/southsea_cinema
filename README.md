# Southsea Cinema

A Flutter app for browsing Southsea Cinema films and screenings, choosing
tickets, and saving bookings.

## Features

- Browse films, descriptions, age ratings, and screening times.
- Select tickets and manage them in a basket.
- Check out with a numbered booking and view past bookings with their saved
  film, screening, quantity, unit price, and line total.
- Keep older bookings during database upgrades; bookings without item rows
  continue to show their saved summary.
- Save account details and newsletter preferences on the device.
- Switch between light and dark themes; the selected theme is remembered.

## Platform

The app is configured for Android because it uses SQLite for saved bookings.
Run it on an Android emulator or a physical Android device.

## Getting started

### Prerequisites

- Flutter with the Android toolchain configured.
- An Android emulator or device.
- Git.

### Install dependencies

```bash
flutter pub get
```

### Run the app

Start an Android emulator or connect a device, then run:

```bash
flutter run
```

## Tests

Run the unit and widget tests with:

```bash
flutter test
```

The tests use in-memory SQLite and preferences, with a temporary database for
the upgrade test, so they do not require an Android emulator.

Run the suite with coverage enabled to create `coverage/lcov.info`:

```bash
flutter test --coverage
```

Line coverage for Dart files under `lib/`, counted from the `DA` records in
that report, increased from the **89.10% (670/752 lines)** starting point to
**98.28% (799/813 lines)** after the test expansion. The item mapping and
booking display tests were also checked against temporary incorrect values;
both tests failed as expected before the correct code was restored.

## Project structure

```text
lib/
├── constants.dart
├── database/
│   └── cinema_db.dart
├── models/
├── repositories/
├── views/
└── widgets/
test/
├── database/
├── models/
├── repositories/
├── views/
├── widgets/
└── widget_test.dart
assets/
└── data/
```

The SQLite helper stores bookings locally. Account details and the theme
preference use `SharedPreferencesAsync`.
