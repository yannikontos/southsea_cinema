import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/main.dart' as cinema_app;
import 'package:southsea_cinema/repositories/cart_repository.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/widgets/movie_card.dart';
import 'package:southsea_cinema/widgets/primary_btn.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> pumpAppAndWaitForMovies(WidgetTester tester) async {
  await tester.pumpWidget(const cinema_app.SouthseaCinemaApp());
  for (var attempt = 0;
      attempt < 20 && find.byType(MovieCard).evaluate().isEmpty;
      attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.byType(MovieCard), findsWidgets);
}

Future<void> _pumpDatabaseWork(WidgetTester tester) async {
  for (int attempt = 0; attempt < 10; attempt++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  final CinemaDatabase cinemaDatabase = CinemaDatabase.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final Database database = await openDatabase(
      inMemoryDatabasePath,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: cinemaDatabase.createTables,
    );
    cinemaDatabase.setDatabase(database);
    CartRepository.instance.clear();
  });

  tearDown(() async {
    await cinemaDatabase.close();
  });

  testWidgets('shows a loading indicator while home movies load', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeView()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('initial home screen shows movies and booking buttons', (
    WidgetTester tester,
  ) async {
    await pumpAppAndWaitForMovies(tester);

    expect(find.text('Southsea Cinema'), findsOneWidget);
    expect(find.text('THE ODYSSEY'), findsOneWidget);
    final Text movieTitle = tester.widget<Text>(find.text('THE ODYSSEY'));
    expect(
      movieTitle.style?.color,
      Theme.of(tester.element(find.text('THE ODYSSEY'))).colorScheme.onSurface,
    );
    expect(find.text('DUNE: PART TWO'), findsOneWidget);
    expect(find.text('BOOK NOW'), findsNWidgets(2));

    await tester.scrollUntilVisible(find.text('SCREAM'), 200);
    expect(find.text('SCREAM'), findsOneWidget);
  });

  testWidgets('main shows the unsupported platform message outside Android', (
    WidgetTester tester,
  ) async {
    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(cinema_app.isSupportedPlatform(), isTrue);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(cinema_app.isSupportedPlatform(), isFalse);
      cinema_app.main();
      await tester.pump();

      expect(
        find.textContaining('set up to run on Android only'),
        findsOneWidget,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('shows a dismissible warning for an invalid saved theme', (
    WidgetTester tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      prefThemeMode: 42,
    });

    await pumpAppAndWaitForMovies(tester);
    await tester.pump();

    expect(
      find.textContaining('Could not load theme preference:'),
      findsOneWidget,
    );
    await tester.tap(find.text('DISMISS'));
    await tester.pump();
    expect(
        find.textContaining('Could not load theme preference:'), findsNothing);
  });

  testWidgets('saved light mode applies and can be changed back to dark', (
    WidgetTester tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      prefThemeMode: 'light',
    });

    await pumpAppAndWaitForMovies(tester);
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    final Text movieTitle = tester.widget<Text>(find.text('THE ODYSSEY'));
    expect(
      movieTitle.style?.color,
      Theme.of(tester.element(find.text('THE ODYSSEY'))).colorScheme.onSurface,
    );

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My Settings'));
    await tester.pumpAndSettle();

    final Finder themeModeSwitch = find.byKey(const Key('themeModeSwitch'));
    expect(tester.widget<Switch>(themeModeSwitch).value, isFalse);
    await tester.ensureVisible(themeModeSwitch);
    await tester.tap(themeModeSwitch);
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      await SharedPreferencesAsync().getString(prefThemeMode),
      'dark',
    );
  });

  testWidgets('booking a movie opens the listing and confirms its order', (
    WidgetTester tester,
  ) async {
    await pumpAppAndWaitForMovies(tester);

    await tester.tap(find.widgetWithText(PrimaryBtn, 'BOOK NOW').first);
    await tester.pumpAndSettle();

    expect(find.text('THE ODYSSEY'), findsOneWidget);
    expect(find.text('(15)'), findsOneWidget);
    expect(find.text('Southsea Cinema Room'), findsOneWidget);
    expect(find.text('Thursday 8 Oct 2026 12:40'), findsOneWidget);
    expect(find.text('Adult (£11.00)'), findsOneWidget);
    expect(find.text('ADD TO ORDER'), findsOneWidget);

    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD TO ORDER'));
    await tester.pumpAndSettle();

    expect(find.text('Added to order'), findsOneWidget);
    expect(
      find.textContaining('Added 1 adult ticket to your order.'),
      findsOneWidget,
    );
    expect(find.textContaining('Total: £11.00'), findsOneWidget);
  });

  testWidgets(
    'asset-loaded movies can be added, removed, and checked out in memory',
    (WidgetTester tester) async {
      await pumpAppAndWaitForMovies(tester);

      for (var ticketEntry = 0; ticketEntry < 2; ticketEntry++) {
        await tester.tap(find.widgetWithText(PrimaryBtn, 'BOOK NOW').first);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownMenu<int>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('ADD TO ORDER'));
        await tester.tap(find.text('ADD TO ORDER'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }

      expect(CartRepository.instance.getItems(), hasLength(2));
      expect(
        CartRepository.instance.getItems().every(
              (item) => item.movie.id == 'odyssey2026',
            ),
        isTrue,
      );

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Basket'));
      await _pumpDatabaseWork(tester);

      expect(find.text('MY ORDER'), findsOneWidget);
      expect(find.text('1 Tickets'), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(CartRepository.instance.getItems(), hasLength(1));

      await tester.ensureVisible(find.text('BUY TICKETS'));
      await tester.tap(find.text('BUY TICKETS'));
      await _pumpDatabaseWork(tester);

      expect(CartRepository.instance.getItems(), isEmpty);
      expect(find.text('Booking #0 saved and confirmed.'), findsOneWidget);
    },
  );
}
