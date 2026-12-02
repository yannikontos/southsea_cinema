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
**98.28% (799/813 lines)** in the latest run:

| Stage | Covered lines | Coverage |
| --- | ---: | ---: |
| Starting point | 670/752 | 89.10% |
| After the database, model, and widget test expansion | 774/813 | 95.20% |
| Latest run | 799/813 | 98.28% |

The first expansion added checks for database initialization, samples,
migration, and transaction rollback; booking-item mapping; basket checkout and
history; a movie-asset loading error; and invalid saved-theme preferences. The
latest focused tests closed most of the remaining screen-level gaps.

The largest gaps in the 95.20% report were:

- `movie_listing.dart`: **90.00% (99/110)**. Tests now check the zero-ticket
  prompt, adding two tickets with the correct total, and layouts at phone,
  tablet, and wide-screen sizes. It is now **100%** covered.
- `account_settings.dart`: **92.05% (139/151)**. Tests now check clearing the
  address and the visible errors for preference-load, theme-save, and
  account-save failures. It is now **100%** covered.
- `nav_drawer.dart`: **92.31% (24/26)**. Tests now check the close button and
  that a route-less drawer tile closes without navigating. It is now **100%**
  covered.

Those focused tests account for the rise from 95.20% to 98.28%. In the latest
report, 13 of the 16 executable Dart files are at 100%. The remaining files
below 100% are `main.dart` at **95.08% (58/61)**, `movie_basket.dart` at
**95.98% (215/224)**, and `cinema_db.dart` at **96.49% (55/57)**.

Coverage measures whether lines ran, so the tests also check meaningful
outcomes such as booking data, prices, displayed errors, and totals. The item
mapping and booking display tests were checked against temporary incorrect
values; both failed as expected before the correct code was restored.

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

## Screenshots

### Listings and Ticket Selection

The cinema app displays a list of films with their properties and a booking
option.

![Film listings and ticket selection](images/listings_page.png)

### Basket and Checkout

The basket displays selected tickets and allows the user to check out.

![Basket and checkout page](images/basket_page.png)