import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/models/cart_item.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/cart_repository.dart';
import 'package:southsea_cinema/views/movie_basket.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const Movie testMovie = Movie(
  id: 'odyssey2026',
  title: 'The Odyssey',
  ageRating: '15',
  description: 'A test movie.',
  ticketPrice: 11,
  imagePath: '#',
  screeningTime: ['Thursday 8 Oct 2026 12:40'],
);

Future<void> _pumpDatabaseWork(WidgetTester tester) async {
  for (int attempt = 0; attempt < 10; attempt++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }
}

Future<void> _pumpBasketAndWaitForBookings(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: MovieBasket()));
  await _pumpDatabaseWork(tester);
}

void main() {
  final CinemaDatabase cinemaDatabase = CinemaDatabase.instance;
  late Database database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openDatabase(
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

  testWidgets(
    'MovieBasket displays empty message when basket has no items',
    (WidgetTester tester) async {
      await _pumpBasketAndWaitForBookings(tester);

      expect(find.text('Your basket is empty'), findsOneWidget);
      expect(find.text('No bookings yet'), findsOneWidget);
      expect(find.text('BUY TICKETS'), findsNothing);
    },
  );

  testWidgets('MovieBasket lists past bookings', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await cinemaDatabase.insertBooking(
        const Booking(
          bookingNumber: 4,
          summary: '2 x The Odyssey',
          total: 23.50,
          date: '01/12/2026 10:00',
        ),
      );
    });

    await _pumpBasketAndWaitForBookings(tester);

    expect(find.text('PAST BOOKINGS'), findsOneWidget);
    expect(find.text('Booking #4'), findsOneWidget);
    expect(find.text('2 x The Odyssey'), findsOneWidget);
  });

  testWidgets('MovieBasket lists each item with its unit and line price', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await cinemaDatabase.insertBooking(
        const Booking(
          bookingNumber: 5,
          summary: '2 x The Odyssey',
          total: 35.50,
          date: '01/12/2026 10:00',
          items: <BookingItem>[
            BookingItem(
              movieTitle: 'The Odyssey',
              screeningTime: 'Thursday 8 Oct 2026 12:40',
              quantity: 2,
              unitPrice: 11,
              lineTotal: 22,
            ),
            BookingItem(
              movieTitle: 'Dune: Part Two',
              screeningTime: 'Friday 9 Oct 2026 18:00',
              quantity: 1,
              unitPrice: 12,
              lineTotal: 12,
            ),
          ],
        ),
      );
    });

    await _pumpBasketAndWaitForBookings(tester);

    expect(find.text('Booking #5'), findsOneWidget);
    expect(
      find.text(
        '2 x THE ODYSSEY at Thursday 8 Oct 2026 12:40 '
        '- £11.00 each: £22.00',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '1 x DUNE: PART TWO at Friday 9 Oct 2026 18:00 '
        '- £12.00 each: £12.00',
      ),
      findsOneWidget,
    );
    expect(find.text('2 x The Odyssey'), findsNothing);
  });

  testWidgets(
    'MovieBasket renders items and removes item when delete pressed',
    (WidgetTester tester) async {
      final CartItem item = CartItem(
        movie: testMovie,
        quantity: 2,
        screeningTime: 'Thursday 8 Oct 2026 12:40',
      );
      CartRepository.instance.addItem(item);

      await _pumpBasketAndWaitForBookings(tester);

      expect(find.text('MY ORDER'), findsOneWidget);
      expect(find.text('2 Tickets'), findsOneWidget);
      expect(find.text('2 Standard'), findsOneWidget);
      expect(find.text('THE ODYSSEY'), findsOneWidget);
      expect(find.text('Thursday 8 Oct 2026 12:40'), findsOneWidget);
      expect(find.text('£22.00'), findsOneWidget);
      expect(find.text('£23.50'), findsOneWidget);
      expect(find.text('BUY TICKETS'), findsOneWidget);

      await tester.tap(find.text('UPDATE ORDER'));
      await tester.pumpAndSettle();
      expect(find.text('Your order total is £23.50.'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      expect(find.text('Your basket is empty'), findsOneWidget);
    },
  );

  testWidgets('MovieBasket removes the selected middle film', (
    WidgetTester tester,
  ) async {
    const Movie middleMovie = Movie(
      id: 'dunePartTwo',
      title: 'Dune: Part Two',
      ageRating: '12',
      description: 'A test movie.',
      ticketPrice: 12,
      imagePath: '#',
      screeningTime: ['Friday 9 Oct 2026 18:00'],
    );
    const Movie lastMovie = Movie(
      id: 'scream',
      title: 'Scream',
      ageRating: '18',
      description: 'A test movie.',
      ticketPrice: 10,
      imagePath: '#',
      screeningTime: ['Saturday 10 Oct 2026 20:00'],
    );
    final CartItem firstItem = CartItem(movie: testMovie, quantity: 1);
    final CartItem middleItem = CartItem(movie: middleMovie, quantity: 1);
    final CartItem lastItem = CartItem(movie: lastMovie, quantity: 1);
    CartRepository.instance
      ..addItem(firstItem)
      ..addItem(middleItem)
      ..addItem(lastItem);

    await _pumpBasketAndWaitForBookings(tester);

    expect(find.text('THE ODYSSEY'), findsOneWidget);
    expect(find.text('DUNE: PART TWO'), findsOneWidget);
    expect(find.text('SCREAM'), findsOneWidget);

    final Key middleDeleteButtonKey = ObjectKey(middleItem);
    await tester.ensureVisible(find.byKey(middleDeleteButtonKey));
    await tester.tap(find.byKey(middleDeleteButtonKey));
    await tester.pump();

    expect(
      CartRepository.instance.getItems().map((CartItem item) => item.movie.id),
      <String>[testMovie.id, lastMovie.id],
    );
    expect(find.text('THE ODYSSEY'), findsOneWidget);
    expect(find.text('DUNE: PART TWO'), findsNothing);
    expect(find.text('SCREAM'), findsOneWidget);
  });

  testWidgets(
    'MovieBasket saves a numbered booking before clearing the basket',
    (WidgetTester tester) async {
      CartRepository.instance.addItem(
        CartItem(
          movie: testMovie,
          quantity: 2,
          screeningTime: 'Thursday 8 Oct 2026 12:40',
        ),
      );

      await _pumpBasketAndWaitForBookings(tester);

      expect(find.text('2 Tickets'), findsOneWidget);
      expect(find.text('BUY TICKETS'), findsOneWidget);

      await tester.ensureVisible(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BUY TICKETS'));
      await _pumpDatabaseWork(tester);

      expect(CartRepository.instance.getItems(), isEmpty);
      expect(find.text('Your basket is empty'), findsOneWidget);
      expect(find.text('Booking #0'), findsOneWidget);
      await tester.runAsync(() async {
        final List<Booking> bookings = await cinemaDatabase.getAllBookings();
        expect(bookings, hasLength(1));
        expect(bookings.single.bookingNumber, 0);
        expect(bookings.single.summary, contains('2 x The Odyssey'));
        expect(bookings.single.total, 23.50);
        expect(bookings.single.items, hasLength(1));
        expect(bookings.single.items.single.quantity, 2);
        expect(bookings.single.items.single.unitPrice, 11);
        expect(bookings.single.items.single.lineTotal, 22);
      });
      expect(find.text('BUY TICKETS'), findsNothing);
    },
  );

  testWidgets('MovieBasket saves an item with no screening time', (
    WidgetTester tester,
  ) async {
    const Movie filmWithoutScreenings = Movie(
      id: 'filmWithoutScreenings',
      title: 'Unscheduled Film',
      ageRating: 'PG',
      description: 'A test movie without screenings.',
      ticketPrice: 7,
      imagePath: '#',
      screeningTime: [],
    );
    CartRepository.instance.addItem(
      CartItem(movie: filmWithoutScreenings, quantity: 1),
    );

    await _pumpBasketAndWaitForBookings(tester);
    await tester.ensureVisible(find.text('BUY TICKETS'));
    await tester.tap(find.text('BUY TICKETS'));
    await _pumpDatabaseWork(tester);

    expect(
        find.text('1 x UNSCHEDULED FILM - £7.00 each: £7.00'), findsOneWidget);
    await tester.runAsync(() async {
      final List<Booking> bookings = await cinemaDatabase.getAllBookings();
      expect(bookings.single.summary, '1 x Unscheduled Film');
      expect(bookings.single.items.single.screeningTime, isEmpty);
    });
  });

  testWidgets(
    'MovieBasket confirms checkout with the saved booking number',
    (WidgetTester tester) async {
      CartRepository.instance.addItem(
        CartItem(
          movie: testMovie,
          quantity: 1,
          screeningTime: 'Thursday 8 Oct 2026 12:40',
        ),
      );

      await _pumpBasketAndWaitForBookings(tester);

      const String confirmation = 'Booking #0 saved and confirmed.';
      expect(find.text(confirmation), findsNothing);

      await tester.ensureVisible(find.text('BUY TICKETS'));
      await tester.tap(find.text('BUY TICKETS'));
      await _pumpDatabaseWork(tester);

      expect(find.text(confirmation), findsOneWidget);
    },
  );

  testWidgets('MovieBasket keeps items when saving a booking fails',
      (WidgetTester tester) async {
    CartRepository.instance.addItem(
      CartItem(
        movie: testMovie,
        quantity: 1,
        screeningTime: 'Thursday 8 Oct 2026 12:40',
      ),
    );
    await tester.runAsync(() async {
      await database.execute('''
        CREATE TRIGGER reject_booking
        BEFORE INSERT ON bookings
        BEGIN
          SELECT RAISE(FAIL, 'Booking insert failed');
        END
      ''');
    });

    await _pumpBasketAndWaitForBookings(tester);

    await tester.ensureVisible(find.text('BUY TICKETS'));
    await tester.tap(find.text('BUY TICKETS'));
    await _pumpDatabaseWork(tester);

    expect(CartRepository.instance.getItems(), hasLength(1));
    expect(find.textContaining('Could not save your booking:'), findsOneWidget);
    expect(find.text('BUY TICKETS'), findsOneWidget);
  });
}
